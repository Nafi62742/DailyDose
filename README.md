<p align="center">
  <img src="docs/images/logo.png" alt="DailyDose — Family meal &amp; medicine tracker" width="320">
</p>

<p align="center">
  A family app for keeping track of a patient's meals and medicine.<br>
  <b>English</b> · <b>বাংলা</b> &nbsp;|&nbsp; Android · iOS
</p>

---

The patient (e.g. Mom) gets a reminder at every medicine and meal time and
taps **Taken** / **Ate**. Everyone else in the family gets a push
notification right away, and an alert if something isn't marked within
the grace period.

## Features

- 💊 **Today**: the day's checklist, grouped into morning, afternoon, evening
  and night, with big Taken / Skip buttons
- 📋 **Medicines**: the prescription list with dose, times, before/after food,
  prescribing doctor and notes. Add new prescriptions anytime; each medicine
  has its own page with a 14-day record
- 📈 **History**: last 14 days, % taken, missed items, and a page for each day
- 👨‍👩‍👧 **Family**: invite code, members, meal times, notification settings,
  language
- 🔔 **Notifications**: reminders on the patient's phone; pushes to the
  family when something is taken, skipped or missed, each in that person's
  language

## Built with

Flutter (GetX) + Firebase (Firestore, Anonymous Auth, Cloud Messaging,
Cloud Functions).

## Docs

- First-time setup: [docs/SETUP.md](docs/SETUP.md)
- How it works: [docs/DAILYDOSE_ARCHITECTURE.md](docs/DAILYDOSE_ARCHITECTURE.md)
