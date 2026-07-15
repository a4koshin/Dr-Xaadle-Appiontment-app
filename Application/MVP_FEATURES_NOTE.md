# Dr. Xaadle — MVP Feature Ideas

> Based on the current app state (Jul 2026). The core loop is already built: **auth → book → pay → approve → consult → prescribe → review**. This note focuses on **simple, useful additions** that fit a single-doctor telehealth MVP — not a full marketplace rebuild.

---

## What you already have (don’t rebuild)

| Area | Status |
|------|--------|
| Phone OTP + Google auth | Done |
| Book appointment (video) + triage form | Done |
| EVC Plus payment + receipt PDF | Done |
| Doctor schedule, services, approve/decline | Done |
| Video calls (Agora) + in-app chat | Done |
| Prescriptions + renewal requests | Done |
| Reviews + report reviews | Done |
| Waitlist when no slots | Done |
| Doctor earnings + reported reviews | Done |
| English + Somali (partial) | Partial |
| In-app notifications (REST) | Done |

---

## Tier 1 — Quick wins (1–3 days each)

High impact, low complexity. Mostly wiring or small UI.

### 1. Push notifications
- **Why:** Patients miss approvals, call reminders, and prescription updates.
- **What:** Wire up `firebase_messaging` + `flutter_local_notifications` (already in `pubspec.yaml`, not used yet).
- **Events:** appointment approved/declined, call starting soon, new chat message, prescription ready, renewal decision.

### 2. Appointment reminders
- **Why:** Reduces no-shows.
- **What:** Local scheduled notification 1 hour + 15 minutes before appointment (no backend change needed for v1).
- **Later:** Server-side reminders via push.

### 3. Link patient to doctor profile
- **Why:** `DoctorProfileScreen` (patient view) exists but is unreachable.
- **What:** Add “About Dr. Xaadle” on patient home/profile → reviews, fee, specialization.

### 4. Offline / error banner
- **Why:** `connectivity_plus` is installed but unused.
- **What:** Simple top banner: “No internet — some features may not work.”

### 5. “Join call” countdown on home
- **Why:** Patients shouldn’t hunt for the join button.
- **What:** On patient + doctor home, show a prominent card when appointment is within 15 minutes.

### 6. Copy appointment details
- **Why:** Patients share time/date with family easily.
- **What:** Share/copy button on appointment status: date, time, visit type, doctor name.

### 7. Pull-to-refresh everywhere lists exist
- **Why:** Expected mobile pattern; some screens may already have it — audit and align.

### 8. Empty states with one clear action
- **Why:** First-time users see blank screens.
- **What:** “No appointments yet → Book now”, “No messages → Book a visit”, etc.

---

## Tier 2 — Useful MVP features (3–7 days each)

Still simple, but touches backend or more UI.

### Patient

| Feature | Description |
|---------|-------------|
| **Rebook last visit** | One tap from past appointment → same visit type + pick new slot (pre-fill triage optional). |
| **Cancel reason** | Optional dropdown when cancelling (schedule conflict, feeling better, other). Helps doctor analytics. |
| **Appointment history filter** | Tabs: Upcoming / Past / Cancelled on appointments list. |
| **Saved symptoms (triage)** | Remember last triage answers for faster rebooking. |
| **Download all prescriptions** | Zip or list PDFs from prescriptions screen. |
| **Family contact** | Optional emergency contact on health profile. |
| **Visit instructions** | Static or doctor-editable text: “Join 5 min early”, “Have ID ready”. Show before call. |

### Doctor

| Feature | Description |
|---------|-------------|
| **Today summary widget** | Count: pending approvals, calls today, renewals waiting — already partly on home; make tappable. |
| **Quick notes on patient** | Private doctor note per patient (not visible to patient). Simple text field on patient detail. |
| **Block time off** | “Not available this day” without editing full weekly schedule. |
| **Consultation templates** | Preset prescription bundles (e.g. “Common cold”) to speed up prescribing. |
| **Export earnings** | Share earnings summary as PDF or CSV for a date range. |
| **Auto-decline message** | When declining, optional short reason sent to patient. |

### Shared

| Feature | Description |
|---------|-------------|
| **In-call chat** | Send text/links during video call without leaving Agora screen. |
| **Read receipts in chat** | Simple “seen” for messages (if backend supports). |
| **App version + support** | Profile → “Help & Support” with WhatsApp/email and app version. |
| **Rate app prompt** | After successful review submission, soft prompt to rate on store. |

---

## Tier 3 — Finish what’s started (medium effort)

| Item | Notes |
|------|-------|
| **Chat as visit type** | UI says “coming soon”. Either enable bookable chat visits or remove the option until ready. |
| **Somali localization** | Audit hardcoded English strings; prioritize auth, booking, payment, appointment status. |
| **Reported reviews workflow** | Doctor can view reports; add “dismiss” or “hide review” if admin API exists. |
| **Promo carousel** | Replace placeholder assets with real clinic promos or remove carousel. |
| **Payment methods copy** | Profile says “cards & mobile money” but only EVC Plus works — align copy or add one more method. |

---

## Tier 4 — Nice later (post-MVP)

Don’t block launch for these.

- Multi-doctor search and marketplace
- Insurance / card payments (Stripe, etc.)
- AI symptom checker
- Pharmacy integration / e-prescription to external pharmacies
- Admin web dashboard
- Telemedicine recording / visit notes export
- Wearables / vitals integration
- Referrals to specialists

---

## Suggested MVP roadmap (8 weeks)

```
Week 1–2: Push notifications + appointment reminders + doctor profile link
Week 3:   Offline banner + join-call countdown + empty states
Week 4:   Rebook + cancel reason + appointment filters
Week 5:   Doctor quick notes + block time off
Week 6:   Help & support + Somali pass on core flows
Week 7:   Chat visit type decision (ship or hide)
Week 8:   Bug bash, tests, store assets
```

---

## Principles for this MVP

1. **One doctor, one brand** — features should deepen Dr. Xaadle’s practice, not become a doctor directory.
2. **Mobile money first** — EVC Plus matches the local market; don’t over-invest in cards yet.
3. **Reduce no-shows** — reminders and clear “join call” UX matter more than new screens.
4. **Doctor time savings** — templates, quick notes, and renewal flow beat fancy analytics.
5. **Ship incomplete features honestly** — hide “coming soon” options instead of showing broken paths.

---

## Priority pick (if you only do 5 things)

1. Push notifications  
2. Appointment reminders + join-call countdown  
3. Link patient doctor profile + reviews  
4. Rebook last visit  
5. Help & support + fix misleading payment copy  

---

*Last updated: July 2026 — regenerate after major releases.*
