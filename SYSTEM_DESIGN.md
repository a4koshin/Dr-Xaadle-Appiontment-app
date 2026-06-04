# DR-Xaadle — System Design Document

> Version: 1.2 · Date: 2026-06-04  
> Stack: Flutter / Node.js (Express 5) / PostgreSQL / Prisma 7 / Socket.IO / Agora RTC / Firebase FCM

---

## Table of Contents

1. [System Context](#1-system-context)
2. [Actors & Roles](#2-actors--roles)
3. [User Stories](#3-user-stories)
4. [Architecture Overview](#4-architecture-overview)
5. [Database Models](#5-database-models)
6. [API Routes](#6-api-routes)
7. [Real-time Events (Socket.IO)](#7-real-time-events-socketio)
8. [Frontend Pages — Patient](#8-frontend-pages--patient)
9. [Frontend Pages — Doctor](#9-frontend-pages--doctor)
10. [Frontend Pages — Shared / Auth](#10-frontend-pages--shared--auth)
11. [Background Jobs](#11-background-jobs)
12. [Security & Middleware](#12-security--middleware)
13. [Missing Features & Recommendations](#13-missing-features--recommendations)

---

## 1. System Context

DR-Xaadle is a mobile-first telemedicine platform targeting the Somali market. It connects patients with the clinic's single doctor for remote medical consultation — without requiring a physical visit.

```
                         ┌─────────────────────────────┐
                         │        DR-Xaadle Backend      │
  ┌──────────┐  REST/WS  │  Express 5 · Prisma · PgSQL  │  ┌───────────────┐
  │ Patient  │◄─────────►│                               │◄►│  PostgreSQL   │
  │ Flutter  │           │  Controllers → Services →     │  │  (Prisma ORM) │
  └──────────┘           │  Repositories                 │  └───────────────┘
                         │                               │
  ┌──────────┐  REST/WS  │  Socket.IO  FCM  Agora Token  │  ┌───────────────┐
  │  Doctor  │◄─────────►│  Nodemailer PDFKit node-cron  │◄►│  Firebase FCM │
  │ Flutter  │           └─────────────────────────────┬─┘  └───────────────┘
  └──────────┘                                          │
                                                        │    ┌───────────────┐
                                                        └───►│  Agora RTC    │
                                                             │  (video calls)│
                                                             └───────────────┘
```

**Key constraints:**
- Payment methods are Somali mobile money only: EVC Plus (Hormuud) and E-Dahab (Somtel).
- No admin panel exists today (see [Missing Features](#13-missing-features--recommendations)).
- **Single-doctor platform by design.** There is exactly one doctor in the system. Patients book with that doctor — there is no doctor listing, specialty search, or doctor selection step.

---

## 2. Actors & Roles

| Role | Description |
|---|---|
| `PATIENT` | Registers, books appointments with the clinic's doctor, pays, attends video calls, receives prescriptions, leaves reviews. |
| `DOCTOR` | The single clinic doctor. Manages schedule, approves/declines appointment requests, conducts video calls, writes prescriptions. |

Both roles share the same `User` table and are disambiguated by the `role` enum field. Only one `DOCTOR` account exists in a production deployment.

---

## 3. User Stories

### 3.1 Authentication

| ID | As a… | I want to… | So that… |
|---|---|---|---|
| A-01 | Visitor | Register with my full name, phone, and password | I can access the platform |
| A-02 | Visitor | Log in with phone + password | I can use the app |
| A-03 | User | Stay logged in across sessions using a refresh token | I don't need to re-login every time |
| A-04 | User | Reset my password via an email code | I can recover my account |
| A-05 | User | Log out from any device | My session is invalidated securely |

### 3.2 Patient Stories

#### Home Screen

| ID | As a patient… | I want to… | So that… |
|---|---|---|---|
| P-01 | | See my name and a greeting at the top left of the home screen | The app feels personal and I know I'm logged in to the right account |
| P-02 | | Tap a notification bell icon in the top right of the home screen | I can jump directly to my notification centre from anywhere on the home screen |
| P-03 | | See a prominent "Book your first appointment" hero card with a "Book Now" button when I have no bookings | I know exactly what to do as a new user without guessing |
| P-04 | | See a Quick Actions section below the hero card with three shortcuts: "Book Appointment", "My Prescription", and "My Payments" | I can jump to any key feature in a single tap |
| P-05 | | See the doctor's available time slots for today in a dedicated section below the quick actions | I can gauge availability at a glance without navigating away |
| P-06 | | See a "Recent Prescriptions" section at the bottom of the home screen | I can quickly reference what was last prescribed to me |
| P-07 | | See an offline connectivity banner when I have no internet | I understand why the app isn't responding |

#### Booking

| ID | As a patient… | I want to… | So that… |
|---|---|---|---|
| P-08 | | See a "Book Now" button centred in the body of the Book tab when I have no bookings | The screen is clean and the action is obvious on first use |
| P-09 | | See my full booking history list in the Book tab once I have made at least one appointment | I can review past and upcoming bookings from the same screen |
| P-10 | | View the doctor's profile (bio, rating, fee, services, availability) before booking | I can see who I'm consulting and what services are offered |
| P-11 | | Pick an available time slot for a specific date | I book at a convenient time |
| P-12 | | Fill a triage form (symptoms, severity, duration, notes) before confirming the booking | The doctor understands my condition before the call |
| P-13 | | See the real-time status of my appointment (PENDING → APPROVED) | I know if my booking was accepted |

#### Video Call

| ID | As a patient… | I want to… | So that… |
|---|---|---|---|
| P-15 | | Join a video call with my doctor when my appointment is in APPROVED status | I receive my consultation at the scheduled time |
| P-16 | | See an alert message — "No appointment approved. You can start a call when your appointment is approved." — if I attempt to start a call without an approved appointment | I understand why the call cannot connect and what action to take |

#### Payments & Prescriptions

| ID | As a patient… | I want to… | So that… |
|---|---|---|---|
| P-17 | | Pay via EVC Plus or E-Dahab using my phone number and OTP | I complete payment without a card |
| P-18 | | View my payment history and download receipts | I can audit my spending |
| P-19 | | Receive and download a PDF prescription after my appointment | I have a permanent record of prescribed medication |
| P-20 | | View my full prescription history | I can reorder medication or show a pharmacist |

#### Notifications

| ID | As a patient… | I want to… | So that… |
|---|---|---|---|
| P-21 | | Open a notification centre from the bottom navigation bar | I can review all system alerts in one place |
| P-22 | | See notifications sorted with the most recent at the top | I immediately see the latest update without scrolling |
| P-23 | | See an unread indicator (bold text / dot) on unread notifications | I can distinguish what I've already seen |
| P-24 | | Tap a notification to navigate to the relevant appointment | I can act on the update in one tap |
| P-25 | | Receive push notifications for appointment status changes | I stay informed even when the app is closed |

#### Reviews

| ID | As a patient… | I want to… | So that… |
|---|---|---|---|
| P-26 | | Leave a star rating and written review after a completed appointment | I can share my experience and help the clinic maintain quality |

#### Profile

| ID | As a patient… | I want to… | So that… |
|---|---|---|---|
| P-27 | | See my personal information (name, phone, email) at the top of the profile page | I can verify my account details quickly |
| P-28 | | See three navigation buttons on my profile page: "My Appointments", "My History", and "Help & Support" | I can reach key sections directly from the profile tab |
| P-29 | | See a "Logout" button at the bottom of the profile page | I can securely end my session |

### 3.3 Doctor Stories

| ID | As a doctor… | I want to… | So that… |
|---|---|---|---|
| D-01 | | See a dashboard with today's appointments and stats | I can plan my day |
| D-02 | | Set my weekly availability (day + start/end time + slot size) | Patients can only book when I'm free |
| D-03 | | View incoming PENDING appointment requests | I can decide who to accept |
| D-04 | | Approve or decline a PENDING appointment | I control my workload |
| D-05 | | View all appointments (all statuses, filterable) | I have a full picture of my schedule |
| D-06 | | View a patient's detail (symptoms, triage data, history) | I can prepare before the call |
| D-07 | | Join the video call with the patient at the scheduled time | I conduct the consultation |
| D-08 | | End the call and mark the appointment as completed | The appointment lifecycle closes properly |
| D-09 | | Write a prescription (medications + instructions) | The patient receives the correct treatment |
| D-10 | | View the generated PDF prescription receipt | I can review what I issued |
| D-11 | | Manage my service menu (add, edit, delete consultation types) | Patients know what I offer |
| D-12 | | Update my profile (bio, specialization, experience, fee, avatar) | My public profile stays accurate |
| D-13 | | Receive push notifications for new appointment requests | I'm alerted even when the app is closed |

---

## 4. Architecture Overview

### Backend Layers

```
HTTP Request
    │
    ▼
Rate Limit / Helmet / CORS
    │
    ▼
Auth Middleware  →  Role Guard
    │
    ▼
Zod Validation / XSS Sanitize
    │
    ▼
Controller  (thin — maps HTTP ↔ service)
    │
    ▼
Service     (business logic, Zod schemas, transactions)
    │
    ▼
Prisma ORM  →  PostgreSQL
    │
    ▼
Response helper  { success, data, message, error }
```

### Frontend Layers (Flutter/GetX)

```
Page (UI)
    │
    ▼
GetX Controller  (state, loading flags, error handling)
    │
    ▼
Repository       (API calls via Dio, socket subscriptions)
    │
    ▼
ApiClient        (Dio + interceptors for token refresh)
    │
    ▼
AppStorage       (flutter_secure_storage + get_storage)
```

---

## 5. Database Models

### 5.1 User

Primary identity table shared by patients and the doctor.

| Column | Type | Constraints | Notes |
|---|---|---|---|
| `id` | `String` (UUID) | PK | |
| `fullName` | `String` | NOT NULL | |
| `phone` | `String` | UNIQUE, NOT NULL | Login identifier |
| `email` | `String?` | UNIQUE | Optional; used for password reset |
| `password` | `String` | NOT NULL | bcrypt hash |
| `role` | `Role` enum | DEFAULT `PATIENT` | `PATIENT` \| `DOCTOR` |
| `fcmToken` | `String?` | | Firebase push token, updated on login |
| `createdAt` | `DateTime` | DEFAULT now | |
| `updatedAt` | `DateTime` | auto-update | |

**Relations:** `doctorProfile` (1:1, nullable), `appointments` (1:N), `payments` (1:N), `notifications` (1:N), `refreshTokens` (1:N), `reviews` (1:N).

---

### 5.2 DoctorProfile

Extended profile attached to a `DOCTOR` user.

| Column | Type | Constraints | Notes |
|---|---|---|---|
| `id` | `String` (UUID) | PK | |
| `userId` | `String` | FK → User, UNIQUE | |
| `bio` | `String?` | | Free-text description |
| `specialization` | `String` | NOT NULL | e.g. "General Practitioner" |
| `experienceYears` | `Int` | DEFAULT 0 | |
| `rating` | `Float` | DEFAULT 0.0 | Computed average of reviews |
| `consultationFee` | `Float` | DEFAULT 0.0 | In USD |
| `avatarUrl` | `String?` | | Hosted image URL |
| `createdAt` | `DateTime` | | |
| `updatedAt` | `DateTime` | | |

**Relations:** `availability` (1:N), `services` (1:N), `reviews` (1:N).

---

### 5.3 Availability

Weekly recurring schedule slots for a doctor.

| Column | Type | Constraints | Notes |
|---|---|---|---|
| `id` | `String` | PK | |
| `doctorId` | `String` | FK → DoctorProfile | |
| `dayOfWeek` | `DayOfWeek` enum | NOT NULL | `MONDAY`…`SUNDAY` |
| `startTime` | `String` | NOT NULL | `"08:00"` (24h format) |
| `endTime` | `String` | NOT NULL | `"17:00"` |
| `slotDuration` | `Int` | NOT NULL | Minutes per appointment slot |

> Unique constraint: `(doctorId, dayOfWeek)` — one availability record per day per doctor.

---

### 5.4 DoctorService

Menu of consultation types the doctor offers.

| Column | Type | Notes |
|---|---|---|
| `id` | `String` | PK |
| `doctorId` | `String` | FK → DoctorProfile |
| `name` | `String` | e.g. "General Consultation", "Follow-up" |
| `description` | `String?` | |
| `price` | `Float` | |
| `durationMinutes` | `Int` | Estimated call length |

---

### 5.5 Appointment

Core booking record — connects patient to the doctor's time slot.

| Column | Type | Notes |
|---|---|---|
| `id` | `String` | PK |
| `patientId` | `String` | FK → User |
| `scheduledAt` | `DateTime` | Exact UTC timestamp of the slot |
| `slotDuration` | `Int` | Minutes (inherited from Availability) |
| `status` | `AppointmentStatus` | See lifecycle below |
| `symptoms` | `String` | Triage: what the patient described |
| `severity` | `Int` | Triage: 1–5 scale |
| `duration` | `String` | Triage: how long symptoms lasted (e.g. "3 days") |
| `notes` | `String?` | Triage: optional extra notes |
| `agoraChannel` | `String` | UNIQUE; auto-generated UUID for the video channel |
| `reminded1h` | `DateTime?` | Timestamp when the 1-hour reminder was sent |
| `reminded15m` | `DateTime?` | Timestamp when the 15-minute reminder was sent |
| `createdAt` | `DateTime` | |
| `updatedAt` | `DateTime` | |

**Status lifecycle:**
```
PENDING ──► APPROVED ──► COMPLETED
   │              │
   ▼              ▼
DECLINED       CANCELLED  (patient cancels)
```

**Relations:** `patient`, `payment` (1:1), `prescription` (1:1), `callSession` (1:1), `review` (1:1), `notifications` (1:N).

---

### 5.6 CallSession

Records a video call tied to an appointment.

| Column | Type | Notes |
|---|---|---|
| `id` | `String` | PK |
| `appointmentId` | `String` | FK → Appointment, UNIQUE |
| `startedAt` | `DateTime` | When the call began |
| `endedAt` | `DateTime?` | When the call was terminated |
| `duration` | `Int?` | Seconds (computed at end) |

---

### 5.7 Prescription

One prescription per completed appointment.

| Column | Type | Notes |
|---|---|---|
| `id` | `String` | PK |
| `appointmentId` | `String` | FK → Appointment, UNIQUE |
| `notes` | `String?` | General doctor notes |
| `createdAt` | `DateTime` | |

**Relations:** `medications` (1:N).

---

### 5.8 Medication

Line items on a prescription.

| Column | Type | Notes |
|---|---|---|
| `id` | `String` | PK |
| `prescriptionId` | `String` | FK → Prescription |
| `name` | `String` | Drug name |
| `dosage` | `String` | e.g. "500mg" |
| `frequency` | `String` | e.g. "Twice daily" |
| `duration` | `String` | e.g. "7 days" |
| `instructions` | `String?` | Special instructions |

---

### 5.9 Payment

Mobile money transaction record per appointment.

| Column | Type | Notes |
|---|---|---|
| `id` | `String` | PK |
| `appointmentId` | `String` | FK → Appointment, UNIQUE |
| `patientId` | `String` | FK → User |
| `amount` | `Float` | In USD |
| `method` | `PaymentMethod` | `EVC_PLUS` \| `E_DAHAB` |
| `status` | `PaymentStatus` | `PENDING` → `SUCCESS` \| `FAILED` |
| `phoneNumber` | `String` | Patient's payment phone |
| `transactionId` | `String?` | Gateway reference ID |
| `createdAt` | `DateTime` | |
| `updatedAt` | `DateTime` | |

---

### 5.10 Review

Patient review after a completed appointment.

| Column | Type | Notes |
|---|---|---|
| `id` | `String` | PK |
| `appointmentId` | `String` | FK → Appointment, UNIQUE |
| `patientId` | `String` | FK → User |
| `doctorProfileId` | `String` | FK → DoctorProfile |
| `rating` | `Int` | 1–5 stars |
| `comment` | `String?` | Optional text |
| `createdAt` | `DateTime` | |

---

### 5.11 Notification

In-app notification record.

| Column | Type | Notes |
|---|---|---|
| `id` | `String` | PK |
| `userId` | `String` | FK → User (recipient) |
| `appointmentId` | `String?` | FK → Appointment (context) |
| `title` | `String` | Short heading |
| `body` | `String` | Full message |
| `isRead` | `Boolean` | DEFAULT false |
| `createdAt` | `DateTime` | |

---

### 5.12 RefreshToken

Persistent token for silent re-authentication.

| Column | Type | Notes |
|---|---|---|
| `id` | `String` | PK |
| `userId` | `String` | FK → User |
| `token` | `String` | UNIQUE; hashed |
| `expiresAt` | `DateTime` | |
| `createdAt` | `DateTime` | |

---

### 5.13 PasswordResetCode

OTP issued during the forgot-password flow.

| Column | Type | Notes |
|---|---|---|
| `id` | `String` | PK |
| `email` | `String` | Must match a User.email |
| `code` | `String` | 6-digit OTP |
| `expiresAt` | `DateTime` | 15 minutes from creation |
| `used` | `Boolean` | DEFAULT false; single-use |

---

### Entity Relationship (abbreviated)

```
User ──────────────1 DoctorProfile ──1:N── Availability
 │                        │ 1:N
 │                        DoctorService
 │                        │ 1:N
 │                        Review ◄──────────────────────┐
 │ 1:N                                                   │
 Appointment ──1:1── Payment                             │
      │       ──1:1── Prescription ──1:N── Medication   │
      │       ──1:1── CallSession                        │
      │       ──1:1── Review ──────────────────────────►┘
      │       ──1:N── Notification
      │
User ──1:N── Notification
User ──1:N── RefreshToken
```

---

## 6. API Routes

Base prefix: `/api`. All protected routes require `Authorization: Bearer <access_token>`.

### 6.1 Auth / User — `/api/user`

| Method | Path | Auth | Role | Description |
|---|---|---|---|---|
| `POST` | `/register` | — | — | Register a new user |
| `POST` | `/login` | — | — | Login, returns `accessToken` + `refreshToken` |
| `POST` | `/logout` | — | — | Invalidate refresh token |
| `POST` | `/refresh` | — | — | Exchange refresh token for new access token |
| `GET` | `/me` | ✓ | ANY | Get current user profile |
| `PATCH` | `/fcm-token` | ✓ | ANY | Update Firebase push token |
| `POST` | `/forgot-password` | — | — | Send OTP to email |
| `POST` | `/reset-password` | — | — | Verify OTP + set new password |

### 6.2 Home — `/api/home`

| Method | Path | Auth | Role | Description |
|---|---|---|---|---|
| `GET` | `/patient` | ✓ | PATIENT | Patient home: doctor profile summary, recent appointment |
| `GET` | `/doctor` | ✓ | DOCTOR | Doctor home: today's stats, upcoming appointments |

### 6.3 Doctor — `/api/doctor`

| Method | Path | Auth | Role | Description |
|---|---|---|---|---|
| `GET` | `/profile` | ✓ | ANY | Get doctor profile (with services and availability) |
| `GET` | `/slots?date=YYYY-MM-DD` | ✓ | ANY | Get available time slots for a date |
| `PUT` | `/availability` | ✓ | DOCTOR | Replace entire weekly availability |
| `PATCH` | `/profile` | ✓ | DOCTOR | Update doctor profile fields |
| `GET` | `/services` | ✓ | ANY | List all doctor services |
| `POST` | `/services` | ✓ | DOCTOR | Create a new service |
| `PATCH` | `/services/:id` | ✓ | DOCTOR | Update a service |
| `DELETE` | `/services/:id` | ✓ | DOCTOR | Delete a service |

### 6.4 Appointments — `/api/appointment`

| Method | Path | Auth | Role | Description |
|---|---|---|---|---|
| `POST` | `/` | ✓ | PATIENT | Book an appointment (triage + slot selection) |
| `GET` | `/my` | ✓ | PATIENT | Patient's own appointment list |
| `GET` | `/pending` | ✓ | DOCTOR | All PENDING appointments |
| `GET` | `/all` | ✓ | DOCTOR | All appointments (all statuses) |
| `GET` | `/:id` | ✓ | ANY | Get a single appointment by ID |
| `PATCH` | `/:id/approve` | ✓ | DOCTOR | Approve a PENDING appointment |
| `PATCH` | `/:id/decline` | ✓ | DOCTOR | Decline a PENDING appointment |
| `PATCH` | `/:id/cancel` | ✓ | PATIENT | Cancel an APPROVED appointment |
| `PATCH` | `/:id/complete` | ✓ | DOCTOR | Mark appointment as COMPLETED |

### 6.5 Calls — `/api/call`

| Method | Path | Auth | Role | Description |
|---|---|---|---|---|
| `GET` | `/token/:appointmentId` | ✓ | ANY | Generate Agora RTC token for the call channel |
| `POST` | `/end/:appointmentId` | ✓ | ANY | End the call, record session duration |

### 6.6 Prescriptions — `/api/prescription`

| Method | Path | Auth | Role | Description |
|---|---|---|---|---|
| `POST` | `/:appointmentId` | ✓ | DOCTOR | Create a prescription with medications |
| `GET` | `/:appointmentId` | ✓ | ANY | Get prescription data (JSON) |
| `GET` | `/:appointmentId/pdf` | ✓ | ANY | Stream prescription as PDF |

### 6.7 Payments — `/api/payment`

| Method | Path | Auth | Role | Description |
|---|---|---|---|---|
| `POST` | `/webhook` | — | — | Hormuud/Somtel gateway callback (public) |
| `POST` | `/initiate` | ✓ | PATIENT | Start a mobile money payment |
| `POST` | `/confirm` | ✓ | PATIENT | Confirm payment with OTP |
| `GET` | `/:appointmentId/receipt` | ✓ | PATIENT | Get payment receipt data |

### 6.8 Reviews — `/api/review`

| Method | Path | Auth | Role | Description |
|---|---|---|---|---|
| `GET` | `/` | — | — | List all public reviews |
| `POST` | `/` | ✓ | PATIENT | Submit a review for a completed appointment |

### 6.9 Notifications — `/api/notification`

| Method | Path | Auth | Role | Description |
|---|---|---|---|---|
| `GET` | `/` | ✓ | ANY | Get all notifications for the current user |
| `PATCH` | `/read-all` | ✓ | ANY | Mark all notifications as read |
| `PATCH` | `/:id/read` | ✓ | ANY | Mark a single notification as read |

---

## 7. Real-time Events (Socket.IO)

The client connects to the backend WebSocket server and joins a private room keyed by their `userId`.

### Connection Flow

```
client.emit('join', { userId })
  → server: socket.join(userId)
```

### Server → Client Events

| Event | Payload | Trigger |
|---|---|---|
| `appointment:update` | `{ appointmentId, status }` | Doctor approves / declines / completes |
| `notification:new` | `{ id, title, body }` | Any new notification created for the user |
| `call:incoming` | `{ appointmentId, channel }` | Doctor initiates the call |
| `call:ended` | `{ appointmentId }` | Either party ends the call |

---

## 8. Frontend Pages — Patient

All patient pages live under `frontend/lib/screens/patient/`. The shell (`patientShellPage.dart`) hosts the bottom navigation.

### Bottom Navigation Tabs

| Tab | Icon | Page | Notes |
|---|---|---|---|
| Home | house | `homePage.dart` | App entry point; notification bell lives in the top-right app bar |
| Book | calendar\_plus | `appointmentsPage.dart` | "Book Now" CTA or booking history |
| Notifications | bell (alert) | `notificationsPage.dart` | Shows unread badge count |
| Profile | person | `profilePage.dart` | Personal info + shortcuts + logout |

---

### P1 — Home Page (`homePage.dart`)

**Purpose:** Entry point after login. Surfaces the most important actions in a prioritised feed.

**App Bar:**
- **Top left:** Patient's first name + contextual greeting (e.g. "Good morning, Ahmed")
- **Top right:** Notification bell icon — taps navigate to P15 (Notifications Page); shows a badge with unread count

**Scrollable body (top to bottom):**

1. **Hero card — "Book your first appointment"**
   - Shown when the patient has zero bookings
   - Headline: "Book your first appointment"
   - Brief description of the clinic's doctor (name, specialization, rating)
   - Prominent **"Book Now"** button → navigates to P2 (Doctor Profile) to begin booking
   - Replaced by an active appointment status banner once at least one booking exists

2. **Quick Actions section** (3 equal-width cards in a row)
   - **Book Appointment** → navigates to P2 (Doctor Profile) to begin booking
   - **My Prescription** → navigates to P13 (Prescription History)
   - **My Payments** → navigates to P10 (Payment History)

3. **Today's Availability** section
   - Horizontal list of today's open time slots pulled from the doctor's schedule
   - Tap any slot to start the booking flow pre-filled with that time → navigates to P3 (Availability Picker)
   - Calls `GET /api/doctor/slots?date=<today>`

4. **Recent Prescriptions** section
   - Last 2–3 prescriptions as compact cards: date, medication count
   - "See all" link → navigates to P13

**Persistent:**
- Connectivity banner (`connectivityBanner.dart`) appears at the very top when offline

**Controller:** `homeController.dart` → calls `GET /api/home/patient`

---

### P2 — Doctor Profile Page (`doctorProfilePage.dart`)

**Purpose:** Full profile of the clinic's doctor. This is the single entry point before booking — there is no doctor list or search; patients go directly to this screen.

**Content:**
- Avatar, name, specialization, years of experience, rating stars, consultation fee
- Bio text
- Service list with prices and estimated call durations
- **"Book Appointment"** CTA button → navigates to P3 (Availability Picker)

**Controller:** `doctorController.dart` → calls `GET /api/doctor/profile`

---

### P3 — Availability Picker Page (`availabilityPickerPage.dart`)

**Purpose:** Date + time slot selection.

**Content:**
- Horizontal date carousel (next 14 days)
- Available time slots grid for selected date
- "Next" button → navigates to P4 (Triage Form)

**Controller:** `appointmentController.dart` → calls `GET /api/doctor/slots?date=`

---

### P4 — Triage Form Page (`triageFormPage.dart`)

**Purpose:** Capture symptoms and clinical context before booking.

**Fields:**
- Symptoms (multi-line text)
- Severity (slider 1–5)
- Duration of symptoms (e.g. "3 days")
- Notes (optional)

**On submit:** calls `POST /api/appointment` → navigates to P5

---

### P5 — Appointment Status Page (`appointmentStatusPage.dart`)

**Purpose:** Real-time status tracking for a booked appointment.

**States shown:**
- PENDING — waiting for doctor approval
- APPROVED — approved; show countdown timer and "Pay" / "Join Call" buttons
- DECLINED — declined; show reason if available
- COMPLETED — completed; show prescription and review buttons
- CANCELLED — cancelled by patient

**Controller:** `appointmentController.dart` + Socket.IO listener for `appointment:update`

---

### P6 — Book Page (`appointmentsPage.dart`)

**Purpose:** The "Book" bottom navigation tab. Adapts its content based on whether the patient has existing bookings.

**Empty state (no bookings yet):**
- Centred in the body: a single prominent **"Book Now"** button
- Brief subtitle: e.g. "You haven't booked an appointment yet."
- Tapping "Book Now" → navigates to P2 (Doctor Profile) — the single doctor's profile is shown directly, with no list or search step

**Populated state (one or more bookings exist):**
- The "Book Now" button moves to a floating action button (FAB) in the bottom-right corner
- Scrollable booking history list appears:
  - Filter chips: All / Upcoming / Completed / Cancelled / Declined
  - Appointment cards: scheduled date & time, status badge, doctor name
  - Tap a card → navigates to P5 (Appointment Status Page)

**Controller:** `appointmentController.dart` → calls `GET /api/appointment/my`

---

### P7 — Payment Page (`paymentPage.dart`)

**Purpose:** Choose payment method and enter phone number.

**Content:**
- Appointment summary (doctor, fee, date)
- Payment method selector: EVC Plus / E-Dahab
- Phone number input (auto-fills from profile)
- "Pay Now" button → calls `POST /api/payment/initiate` → navigates to P8

---

### P8 — Payment OTP Page (`paymentOtpPage.dart`)

**Purpose:** Enter the OTP received via mobile money.

**Content:**
- 6-digit OTP input
- Timer countdown
- Resend button (after timer expires)
- Confirm button → calls `POST /api/payment/confirm`

---

### P9 — Receipt Page (`receiptPage.dart`)

**Purpose:** Payment confirmation receipt.

**Content:**
- Transaction reference
- Amount paid
- Doctor name, appointment date
- Download / share option

**Controller:** `paymentController.dart` → calls `GET /api/payment/:appointmentId/receipt`

---

### P10 — Payment History Page (`paymentHistoryPage.dart`)

**Purpose:** Full list of past transactions.

**Content:**
- Payment cards: date, amount, status badge, method icon
- Tap to view receipt

---

### P11 — Call Page — Patient (`callPage.dart`)

**Purpose:** Agora RTC video call screen. Only reachable when the patient has an APPROVED appointment.

**Guard — No approved appointment:**
Before entering the call screen, the controller checks for an APPROVED appointment. If none exists, a modal alert dialog is shown **instead of entering the call**:

> **"No appointment approved"**
> _"You can start a call when your appointment is approved."_
>
> \[ OK \]

The patient is returned to the previous screen after dismissing the alert. No Agora token is requested.

**Call screen content (approved appointment only):**
- Full-screen remote video (doctor)
- PIP self-view (patient, bottom corner)
- Control bar: mute microphone / toggle camera / end call
- Call duration timer (top centre)

**Controller:** `callController.dart`
- Pre-condition check: appointment status must be `APPROVED`
- On pass: calls `GET /api/call/token/:appointmentId` to retrieve Agora token
- On end: calls `POST /api/call/end/:appointmentId`

---

### P12 — Prescription Page (`prescriptionPage.dart`)

**Purpose:** View prescription details in-app.

**Content:**
- Doctor name and appointment date
- Medication list: name, dosage, frequency, duration, instructions
- "Download PDF" button → calls `GET /api/prescription/:appointmentId/pdf`

---

### P13 — Prescription History Page (`prescriptionHistoryPage.dart`)

**Purpose:** List all prescriptions across appointments.

**Content:**
- Prescription cards: date, doctor, medication count
- Tap to open P12

---

### P14 — Review Page (`reviewPage.dart`)

**Purpose:** Submit a review after a completed appointment.

**Content:**
- Star rating (1–5)
- Written comment (optional)
- Submit button → calls `POST /api/review`

---

### P15 — Notifications Page (`notificationsPage.dart`)

**Purpose:** In-app notification centre. Accessible from both the bottom navigation bar (bell/alert tab) and the home screen app-bar bell icon.

**App Bar:**
- Title: "Notifications"
- "Mark all as read" action (icon or text button, top right) — calls `PATCH /api/notification/read-all`

**Content:**
- Notification list sorted **newest first** (descending `createdAt`)
- Each notification card shows:
  - Title (bold if unread)
  - Body text
  - Relative timestamp (e.g. "5 minutes ago", "Yesterday")
  - Unread dot indicator on the left edge
- Tap any notification → marks it as read (`PATCH /api/notification/:id/read`) and deep-links to the related appointment status page (P5) if an `appointmentId` is present
- Empty state: "You have no notifications yet."

**Real-time:** new `notification:new` Socket.IO events prepend a card to the top of the list without requiring a pull-to-refresh.

**Controller:** `notificationController.dart` → calls `GET /api/notification`

---

### P16 — Patient Profile Page (`profilePage.dart`)

**Purpose:** Personal account hub. Surfaces identity information and provides quick-links to key sections of the app.

**Layout (top to bottom):**

1. **Personal Information card**
   - Avatar / initials circle
   - Full name (read-only display)
   - Phone number (read-only)
   - Email address (read-only, shown only if set)

2. **Navigation Buttons** (three full-width list tiles):
   - **My Appointments** → navigates to P6 (Book Page, filtered to All appointments)
   - **My History** → navigates to P13 (Prescription History) or a combined medical history page
   - **Help & Support** → navigates to a Help page (FAQ / contact form — see [Missing Features](#13-missing-features--recommendations))

3. **Logout Button** (pinned at the bottom of the page, outside the scroll area)
   - Tapping shows a confirmation dialog: "Are you sure you want to log out?"
   - On confirm: calls `POST /api/user/logout`, clears secure storage, routes to Login

**Controller:** `authController.dart` (for logout) + reads stored user data from `AppStorage`

---

## 9. Frontend Pages — Doctor

All doctor pages live under `frontend/lib/screens/doctor/`. The shell (`doctorShellPage.dart`) hosts the bottom navigation.

### Bottom Navigation Tabs

| Tab | Icon | Page |
|---|---|---|
| Home | house | `homePage.dart` |
| Patients | people | `patientsPage.dart` |
| Schedule | calendar | `schedulePage.dart` |
| Profile | person | `profilePage.dart` |

---

### D1 — Doctor Home Page (`homePage.dart`)

**Purpose:** Dashboard overview for the doctor.

**Content:**
- Today's appointment count
- Pending requests badge
- Upcoming appointment cards with patient names and times
- Quick action: "View All Pending"

**Controller:** `doctorHomeController.dart` → calls `GET /api/home/doctor`

---

### D2 — Patients Page (`patientsPage.dart`)

**Purpose:** List of all patients who have booked appointments.

**Content:**
- Patient list with name, last appointment date, status
- Search bar
- Tap to view patient detail (D3)

**Controller:** `appointmentController.dart` → calls `GET /api/appointment/all`

---

### D3 — Patient Detail Page (`patientDetailPage.dart`)

**Purpose:** Full triage and appointment context for a specific patient.

**Content:**
- Patient name and contact
- Triage details: symptoms, severity, duration, notes
- Appointment date and status
- Action buttons: Approve / Decline (if PENDING), Write Prescription (if COMPLETED)

---

### D4 — Schedule Page (`schedulePage.dart`)

**Purpose:** Set and view weekly availability.

**Content:**
- Day-of-week selector (Mon–Sun)
- For each active day: start time, end time, slot duration
- Save button → calls `PUT /api/doctor/availability`
- Upcoming appointments calendar view

---

### D5 — Services Manager Page (`servicesManagerPage.dart`)

**Purpose:** CRUD management of doctor's service menu.

**Content:**
- Service list with name, price, duration
- Add service FAB → modal form
- Swipe to edit / delete

**Controller:** `doctorController.dart` → calls `/api/doctor/services`

---

### D6 — Call Page — Doctor (`callPage.dart`)

**Purpose:** Doctor-side Agora RTC video call.

**Content:** Same layout as patient call page (full-screen video, mute/cam/end controls).

**On end:** calls `POST /api/call/end/:appointmentId` → navigates to write prescription (D7)

---

### D7 — Write Prescription Page (`writePrescriptionPage.dart`)

**Purpose:** Compose and submit a prescription after the call.

**Content:**
- "Add Medication" button → form: name, dosage, frequency, duration, instructions
- General notes text area
- Medication list preview
- Submit → calls `POST /api/prescription/:appointmentId`

**Controller:** `prescriptionController.dart`

---

### D8 — Prescription Receipt Page (`prescriptionReceiptPage.dart`)

**Purpose:** Confirm the prescription was issued and allow PDF preview.

**Content:**
- Issued prescription summary
- "View PDF" link → calls `GET /api/prescription/:appointmentId/pdf`

---

### D9 — Doctor Profile Page (`profilePage.dart`)

**Purpose:** Edit professional profile details.

**Content:**
- Avatar (upload)
- Bio, specialization, experience years, consultation fee
- Save button → calls `PATCH /api/doctor/profile`
- Logout

---

## 10. Frontend Pages — Shared / Auth

### S1 — Splash Page (`splashPage.dart`)

**Purpose:** App initialisation and routing decision.

**Logic:**
1. Check stored access token
2. If valid: route to patient shell or doctor shell based on role
3. If invalid: route to Login

---

### S2 — Login Page (`loginPage.dart`)

**Content:** Phone + password fields, login button, "Forgot password?" link.

**Controller:** `authController.dart` → calls `POST /api/user/login`

---

### S3 — Register Page (`registerPage.dart`)

**Content:** Full name, phone, email (optional), password, confirm password, role selector.

**Controller:** `authController.dart` → calls `POST /api/user/register`

---

### S4 — Forgot Password Page (`forgotPasswordPage.dart`)

**Content:** Email input → calls `POST /api/user/forgot-password`.

---

### S5 — Reset Password Page (`resetPasswordPage.dart`)

**Content:** OTP input + new password + confirm password → calls `POST /api/user/reset-password`.

---

## 11. Background Jobs

`backend/src/jobs/reminderJob.ts` — runs via `node-cron`.

| Job | Schedule | Action |
|---|---|---|
| 1-hour reminder | Every minute (checks upcoming appointments) | Sends FCM push + in-app notification to patient and doctor if appointment is within 60 minutes and `reminded1h` is null |
| 15-minute reminder | Every minute | Same logic for 15-minute window |

Both jobs stamp the `reminded1h` / `reminded15m` column after firing to prevent duplicate notifications.

---

## 12. Security & Middleware

| Middleware | Purpose |
|---|---|
| `helmet` | Sets security headers (CSP, HSTS, etc.) |
| `express-rate-limit` | Auth routes: 10 req/15min per IP |
| `authMiddleware` | Validates `Bearer` JWT, attaches `req.user` |
| `roleMiddleware` (`doctorOnly`) | Restricts routes to a specific role |
| `validateMiddleware` | Zod schema validation of `req.body` |
| `validateQuery` | Zod schema validation of `req.query` |
| `sanitizeMiddleware` | XSS scrub on all string inputs |
| `errorMiddleware` | Global error handler, formats response |
| bcryptjs | Password hashing at rest |
| Refresh tokens | Short-lived JWTs (access: 15min suggested) + rotating refresh tokens stored hashed |

---

## 13. Missing Features & Recommendations

The items below are either implied by the domain, common in telemedicine apps, or required for production readiness. They are not yet implemented.

### Critical / High Priority

| # | Feature | Reason |
|---|---|---|
| 1 | **Admin Panel** | No way to manage the doctor account, view platform stats, or moderate content without direct DB access. A simple web dashboard (doctor onboarding, user management, payment audit) is essential. |
| 2 | **File/avatar uploads** | `DoctorProfile.avatarUrl` is a URL field but there is no upload endpoint. Need `POST /api/upload` with S3-compatible storage. |
| 3 | **Appointment rescheduling** | Patients can only cancel; they can't reschedule. Add `PATCH /appointment/:id/reschedule` with a new `scheduledAt`. |
| 4 | **Payment refund flow** | No refund endpoint exists. If an appointment is declined after payment, the patient must be refunded. |

### Medium Priority

| # | Feature | Reason |
|---|---|---|
| 5 | **Medical history / past prescriptions visible to doctor** | The patient detail page should show the full prescription history for that patient. The data exists but the API surface needs a patient-history endpoint. |
| 6 | **Doctor earnings / payout dashboard** | The doctor needs visibility into total earnings per period and a payout request mechanism. |
| 7 | **In-call text chat** | Video calls can drop. A Socket.IO-based chat per appointment channel provides a fallback. |
| 8 | **Appointment confirmation email** | Currently only OTP emails are sent. A booking confirmation and reminder email to the patient improves trust. |
| 9 | **Review moderation** | Reviews are public but there is no report or moderation mechanism. |
| 10 | **Token blacklist / logout from all devices** | `POST /logout` should accept a flag to revoke all refresh tokens for a user (useful after password reset). |

### Lower Priority / Nice-to-Have

| # | Feature | Reason |
|---|---|---|
| 11 | **Waitlist for full slots** | If all slots are booked, allow patients to join a waitlist and get notified if a cancellation opens up. |
| 12 | **Patient health profile** | Persistent fields like age, blood type, known allergies, and chronic conditions would give the doctor better context and reduce triage repetition. |
| 13 | **Prescription renewal flow** | Allow patients to request a renewal of a previous prescription without booking a new appointment. |
| 14 | **Multi-language support (Somali / Arabic)** | The target market is Somali-speaking; internationalisation via Flutter's `l10n` package would improve adoption. |
| 15 | **Offline appointment caching** | Use Hive or sqflite to cache the patient's upcoming appointments so they're visible without connectivity. |
| 16 | **Doctor rating auto-update** | Currently `DoctorProfile.rating` is a static field. It should be a computed average recalculated whenever a new review is saved. |
| 17 | **Analytics / observability** | No logging or APM in place. Add structured logging (pino/winston) and error tracking (Sentry) before production. |
| 18 | **CI/CD pipeline** | No deployment pipeline. Add GitHub Actions for lint + test + Docker build. |
| 19 | **API versioning** | Prefix all routes with `/api/v1/` to allow non-breaking evolution. |
