/**
 * DailyDose Cloud Functions — the "push" half of the app.
 *
 * 1. onLogWritten: someone marks a dose/meal taken or skipped → push to every
 *    other family member who has notifications on.
 * 2. checkMissed (every 15 min): any dose/meal whose time + grace period has
 *    passed with no entry gets a `missed` log, and the whole family
 *    (patient included) is alerted. The `missed` log itself is written with
 *    `byUid: "system"`, and onLogWritten skips those so nobody gets two pushes.
 *
 * Each member gets the text in their own language (member doc `lang`,
 * see messages.js). Android channel id `family_updates` must match
 * AppConstants.familyChannelId.
 */
const { onDocumentWritten } = require("firebase-functions/v2/firestore");
const { onSchedule } = require("firebase-functions/v2/scheduler");
const { logger } = require("firebase-functions");
const admin = require("firebase-admin");
const { logMessage, missedMessage } = require("./messages");

admin.initializeApp();
const db = admin.firestore();

const CHANNEL_ID = "family_updates";
/** Only alert for slots whose deadline passed within this window, so adding
 * a medicine at 6 PM doesn't fire "missed" for its 8 AM dose that day. */
const LOOKBACK_MINUTES = 60;

function dateKeyOf(d) {
  return d.toISOString().slice(0, 10);
}

/** Members who want updates, optionally excluding one uid. */
async function targetsFor(familyId, excludeUid) {
  const snap = await db.collection(`families/${familyId}/members`).get();
  const out = [];
  snap.forEach((doc) => {
    const m = doc.data();
    if (doc.id === excludeUid) return;
    if (m.notify === false || !m.fcmToken) return;
    out.push({ uid: doc.id, token: m.fcmToken, lang: m.lang || "en" });
  });
  return out;
}

/** Sends one message per language group; `build(lang)` returns {title, body}. */
async function sendToFamily(familyId, targets, build) {
  const byLang = new Map();
  for (const t of targets) {
    if (!byLang.has(t.lang)) byLang.set(t.lang, []);
    byLang.get(t.lang).push(t);
  }
  for (const [lang, group] of byLang) {
    const { title, body } = build(lang);
    const res = await admin.messaging().sendEachForMulticast({
      tokens: group.map((t) => t.token),
      notification: { title, body },
      data: { familyId },
      android: { priority: "high", notification: { channelId: CHANNEL_ID } },
      apns: { payload: { aps: { sound: "default" } } },
    });
    // Drop tokens FCM says are dead (app uninstalled, etc.).
    await Promise.all(res.responses.map((r, i) => {
      const code = r.error && r.error.code;
      if (code === "messaging/registration-token-not-registered" ||
          code === "messaging/invalid-registration-token") {
        return db.doc(`families/${familyId}/members/${group[i].uid}`)
          .update({ fcmToken: admin.firestore.FieldValue.delete() });
      }
      return null;
    }));
  }
}

exports.onLogWritten = onDocumentWritten(
  "families/{familyId}/logs/{logId}",
  async (event) => {
    const after = event.data.after.exists ? event.data.after.data() : null;
    const before = event.data.before.exists ? event.data.before.data() : null;
    if (!after) return; // undo — stay quiet
    if (after.byUid === "system") return; // missed alerts are sent by checkMissed
    if (before && before.status === after.status) return;
    if (after.status !== "taken" && after.status !== "skipped") return;

    const { familyId } = event.params;
    const family = (await db.doc(`families/${familyId}`).get()).data() || {};
    const info = {
      status: after.status,
      patient: family.patientName || "Patient",
      name: after.refName,
      detail: after.detail,
      isMeal: after.type === "meal",
      slot: after.slotMinutes,
      wasMissed: !!before && before.status === "missed",
      byName: after.byName,
    };
    await sendToFamily(familyId, await targetsFor(familyId, after.byUid),
      (lang) => logMessage(lang, info));
  }
);

exports.checkMissed = onSchedule("every 15 minutes", async () => {
  const families = await db.collection("families").get();
  await Promise.all(families.docs.map((f) => checkFamily(f).catch((e) =>
    logger.error(`checkMissed failed for ${f.id}`, e))));
});

async function checkFamily(familyDoc) {
  const family = familyDoc.data();
  if (family.utcOffsetMinutes == null) return; // patient phone hasn't connected yet
  const grace = family.graceMinutes ?? 30;

  // "Now" in the patient's own timezone, as wall-clock fields on a UTC Date.
  const local = new Date(Date.now() + family.utcOffsetMinutes * 60000);
  const dateKey = dateKeyOf(local);
  const nowMin = local.getUTCHours() * 60 + local.getUTCMinutes();

  const [meds, meals] = await Promise.all([
    familyDoc.ref.collection("medicines").where("active", "==", true).get(),
    familyDoc.ref.collection("meals").get(),
  ]);

  const slots = [];
  meds.forEach((d) => {
    const m = d.data();
    const created = m.createdAt ? m.createdAt.toDate() : null;
    for (const t of m.times || []) {
      slots.push({
        type: "medicine", refId: d.id, refName: m.name,
        detail: m.dosage || null, slot: t, created,
      });
    }
  });
  meals.forEach((d) => {
    const m = d.data();
    slots.push({ type: "meal", refId: d.id, refName: m.name, detail: null, slot: m.timeMinutes });
  });

  const missed = [];
  for (const s of slots) {
    const deadline = s.slot + grace;
    if (deadline > nowMin || deadline <= nowMin - LOOKBACK_MINUTES) continue;
    // Skip doses of a medicine added after that dose's time today.
    if (s.created) {
      const slotUtc = Date.UTC(local.getUTCFullYear(), local.getUTCMonth(),
        local.getUTCDate(), 0, s.slot) - family.utcOffsetMinutes * 60000;
      if (s.created.getTime() > slotUtc) continue;
    }
    const ref = familyDoc.ref.collection("logs")
      .doc(`${dateKey}_${s.type}_${s.refId}_${s.slot}`);
    try {
      // create() fails if the slot already has an entry (taken, skipped, or
      // already flagged), which makes this idempotent across runs.
      await ref.create({
        dateKey, type: s.type, refId: s.refId, refName: s.refName,
        detail: s.detail, slotMinutes: s.slot, status: "missed",
        at: admin.firestore.FieldValue.serverTimestamp(),
        byUid: "system", byName: "DailyDose",
      });
      missed.push(s);
    } catch (e) {
      if (e.code !== 6 /* ALREADY_EXISTS */) throw e;
    }
  }
  if (missed.length === 0) return;

  const patient = family.patientName || "Patient";
  await sendToFamily(familyDoc.id, await targetsFor(familyDoc.id, null),
    (lang) => missedMessage(lang, patient, missed));
}
