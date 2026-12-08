# Aqentra — Master Engineering & Development Roadmap

> **Platform:** Aqentra — Vibrant Campus Social & Academic Peer Tutoring  
> **Aesthetic:** Vibrant Campus Social (Discord · Duolingo · BeReal design language)  
> **Stack:** Flutter 3.47+ · Dart 3.13+ · Supabase (PostgreSQL, GoTrue Auth, Realtime, Storage) · Native `InheritedNotifier<AppState>`  
> **Status:** Phase 1, Phase 1.5, and Phase 2 Complete · **101/101 Tests Passing** · Live Build Running on Web

---

## 📊 Overall Progress Dashboard

| Phase | Milestone | Scope | Status |
|:---|:---|:---|:---:|
| **Phase 1** | **Core Client Modules (0–20)** | Complete 21-screen UI foundation, routing, models, local state | ✅ **100% Complete** |
| **Phase 1.5** | **Vibrant Campus UI Enhancements** | Obsidian Dark Mode, XP Confetti Bursts, Spotlight Search, Hover Physics | ✅ **100% Complete** |
| **Phase 2** | **Supabase Database & Backend Architecture** | PostgreSQL schema, triggers, RLS, repositories, seed auth users, wipe script | ✅ **100% Complete** |
| **Phase 3** | **Live Realtime Chat & WebSockets** | Realtime message subscriptions, live presence 🟢, typing indicators, live badge | ✅ **100% Complete** |
| **Phase 4** | **Cloud Storage & File Attachments** | Supabase Storage buckets (`materials`, `attachments`), PDF upload, file picker | ⏳ **Next Up** |
| **Phase 5** | **Mobile App & Haptic Feedback** | Android/iOS build targets, device haptics on XP bursts, app icons, splash | 📋 Planned |
| **Phase 6** | **Push Notifications & Retention** | Daily streak retention reminders (`🔥`), answer alerts, session notifications | 📋 Planned |

---

## 🎨 Design System Tokens

| Token | Hex / Value | Semantic Usage |
|:---|:---|:---|
| `blurple` | `#5865F2` | Primary brand, main CTAs, active tab accents |
| `blurpleBevel` | `#4752C4` | Physical 3D bottom bevel on primary buttons |
| `emerald` | `#10B981` | Success states, verified tutor badges, online presence |
| `coral` | `#FF4757` | Alerts, streak flames, errors, danger actions |
| `amber` | `#FFB800` | XP coins, achievement badges, rating stars |
| `obsidian` | `#0F172A` | Day mode primary text & Dark Mode canvas background |
| `darkCardBg` | `#1E293B` | Obsidian Dark mode elevated card surfaces |
| `darkBorder` | `#334155` | Obsidian Dark mode subtle card borders |
| `canvas` | `#F8FAFC` | Light mode background surface |
| `cardBg` | `#FFFFFF` | Light mode card surface |
| `borderRadius`| `16px` | Standard border radius across cards and dialogs |

---

## Detailed Phase Breakdown

### Phase 1: Core Client Architecture & 21 Screen Modules ✅ (Completed)
- [x] **Module 0: Foundation Layer** — `AppColors`, `AppTypography`, `AqentraButton` (tactile 3D bevel), `AqentraAvatar`, `SubjectPill`.
- [x] **Module 1: Splash & Auth Gate** — Brand bootloader with automatic session evaluation (`/`).
- [x] **Module 2: Onboarding** — 3-step value carousel with skip and start actions (`/onboarding`).
- [x] **Module 3: Login** — Email/password authentication, validation, password visibility toggle (`/login`).
- [x] **Module 4: Register** — Full sign-up flow with dynamic 3-tier password strength bar (`/register`).
- [x] **Module 5: Email Confirm** — Verification screen with 60s resend timer (`/confirm-email`).
- [x] **Module 6: Academic Setup** — 3-step profile wizard for academic level, subjects, and avatar (`/setup`).
- [x] **Module 7: Community Feed** — Subject filter chips, pull-to-refresh, floating action button (`/feed`).
- [x] **Module 8: Ask Question** — Question composer, character counters, image attachments, anonymous toggle (`/ask`).
- [x] **Module 9: Question Detail** — Full thread, best answer badges, answer composer with min-char validation (`/question/:id`).
- [x] **Module 10: My Questions** — Filter tabs (All, Open, Answered) with empty-state CTAs (`/my-questions`).
- [x] **Module 11: Tutoring Directory** — Verified tutor cards, ratings, subject filtering (`/tutoring`).
- [x] **Module 12: Public Profile** — Tutor stats, subject tags, student request CTA (`/profile/:id`).
- [x] **Module 13: Request Tutoring Sheet** — Bottom sheet modal with subject selection, date picker, booking (`RequestTutoringSheet`).
- [x] **Module 14: Tutoring Chat** — 1-on-1 messaging bubbles, code snippets, Courier font code block (`/chat/:id`).
- [x] **Module 15: Study Materials** — Notes, PDFs, slides directory with download counters (`/materials`).
- [x] **Module 16: Notifications** — Campus activity feed, unread dot indicators, mark-all-read (`/notifications`).
- [x] **Module 17: Own Profile** — User bio, statistics, study streak, level progress (`/me`).
- [x] **Module 18: Edit Profile** — Profile editor with pre-filled state management (`/me/edit`).
- [x] **Module 19: Verify Tutor** — Application form, transcript upload simulation (`/verify-tutor`).
- [x] **Module 20: Admin Panel** — Application review, report moderation, dismiss actions (`/admin`).

---

### Phase 1.5: Vibrant Campus UI & UX Enhancements ✅ (Completed)
- [x] **Option B Campus Bottom Navigation**:
  - 5-slot layout: `[Feed]` `[Tutors]` `[ + Ask ]` `[Materials]` `[Chats]`.
  - Elevated center tactile `+ Ask` 3D button with Duolingo-style bevel (`#4752C4`) and press translation physics.
  - Preserved `Materials` tab for peer academic notes, slides, and cheat sheets.
  - Integrated `Chats` tab with reactive unread message badges (`#FF4757`).
- [x] **Messages Inbox Screen (`/messages` & `/chats`)**:
  - Centralized conversation directory (`lib/features/chat/messages_inbox_screen.dart`).
  - Search field by peer name, subject, or message content.
  - Filter tabs: `All`, `Active`, `Completed`.
  - Real-time last message preview (text and syntax-highlighted code snippets), relative timestamps (`12m ago`), verified tutor badges, and online emerald indicators (`#10B981`).
  - 1-tap navigation to 1-on-1 tutoring chat (`/chat/:sessionId`).
- [x] **Top Header Quick Access Integration**:
  - Tapping user avatar navigates directly to Profile (`/me`).
  - Tapping notification bell with unread badge navigates directly to Notifications (`/notifications`).
- [x] **Obsidian Dark Campus Mode**:
  - Full dark theme (`darkCanvas: #0F172A`, `darkCardBg: #1E293B`, `darkBorder: #334155`).
  - Interactive top bar toggle icon button with animated moon/sun icons.
  - Dark mode state persisted in `AppState` and reactive across all navigation tabs.
- [x] **Duolingo-Style XP Celebration Overlay**:
  - Floating `⭐ +XP` celebration toast with 35 custom canvas confetti particles.
  - Wired to Question Asking (+15 XP), Answering (+25 XP), Best Answer Accepted (+50 XP), and Notes Upload (+25 XP).
- [x] **Interactive Streak Flame Pill**:
  - Top bar flame pill (`🔥 5`) with tap-triggered floating habit tooltip explaining daily streak preservation.
- [x] **Multi-Token Code Syntax Highlighting**:
  - Terminal-style code container (`#0D1117`) in tutoring chat with tokenized keywords, types, strings, numbers, and comments.
- [x] **3D Tactile Card Hover Physics**:
  - Smooth `-2.5px` upward translation curve with dynamic shadow elevation boost on hover (`HoverCard`).
- [x] **Spotlight Campus Discovery Modal (`Ctrl + K`)**:
  - Universal instant search modal supporting keyboard arrows (`↑/↓`), Enter (`↵`), and Escape (`Esc`).
  - Live query filtering across questions, verified tutors, study notes, and campus actions.

---

### Phase 2: Supabase Database & Backend Architecture ✅ (Completed)
- [x] **PostgreSQL Schema (`supabase/schema.sql`)**:
  - 11 relational tables: `profiles`, `questions`, `answers`, `question_likes`, `answer_likes`, `tutoring_sessions`, `chat_messages`, `study_resources`, `notifications`, `tutor_applications`, `reports`.
  - Database trigger `on_auth_user_created` for auto-generating profiles from Supabase Auth sign-ups.
  - Database trigger `maintain_question_answer_count` for real-time answer count updates.
  - Stored procedures: `award_xp`, `toggle_question_like`, `toggle_answer_like`.
  - Idempotent Row Level Security (RLS) policies with `DROP POLICY IF EXISTS`.
  - Supabase Realtime publication configuration.
- [x] **Seed Auth & Test Accounts (`supabase/seed.sql`)**:
  - Real accounts in `auth.users` and `auth.identities` with bcrypt encrypted passwords (`CampusPass123!`).
  - Populated profiles for Alex Rivera, Sarah Chen, Marcus Brody, Maya Patel, and Liam Davies.
- [x] **Idempotent Reset Script (`supabase/reset.sql`)**:
  - Dynamic PL/pgSQL wipe script that drops all public tables, functions, and test auth users cleanly.
- [x] **Typed Flutter Repositories (`lib/core/repositories/`)**:
  - `AuthRepository`: `signUp`, `signIn`, `signOut`, `fetchProfile`, `updateProfile`.
  - `QuestionRepository`: `fetchQuestions`, `createQuestion`, `fetchAnswers`, `postAnswer`, `toggleQuestionLike`.
  - `TutoringRepository`: `fetchTutors`, `requestSession`, `fetchUserSessions`, `fetchChatMessages`, `sendMessage`.
  - `ResourceRepository`: `fetchResources`, `uploadResource`, `incrementDownloadCount`.
  - `NotificationRepository`: `fetchNotifications`, `markAsRead`, `markAllAsRead`.
- [x] **AppState Cloud Sync & Offline Hybrid**:
  - Optimistic UI updates paired with background Supabase syncing.
  - Graceful fallback to `SeedData` when offline or in test environments.
  - Full test suite passing: **101 / 101 tests green**.

---

### Phase 3: Live Realtime Chat & WebSockets ✅ (Completed)
- [x] **Supabase Realtime Channel Subscriptions**:
  - Subscribe to `public.chat_messages` on `session_id` using `supabase.channel('chat:$sessionId')`.
  - Instant live message rendering without page reload or polling.
- [x] **Realtime Typing Indicator**:
  - Broadcast peer typing state via Supabase Presence / Broadcast channel (`channel.onBroadcast('typing')`).
  - Animated typing bubble with peer name and subtle loader in `TutoringChatScreen`.
- [x] **Live Online Presence Dots**:
  - Broadcast and track student and tutor presence in 1-on-1 chat (`🟢 Online` / `⚪ Offline`).
  - Reactive presence badge in AppBar.
- [x] **Live Notification Badges**:
  - Realtime subscription on `public.notifications` for `recipient_id`.
  - Auto-increments notification list in `AppState`.
- [x] **Phase 3 Test Suite**:
  - `test/phase_3_realtime_chat_test.dart` verifying typing indicators, online presence, deduplication, and live incoming messages.

---

### Phase 4: Supabase Cloud Storage & Attachments 📋 (Planned)
- [ ] **Storage Buckets Setup**:
  - Create `study-materials` bucket for PDFs, slides, and lecture notes.
  - Create `question-attachments` bucket for homework images and diagrams.
- [ ] **File Picker Integration**:
  - Integrate `file_picker` package for web and mobile file selection.
- [ ] **Upload Progress & Signed URLs**:
  - Display circular upload percentage indicator during file upload.
  - Generate secure public or signed CDN download URLs.

---

### Phase 5: Mobile App Packaging & Platform Haptics 📋 (Planned)
- [ ] **Native Mobile Haptic Feedback**:
  - Trigger `HapticFeedback.heavyImpact()` on Duolingo XP bursts and `HapticFeedback.lightImpact()` on tactile buttons.
- [ ] **Adaptive App Icons & Splash Screens**:
  - Generate high-res Android adaptive icons and iOS asset catalogs.
- [ ] **Platform Permissions**:
  - Camera and storage permissions configuration for photo uploads.

---

### Phase 6: Push Notifications & Campus Engagement 📋 (Planned)
- [ ] **Daily Study Streak Retention Notifications**:
  - Automated evening alert (`🔥 Don't break your 5-day streak!`).
- [ ] **Instant Answer & Session Push Alerts**:
  - Web and mobile push notifications when peers respond to questions.

---

## 🧪 Test Suite & Verification Matrix

- **Total Test Files:** 23
- **Total Tests Passing:** 104
- **Analyze Status:** 0 issues found (`flutter analyze`)
- **Web Build:** Production bundle compiled to `build\web`
- **Active Web Server:** Running live on `http://localhost:5050/#/feed`
