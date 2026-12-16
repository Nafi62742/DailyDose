/**
 * Push texts in each supported language. Keep in step with the app's
 * languages (lib/app/translations/app_translations.dart).
 *
 * Every function gets plain values and returns { title, body }.
 */
const BN_DIGITS = "০১২৩৪৫৬৭৮৯";

function digits(lang, s) {
  if (lang !== "bn") return String(s);
  return String(s).replace(/[0-9]/g, (d) => BN_DIGITS[Number(d)]);
}

function fmtTime(lang, minutes) {
  const h = Math.floor(minutes / 60) % 24;
  const m = String(minutes % 60).padStart(2, "0");
  const h12 = h % 12 === 0 ? 12 : h % 12;
  if (lang === "bn") {
    // Bangladeshi convention: part of day, then the 12-hour time.
    const part = h >= 4 && h < 12 ? "সকাল" : h >= 12 && h < 17 ? "দুপুর"
      : h >= 17 && h < 20 ? "সন্ধ্যা" : "রাত";
    return `${part} ${digits(lang, `${h12}:${m}`)}`;
  }
  return `${h12}:${m} ${h < 12 ? "AM" : "PM"}`;
}

const T = {
  en: {
    taken: ({ patient, name, isMeal }) =>
      isMeal ? `🍽️ ${patient} had ${name}` : `✅ ${patient} took ${name}`,
    skipped: ({ patient, name }) => `⏭️ ${patient} skipped ${name}`,
    late: " (late)",
    markedBy: (by) => ` — marked by ${by}`,
    missedOne: ({ patient, name, isMeal }) =>
      `⚠️ ${patient} hasn't ${isMeal ? "had" : "taken"} ${name}`,
    missedMany: ({ patient, n }) => `⚠️ ${patient} missed ${n} items`,
    missedBody: (list) => `${list} — not marked yet. Maybe give a call?`,
  },
  bn: {
    taken: ({ patient, name, isMeal }) =>
      isMeal ? `🍽️ ${patient} ${name} খেয়েছেন` : `✅ ${patient} ${name} খেয়েছেন`,
    skipped: ({ patient, name }) => `⏭️ ${patient} ${name} বাদ দিয়েছেন`,
    late: " (দেরিতে)",
    markedBy: (by) => ` — চিহ্নিত করেছেন ${by}`,
    missedOne: ({ patient, name }) => `⚠️ ${patient} এখনো ${name} খাননি`,
    missedMany: ({ patient, n }) => `⚠️ ${patient}-এর ${n}টি বাদ পড়েছে`,
    missedBody: (list) => `${list} — এখনো চিহ্নিত হয়নি। একবার ফোন করে দেখবেন?`,
  },
};

function t(lang) {
  return T[lang] || T.en;
}

/** "Mom took Metformin" / "Mom skipped lunch". */
function logMessage(lang, { status, patient, name, detail, isMeal, slot, wasMissed, byName }) {
  const L = t(lang);
  const at = fmtTime(lang, slot);
  const late = wasMissed ? L.late : "";
  const by = byName && byName !== patient ? L.markedBy(byName) : "";
  if (status === "taken") {
    const what = !isMeal && detail ? `${name} ${detail}` : name;
    return { title: L.taken({ patient, name, isMeal }), body: `${what} · ${at}${late}${by}` };
  }
  return { title: L.skipped({ patient, name }), body: `${at}${by}` };
}

/** One alert covering every item that just became missed. */
function missedMessage(lang, patient, items) {
  const L = t(lang);
  const list = items.map((s) => `${s.refName} (${fmtTime(lang, s.slot)})`).join(", ");
  const title = items.length === 1
    ? L.missedOne({ patient, name: items[0].refName, isMeal: items[0].type === "meal" })
    : L.missedMany({ patient, n: digits(lang, items.length) });
  return { title, body: L.missedBody(list) };
}

module.exports = { logMessage, missedMessage, fmtTime };
