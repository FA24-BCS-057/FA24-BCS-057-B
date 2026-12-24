# Assignment 4 — SylvaAcad 057 (Student Record Management System)

**Submitted by:** Samiya (**FA24-BCS-057**, Section B)  
**Course:** CSC303 — Mobile Application Development (CLO-3)  
**Design System:** Botanical Heritage Registrar Console *(Heritage Botanical Pine `#123524`, Verdant Sage-Emerald `#267352`, Soft Linen Parchment `#FBF8F1`, Antique Champagne Gold `#C59B43`, Plus Jakarta Sans)*

---

## Overview

**SylvaAcad 057** is an offline-first, university-grade **Student Record Management System** built with Flutter, Riverpod, local SQLite (`sqflite` / `sqflite_common_ffi`), and real **Supabase PostgreSQL** cloud synchronization. Every CRUD action executes immediately against local SQLite so registrar workflows continue seamlessly with zero internet access, while an automatic background synchronization engine reconciles creations, edits, and soft-delete tombstones whenever connectivity returns.

---

## Key Features

- **10 Complete Administrative Screens:**
  1. **Academic Splash View** — Animated Botanical Laurel Crest with local SQLite initialization and crash/restart recovery.
  2. **Registrar Onboarding Tour** — 3-slide visual walkthrough of offline-first persistence, cloud sync, and dual-view ledger.
  3. **Registrar Executive Dashboard** — 100% SQLite-backed KPIs (Total Records, Active Students, Recently Added, Departments, Sync Queue counts), interactive **Department Donut Chart**, **Semester Matrix Pills**, and Recent Enrollments.
  4. **Dual-Mode Student Directory** — Instant toggle between **Registrar Profile Cards** and an **Academic Data Table / Ledger View** with live search, department/semester filters, and sorting.
  5. **Enroll Student Form** — Full validation with local + cloud duplicate **Roll Number** and **Registration Number** protection.
  6. **Student Academic Dossier (Details)** — Complete profile, revision version, sync status metadata, Edit, and confirmed Soft-Delete Tombstone action.
  7. **Edit Student Record** — Updates SQLite immediately (incrementing `version` and marking `pending`) and queues automatic cloud sync.
  8. **Precision Search & Filter Console** — Multi-facet lookup by Name, Roll Number, Registration Number, Department, Semester, Sync Status, and Sort order.
  9. **Synchronization Monitor** — Pending / Syncing / Synced / Failed counters, Last Sync timestamp, **Manual Sync**, **Retry Failed**, and a chronological **Vertical Synchronization Audit Timeline**.
  10. **Console Settings** — SQLite storage telemetry, **Supabase Cloud Connection** setup dialog (rejects `service_role` keys), auto-sync toggle, polling interval, and onboarding replay.

---

## Offline-First & Conflict Resolution Architecture

- **Local-First SQLite (`lib/data/local/sylva_local_database.dart`):**
  - Stores `students` (with `version`, `sync_status`, `last_error`, `deleted_at`) and `sync_audit_logs`.
  - Partial unique indexes (`WHERE deleted_at IS NULL`) enforce case-insensitive uniqueness for `roll_number` and `registration_number`.
  - Crash/restart recovery automatically resets any interrupted `syncing` records back to `pending` on app boot.
- **Automatic Background Sync (`lib/data/sync/sylva_sync_engine.dart`):**
  - Monitors `connectivity_plus` transport changes and runs a configurable periodic retry loop.
  - Never trusts connectivity alone: wraps real Supabase HTTP operations with timeouts and exception classification (`network`, `timeout`, `server`, `conflict`, `unauthorized`).
  - Processes each record independently so partial failures never block healthy records.
  - Uses idempotent UUID-keyed upserts (`onConflict: 'id'`) so repeated sync attempts never create duplicates.
- **Conflict Resolution Strategy (Optimistic Version + UTC Timestamp Merge):**
  - Before pushing a local change, the sync engine fetches the remote row by UUID `id`.
  - If the remote revision has a strictly higher `version` (or equal `version` with a strictly newer UTC `updated_at`), the engine preserves the newer cloud revision locally and records a `conflict_resolved` audit entry instead of silently overwriting newer data.
- **Tombstone Deletions:**
  - Deleting a student sets `deleted_at` locally (removing it immediately from active UI) and propagates the soft-delete timestamp to Supabase PostgreSQL on sync.

---

## Technology Stack

- **Framework:** Flutter 3.24+ & Dart 3.5+ (Material 3)
- **State Management:** `flutter_riverpod`
- **Local Database:** `sqflite` + `sqflite_common_ffi`
- **Cloud Database:** `supabase_flutter` (PostgreSQL)
- **Connectivity:** `connectivity_plus`
- **Typography & Formatting:** `google_fonts` (`Plus Jakarta Sans`), `intl`, `uuid`, `shared_preferences`

---

## Backend Setup (Supabase PostgreSQL)

1. Create a new project in [Supabase](https://supabase.com/).
2. Open **SQL Editor** in your Supabase dashboard and run [`supabase_students_schema.sql`](./supabase_students_schema.sql).
3. Copy your **Project URL** and **Public Anon Key** from **Project Settings -> API** (never use a `service_role` secret key in Flutter).

---

## Environment Configuration & Running the App

### Option 1 — Run via `--dart-define` (Recommended)
```bash
flutter pub get
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR-PROJECT-REF.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_PUBLIC_ANON_KEY
```

### Option 2 — Configure at Runtime
Launch the app and open **Settings -> Configure Supabase Connection** to enter your Project URL and Public Anon Key (persisted locally in `SharedPreferences` without committing secrets to Git).

### Run Automated Tests
```bash
flutter analyze
flutter test
```

---

## Required Submission Screenshots (`Screenshots/`)

1. Main Dashboard
2. Student Directory (Cards & Ledger Table)
3. Add Student Form
4. Student Details Dossier
5. Edit Student Screen
6. Search & Filter Console
7. Synchronization Dashboard & Audit Timeline
8. Offline Functionality Demonstration
9. Supabase Cloud Database (`students` table) Records


## Application Output Screenshots

<p align="center">
  <img src="Screenshots/01_main_dashboard.png" width="230" alt="SylvaAcad 057 Main Dashboard" />
  &nbsp;
  <img src="Screenshots/02_student_directory_cards.png" width="230" alt="SylvaAcad 057 Student Cards" />
  &nbsp;
  <img src="Screenshots/03_student_directory_table.png" width="230" alt="SylvaAcad 057 Academic Ledger Table" />
</p>
<p align="center">
  <img src="Screenshots/04_add_student_form.png" width="230" alt="SylvaAcad 057 Enroll Student Form" />
  &nbsp;
  <img src="Screenshots/05_student_details_dossier.png" width="230" alt="SylvaAcad 057 Student Details Dossier" />
  &nbsp;
  <img src="Screenshots/06_edit_student_form.png" width="230" alt="SylvaAcad 057 Edit Student Form" />
</p>
<p align="center">
  <img src="Screenshots/07_search_and_filter.png" width="230" alt="SylvaAcad 057 Search & Filter" />
  &nbsp;
  <img src="Screenshots/08_sync_monitor_timeline.png" width="230" alt="SylvaAcad 057 Sync Monitor & Timeline" />
  &nbsp;
  <img src="Screenshots/09_offline_functionality.png" width="230" alt="SylvaAcad 057 Offline Functionality" />
</p>
