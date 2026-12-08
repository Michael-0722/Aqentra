# Aqentra — Vibrant Campus Social & Academic Peer Tutoring

[![Flutter](https://img.shields.io/badge/Flutter-3.47+-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.13+-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Supabase](https://img.shields.io/badge/Supabase-PostgreSQL%2015-3ECF8E?logo=supabase&logoColor=white)](https://supabase.com)
[![Tests](https://img.shields.io/badge/Tests-104%20Passing-brightgreen?logo=checkmarx&logoColor=white)](#tests)
[![Analysis](https://img.shields.io/badge/flutter%20analyze-0%20issues-success)](#quality)
[![License](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

> **Aqentra** bridges academic rigor with modern, tactile mobile design. Built natively in Flutter and backed by Supabase, Aqentra provides a unified campus workspace where university students ask coursework questions, book verified peer tutors, exchange lecture notes, and build daily study momentum through gamified learning streaks.

---

## 📸 Visual Architecture & Highlights

```
┌────────────────────────────────────────────────────────────────────────┐
│                        AQENTRA CAMPUS APP                               │
├────────────────────────────────────────────────────────────────────────┤
│  [Top Bar]  🔥 5 Streak  •  Ctrl+K Search  •  🌙 Dark  •  🔔 Alerts   │
├────────────────────────────────────────────────────────────────────────┤
│                                                                        │
│   📚 Campus Q&A Feed            🧑‍🏫 Tutor Directory & Booking          │
│   • Syntax-highlighted code     • Verified GPA/Subject Badges          │
│   • Anonymous question toggle   • Interactive Booking Sheet            │
│   • Step-by-step peer answers   • Rating and session history           │
│                                                                        │
│   💬 Focused Tutoring Chat      📁 Study Materials Repository          │
│   • Terminal monospace viewer   • Lecture notes, cheat sheets, slides  │
│   • Real-time presence (🟢)     • Download counters & file previews    │
│                                                                        │
│   ⭐ Campus Retention Engine                                           │
│   • Duolingo-style XP celebrations & custom particle confetti          │
│   • Daily study streak flame (🔥) with habit preservation tooltips     │
│                                                                        │
├────────────────────────────────────────────────────────────────────────┤
│  [Bottom Bar]  [Feed]   [Tutors]   [ + Ask ]   [Materials]   [Chats]   │
│                                      └─ 3D Bevel Tactile Button        │
└────────────────────────────────────────────────────────────────────────┘
```

---

## 🎨 Design System Tokens

Aqentra utilizes a vibrant, high-contrast palette combining Duolingo-inspired physical tactile depth with Discord's clean social communication layout:

| Token | Hex | Role |
|:---|:---:|:---|
| **Blurple** | `#5865F2` | Primary brand accent, primary buttons, active navigation state |
| **Blurple Bevel** | `#4752C4` | Physical 4px 3D drop depth on tactile buttons |
| **Emerald** | `#10B981` | Verified tutor badges, success states, live presence dots (`🟢`) |
| **Coral** | `#FF4757` | Daily streak flames (`🔥`), urgent alerts, error badges |
| **Amber** | `#FFB800` | XP coins (`⭐`), achievement badges, star ratings |
| **Obsidian** | `#0F172A` | Obsidian Dark mode canvas background, crisp light text |
| **Dark Card** | `#1E293B` | Elevated card surfaces in Dark Mode |
| **Dark Border** | `#334155` | Sleek structural outlines in Dark Mode |
| **Canvas** | `#F8FAFC` | Daylight mode soft background surface |
| **White** | `#FFFFFF` | Clean daylight card and bottom sheet surfaces |

---

## 🗺️ Application Screen & Navigation Map

```mermaid
flowchart TD
    Splash["/ (Splash & Session Gate)"] -->|Unauthenticated| Onboarding["/onboarding"]
    Splash -->|Authenticated| Feed["/feed (Campus Q&A Feed)"]
    
    Onboarding --> Login["/login"]
    Onboarding --> Register["/register"]
    Register --> EmailConfirm["/confirm-email"]
    EmailConfirm --> Setup["/setup (Academic Setup)"]
    Login --> Feed
    Setup --> Feed

    subgraph CampusHub["Main Campus Hub (5-Slot Persistent Navigation)"]
        Feed
        Tutors["/tutoring (Tutor Directory)"]
        Ask["/ask (+ Ask Question)"]
        Materials["/materials (Study Notes)"]
        Chats["/messages & /chats (Inbox)"]
    end

    Feed --> QuestionDetail["/question/:id"]
    Tutors --> TutorProfile["/profile/:id"]
    TutorProfile --> RequestSheet["Request Tutoring Modal"]
    RequestSheet --> ChatScreen["/chat/:sessionId"]
    Chats --> ChatScreen

    subgraph TopBarNav["Top Bar Quick Navigation"]
        Profile["/me (Own Profile)"]
        Notifications["/notifications"]
        Spotlight["Spotlight Search (Ctrl + K)"]
    end

    CampusHub -.-> Profile
    CampusHub -.-> Notifications
    CampusHub -.-> Spotlight

    Profile --> EditProfile["/me/edit"]
    Profile --> VerifyTutor["/verify-tutor"]
    Profile --> Admin["/admin (Moderator Guard)"]
```

---

## 🗄️ Database Architecture (Supabase / PostgreSQL)

The platform is backed by 11 relational tables with strict Row Level Security (RLS) policies and automated triggers:

```mermaid
erDiagram
    PROFILES ||--o{ QUESTIONS : "authors"
    PROFILES ||--o{ ANSWERS : "writes"
    PROFILES ||--o{ TUTORING_SESSIONS : "participates"
    PROFILES ||--o{ STUDY_RESOURCES : "uploads"
    PROFILES ||--o{ NOTIFICATIONS : "receives"
    PROFILES ||--o{ TUTOR_APPLICATIONS : "submits"
    QUESTIONS ||--o{ ANSWERS : "contains"
    TUTORING_SESSIONS ||--o{ CHAT_MESSAGES : "contains"
```

1. **`profiles`** — Extended user profile linked to `auth.users(id)` (XP, streaks, verified tutor status).
2. **`questions`** — Coursework inquiries with subject, title, body, and image attachments.
3. **`answers`** — Peer and tutor responses with accepted best answer flags.
4. **`question_likes` & `answer_likes`** — Upvote tracking with anti-duplication constraints.
5. **`tutoring_sessions`** — 1-on-1 tutoring appointments with date, status, and subjects.
6. **`chat_messages`** — Monospace syntax-highlighted messages within a tutoring session.
7. **`study_resources`** — Curated lecture slides, cheat sheets, and PDF study guides.
8. **`notifications`** — Real-time alerts for answer posts, booking requests, and streak warnings.
9. **`tutor_applications`** — Peer verification requests with GPA and transcript reviews.
10. **`reports`** — Moderation flags for inappropriate questions or comments.

---

## 📂 Project Directory Structure

```
aqentra/
├── lib/
│   ├── main.dart                          # App entry point & global route definitions
│   ├── core/
│   │   ├── config/                        # Supabase credentials & environment configs
│   │   ├── constants/                     # Academic subjects & system constants
│   │   ├── repositories/                  # Typed data access layer (Auth, Questions, Tutoring, etc.)
│   │   ├── services/                      # Supabase client singleton & initialization
│   │   ├── theme/                         # AppColors, AppTypography, AppTheme (Light & Dark)
│   │   └── widgets/                       # Tactile 3D buttons, avatars, pills, hover cards, modals
│   ├── features/
│   │   ├── admin/                         # Campus moderation dashboard
│   │   ├── auth/                          # Login, Register, Email confirmation
│   │   ├── chat/                          # Messages inbox, 1-on-1 tutoring chat, code blocks
│   │   ├── feed/                          # Campus feed & question cards
│   │   ├── materials/                     # Study resources directory & cards
│   │   ├── notifications/                 # Activity feed & unread badges
│   │   ├── onboarding/                    # 3-step value carousel
│   │   ├── profile/                       # Own profile, Public tutor profile, Edit profile
│   │   ├── questions/                     # Ask question composer, Question detail, My questions
│   │   ├── setup/                         # 3-step academic level & subject wizard
│   │   ├── splash/                        # Session verification & brand bootloader
│   │   ├── tutor_verification/            # Tutor application & credential upload
│   │   └── tutoring/                      # Tutor directory, booking bottom sheet, tutor cards
│   ├── models/                            # Strongly-typed Dart data models
│   └── state/                             # AppState (InheritedNotifier) & offline seed data
├── supabase/
│   ├── schema.sql                         # PostgreSQL schema, RLS policies, triggers & procedures
│   ├── seed.sql                           # Seed test accounts & student data
│   └── reset.sql                          # Safe database wipe & reset script
└── test/                                  # 23 test suites covering models, state, widgets & flows
```

---

## 🚀 Getting Started

### 1. Prerequisites
- **Flutter SDK:** `^3.47.0`
- **Dart SDK:** `^3.13.0`
- **Supabase CLI** (optional for local database execution)

### 2. Setup Environment
Copy the example environment configuration:
```bash
cp .env.example .env
```
Fill in your Supabase project credentials in `.env` (or configure via `lib/core/config/supabase_config.dart`):
```env
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_ANON_KEY=your-anon-key
```

### 3. Install Dependencies
```bash
flutter pub get
```

### 4. Run the App
```bash
# Launch on Chrome (Web)
flutter run -d chrome

# Launch on Android or iOS
flutter run
```

---

## 🧪 Testing & Verification

Aqentra maintains an exhaustive test suite verifying model deserialization, state reactivity, UI widgets, and user flows:

```bash
# Run all tests
flutter test

# Run static code analysis
flutter analyze
```

- **Total Test Files:** 23
- **Total Tests Passing:** 104
- **Analyze Issues:** 0

---

## 📄 Academic Milestone Reference
- **Chapter 1 Specification:** [CHAPTER_1.md](CHAPTER_1.md)
- **Word Document:** [Milestone_1_Chapter_1_Aqentra.docx](Milestone_1_Chapter_1_Aqentra.docx)
- **PDF Document:** [Milestone_1_Chapter_1_Aqentra.pdf](Milestone_1_Chapter_1_Aqentra.pdf)
