# Dr Xaadle — Doctor Reports

Practice analytics for authenticated doctors. Aggregates only — no patient medical
content, message bodies, diagnoses, or prescriptions.

## Periods

| UI label | Range |
|---|---|
| Daily | Current local calendar day |
| This Week | Monday → today |
| Monthly | 1st of month → today |
| Yearly | Jan 1 → today |
| Custom | Inclusive local date range chosen by the doctor |

Dates use **local calendar day bounds** (`00:00:00.000` → `23:59:59.999`), same as the doctor home dashboard. API dates are `YYYY-MM-DD`.

## Metrics

### Patients
- **total** — distinct patients with any appointment in the period
- **new** — first-ever appointment `scheduledAt` falls in the period
- **returning** — `total − new`
- **uniqueServed** — distinct patients with `COMPLETED` appointments (no double-count)

### Consultations / Appointments
Same counts (two names for UI):
- total, completed, pending, cancelled (`CANCELLED` + `DECLINED`), missed (past `APPROVED`)
- **Rescheduled is not reported** — DB has no `RESCHEDULED` status

### Revenue
- **gross** — `Payment` with `status ∈ {SUCCESS, REFUNDED}` and `paidAt` in period
- **refunds** — `REFUNDED` with `updatedAt` in period
- **fees** — always `0` (no fee model yet)
- **net** — `gross − refunds − fees`
- Never NaN; null aggregates → `0`

### Calls (metadata only)
- audio / video by `type`
- answered (`answeredAt` set or `ended`), missed, rejected (`declined`)
- average / total duration from stored `duration` seconds
- **Cancelled not reported** — client cancel is persisted as `missed`

### Chat (metadata only)
- messages sent / received (excludes `messageType === "call"`)
- active conversations, unread conversations
- **averageResponseSeconds** — mean patient→next doctor reply gap when pairs exist; otherwise `null`
- Never selects message text or clinical fields

## Charts (`GET /api/doctors/reports/analytics`)

Query: `startDate`, `endDate`, `granularity=daily|weekly|monthly|yearly`

Series points: `revenue`, `newPatients`, `consultations.{completed,cancelled,missed}`

Patient growth chart uses monthly/yearly only.

## Comparison (`GET /api/doctors/reports/comparison`)

For monthly views: current range vs **previous calendar month**.

Percent change for: net revenue, patients, consultations, completed, cancelled.

```
percent = ((current − previous) / previous) × 100
```

If `previous === 0` or the result is non-finite → API `percentChange: null` → UI **"No previous data"**. Never Infinity/NaN.

Both sides call the same `getReports` service.

## Yearly breakdown (`GET /api/doctors/reports/yearly?year=YYYY`)

January–December. Each month calls `getReports` for that month’s full bounds.

Per month: patients, consultations, revenue (net), completed, cancelled, audio calls, video calls.

## Export (`GET /api/doctors/reports/export`)

Query: `startDate`, `endDate`, `format=pdf|csv`

- Uses **the same** `doctorReportService.getReports` as the dashboard
- PDF title: **Dr Xaadle Doctor Report** with Period, Patients, Consultations, Revenue, Appointments, Calls, Summary
- CSV mirrors the same aggregates
- No medical / message content

## API summary

| Method | Path | Auth |
|---|---|---|
| GET | `/api/doctors/reports` | Doctor JWT |
| GET | `/api/doctors/reports/analytics` | Doctor JWT |
| GET | `/api/doctors/reports/comparison` | Doctor JWT |
| GET | `/api/doctors/reports/yearly` | Doctor JWT |
| GET | `/api/doctors/reports/export` | Doctor JWT |

All routes: `authMiddleware` + `doctorOnly("DOCTOR")`. Doctor id is always `req.user.id` — never a client-supplied `doctorId`.

## Security

- Only the authenticated doctor’s session loads/export data
- Forbidden callers receive `403`
- Exports contain aggregates only

## Flutter

- Screen: `Application/lib/app/screens/doctor/doctor_reports_screen.dart`
- Provider loads summary + analytics; monthly adds comparison; yearly adds breakdown
- PDF via `Printing.layoutPdf`; CSV copied to clipboard from the export API
