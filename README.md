# DailyDose

A family app for keeping track of a patient's meals and medicine.

The patient (e.g. Mom) gets a reminder at every medicine and meal time and
taps **Taken** / **Ate**. Everyone else in the family gets a push
notification right away — and an alert if something isn't marked within
the grace period.

- **Today** — the day's checklist with big Taken / Skip buttons
- **Medicines** — the prescription list: dose, times, before/after food,
  prescribing doctor, notes; add new prescriptions anytime
- **History** — last 14 days, adherence %, missed items
- **Family** — invite code, members, meal times, notification settings

Flutter (GetX) + Firebase (Firestore, Anonymous Auth, Cloud Messaging,
Cloud Functions).

- First-time setup: [docs/SETUP.md](docs/SETUP.md)
- How it works: [docs/DAILYDOSE_ARCHITECTURE.md](docs/DAILYDOSE_ARCHITECTURE.md)
