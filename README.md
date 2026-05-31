# DR-Xaadle — Doctor Appointment App

A full-stack telemedicine platform that lets patients book appointments, consult doctors via video call, receive prescriptions, and make payments — all from a mobile app.

---

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Tech Stack](#tech-stack)
- [Project Structure](#project-structure)
- [Getting Started](#getting-started)
  - [Prerequisites](#prerequisites)
  - [Backend Setup](#backend-setup)
  - [Frontend Setup](#frontend-setup)
- [Environment Variables](#environment-variables)
- [API Overview](#api-overview)
- [Database Schema](#database-schema)
- [Scripts](#scripts)

---

## Overview

DR-Xaadle connects patients with doctors through a mobile-first experience. Patients can browse doctors, book appointments, join video consultations, receive digital prescriptions (PDF), track payment history, and leave reviews. Doctors manage their schedules, conduct calls, issue prescriptions, and view patient details — all in real time via WebSocket.

---

## Features

### Patient
- Register / login with JWT authentication
- Browse and search doctors by specialty
- Book appointments with availability picker
- Join video calls with doctors (Agora RTC)
- Receive and download prescription PDFs
- View prescription and payment history
- Track appointment status in real time
- Submit reviews after completed appointments
- Push notifications (Firebase FCM)
- Connectivity banner for offline detection

### Doctor
- Manage weekly schedule and availability
- Approve or decline appointment requests
- Conduct video calls with patients
- Issue digital prescriptions with PDF generation
- View patient details and medical history
- Receive real-time notifications

### General
- Secure auth with bcrypt password hashing and JWT
- Rate limiting and helmet security headers
- Real-time events via Socket.IO
- Forgot / reset password via email (Nodemailer)

---

## Tech Stack

### Backend
| Layer | Technology |
|---|---|
| Runtime | Node.js |
| Framework | Express 5 |
| Language | TypeScript |
| ORM | Prisma 7 |
| Database | PostgreSQL |
| Real-time | Socket.IO |
| Auth | JSON Web Tokens + bcryptjs |
| PDF | PDFKit |
| Email | Nodemailer |
| Video Tokens | Agora Token |
| Validation | Zod |
| Security | Helmet, express-rate-limit, xss |
| Scheduler | node-cron |

### Frontend
| Layer | Technology |
|---|---|
| Framework | Flutter 3 |
| Language | Dart |
| State / Navigation | GetX |
| HTTP Client | Dio |
| Real-time | socket_io_client |
| Video Calls | agora_rtc_engine |
| Push Notifications | Firebase Messaging + flutter_local_notifications |
| Storage | flutter_secure_storage, get_storage |
| PDF | pdf + printing |
| UI | google_fonts, cached_network_image, shimmer |
| Connectivity | connectivity_plus |

---

## Project Structure

```
DR-Xaadle/
├── backend/
│   ├── prisma/
│   │   ├── schema.prisma       # Database models
│   │   └── migrations/
│   └── src/
│       ├── controllers/        # Route handlers
│       ├── services/           # Business logic
│       ├── routes/             # Express routers
│       ├── middlewares/        # Auth, rate limit, etc.
│       ├── socket/             # Socket.IO event handlers
│       ├── jobs/               # Cron jobs
│       ├── config/             # App configuration
│       ├── lib/                # Utilities
│       ├── types/              # TypeScript types
│       ├── app.ts
│       └── server.ts
└── frontend/
    └── lib/
        ├── app/
        │   └── routes/         # GetX page routes
        ├── controllers/        # GetX controllers
        ├── core/
        │   └── network/        # Dio API client, endpoints, socket
        ├── data/
        │   └── models/         # Data models
        ├── screens/
        │   ├── auth/           # Login, forgot/reset password
        │   ├── doctor/         # Doctor-facing screens
        │   ├── patient/        # Patient-facing screens
        │   ├── main/
        │   └── splash/
        ├── widgets/            # Shared widgets
        └── main.dart
```

---

## Getting Started

### Prerequisites

- Node.js >= 20
- Flutter SDK >= 3.9
- PostgreSQL database
- Agora account (for video calls)
- Firebase project (for push notifications)

### Backend Setup

```bash
cd backend

# Install dependencies
npm install

# Set up environment variables
cp .env.example .env
# Fill in the values — see Environment Variables section

# Run database migrations
npm run prisma:migrate

# Generate Prisma client
npm run prisma:generate

# Start development server
npm run dev
```

### Frontend Setup

```bash
cd frontend

# Install Flutter dependencies
flutter pub get

# Add your google-services.json (Android) to:
#   android/app/google-services.json

# Add your GoogleService-Info.plist (iOS) to:
#   ios/Runner/GoogleService-Info.plist

# Run the app
flutter run
```

---

## Environment Variables

Create a `.env` file in the `backend/` directory:

```env
# Server
PORT=3000
NODE_ENV=development

# Database
DATABASE_URL=postgresql://user:password@localhost:5432/drxaadle

# Auth
JWT_SECRET=your_jwt_secret
JWT_EXPIRES_IN=7d

# Agora (video calls)
AGORA_APP_ID=your_agora_app_id
AGORA_APP_CERTIFICATE=your_agora_certificate

# Email (Nodemailer)
SMTP_HOST=smtp.example.com
SMTP_PORT=587
SMTP_USER=your_email@example.com
SMTP_PASS=your_email_password

# Firebase (push notifications)
FIREBASE_SERVICE_ACCOUNT_PATH=./firebase-service-account.json
```

---

## API Overview

All routes are prefixed with `/api`.

| Resource | Base Path |
|---|---|
| Auth / User | `/api/user` |
| Home | `/api/home` |
| Doctors | `/api/doctor` |
| Appointments | `/api/appointment` |
| Calls | `/api/call` |
| Prescriptions | `/api/prescription` |
| Payments | `/api/payment` |
| Notifications | `/api/notification` |
| Reviews | `/api/review` |

Protected routes require a `Bearer <token>` header.

---

## Database Schema

Core models managed by Prisma:

| Model | Description |
|---|---|
| `User` | Patients and doctors (role-based) |
| `Appointment` | Bookings with status lifecycle |
| `Schedule` | Doctor weekly availability |
| `Call` | Video call session records |
| `Prescription` | Issued prescriptions |
| `Medication` | Line items on a prescription |
| `Payment` | EVC Plus / E-Dahab transactions |
| `Review` | Patient reviews per appointment |
| `Notification` | In-app notifications |

Appointment statuses: `PENDING → APPROVED → COMPLETED` (or `DECLINED` / `CANCELLED`).  
Payment methods: `EVC_PLUS`, `E_DAHAB`.

---

## Scripts

### Backend

```bash
npm run dev           # Start dev server with hot reload
npm run build         # Compile TypeScript
npm run start         # Run compiled output
npm run prisma:migrate  # Run DB migrations
npm run prisma:generate # Regenerate Prisma client
npm run prisma:push     # Push schema without migration
npm run prisma:studio   # Open Prisma Studio GUI
```

### Frontend

```bash
flutter run           # Run on connected device/emulator
flutter build apk     # Build Android APK
flutter build ios     # Build iOS archive
flutter pub get       # Install dependencies
```
