# Aqentra

Aqentra is a cross-platform campus peer-tutoring and academic Q&A application built with Flutter and Supabase. It brings coursework Q&A, peer tutor discovery, 1-on-1 tutoring session chat, and shared study materials into a single client.

## Overview

- **Q&A Feed**: Students can post subject-tagged coursework questions (with optional anonymity), attach context, upvote threads, and mark accepted answers.
- **Tutor Directory & Booking**: Browse peer tutors by subject, review verified credentials, and request 1-on-1 tutoring sessions.
- **Session Chat**: Dedicated messaging per tutoring session, including formatted code snippets and real-time updates.
- **Study Materials**: Shared repository for lecture notes, slides, and study guides.
- **Verification & Moderation**: Peer tutor application workflow (`verify_tutor`) and a moderator/admin dashboard for reviewing applications and content reports.
- **Engagement & Navigation**: Light/dark theme support, spotlight search (`Ctrl+K`), activity notifications, and daily study streak tracking.

## Architecture

- **Client**: Flutter (Dart `^3.13.5`) structured by feature under `lib/features/`, with shared theme tokens, widgets, and typed repositories in `lib/core/`.
- **State Management**: Centralized `AppState` (`InheritedNotifier`) coordinating auth, feed, tutoring sessions, chat, materials, and theme state.
- **Backend**: Supabase (Authentication and PostgreSQL with Row Level Security policies defined in `supabase/schema.sql`).
- **Offline / Demo Mode**: If `SUPABASE_URL` and `SUPABASE_ANON_KEY` are not supplied at build/run time, `AppState` automatically initializes with local seed data so the UI can be explored without a live backend.

## Getting Started

### Prerequisites

- Flutter SDK
- Dart SDK (`^3.13.5`)
- A Supabase project (only required for live backend mode)

### 1. Install Dependencies

```bash
flutter pub get
```

### 2. Run Locally (Seed Data Mode)

To launch the app immediately without configuring Supabase:

```bash
flutter run -d chrome
```

### 3. Run with Live Supabase

1. In your Supabase SQL Editor, run `supabase/schema.sql` to create tables, triggers, and RLS policies. Optionally run `supabase/seed.sql` for sample records (`supabase/reset.sql` resets the schema).
2. Pass your project credentials via `--dart-define` (see `.env.example`):

```bash
flutter run -d chrome \
  --dart-define=SUPABASE_URL=https://your-project-id.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=your-anon-key
```

## Project Structure

```text
lib/
├── core/
│   ├── config/         # Environment & Supabase configuration
│   ├── constants/      # Subject lists and app constants
│   ├── repositories/   # Data access layer for Supabase tables
│   ├── services/       # Supabase client initialization
│   ├── theme/          # Light and dark themes, color & typography tokens
│   └── widgets/        # Reusable UI components, modals, and spotlight search
├── features/           # Feature screens (auth, feed, questions, tutoring, chat, materials, profile, admin)
├── models/             # Strongly-typed data models
└── state/              # AppState and local seed data
supabase/
├── schema.sql          # PostgreSQL schema, triggers, and RLS policies
├── seed.sql            # Sample data
└── reset.sql           # Schema reset script
test/                   # Unit, state, and widget tests
```

## Testing & Static Analysis

Run the test suite and static analyzer before committing changes:

```bash
flutter test
flutter analyze
```
