# Chapter 1: Conceptualizing the Mobile Application

## I. Introduction
Aqentra is a proposed mobile-first academic peer tutoring and campus social workspace where university students can ask coursework questions, book verified peer tutors, and exchange curated study materials. Students describe their academic questions, attach code snippets or diagrams, and select whether to post openly or anonymously. Peer tutors showcase their subject proficiencies, verified academic credentials, and availability schedules, offering structured one-on-one sessions. Students browse an academic feed organized by discipline, find relevant coursework discussions, and connect directly with tutors who have mastered specific courses.

Continuing this project is worthwhile because finding dependable academic assistance during late-night study sessions or before major examinations remains a persistent student struggle. Traditional university office hours are limited, professors cannot respond instantaneously to hundreds of student emails, and commercial tutoring services are expensive and detached from local campus syllabi. Aqentra brings academic inquiry, verified peer mentorship, notes distribution, and daily study motivation together into a single cohesive platform. A unified account allows a student to both seek help as a learner and offer tutoring in subjects where they excel. The project also provides concrete, well-defined features to engineer and test in Flutter, including multi-subject filtering, real-time messaging with syntax-highlighted code blocks, escrow-backed session booking, and gamified study streak mechanics.

Aqentra could earn revenue through a modest platform service fee (e.g., 10% to 15%) applied to paid one-on-one peer tutoring sessions, alongside optional cosmetic enhancements in the campus shop such as custom student badges or profile themes. Basic student registration, coursework Q&A, peer answer submissions, study materials browsing, and open resource downloads remain completely free. This proposed business model ensures platform self-sustainability to fund backend database infrastructure, cloud storage for PDF notes, and ongoing development while keeping foundational academic help freely accessible to the student community.

---

## II. Purpose and Value Proposition
University students often waste valuable study time navigating fragmented communication channels, including scattered group chats, unorganized cloud folders, and cluttered learning management systems. Course notes and formula sheets get lost in casual chat banter, and asking questions in large lecture halls often triggers intimidation and impostor syndrome. Concurrently, high-achieving students willing to tutor lack a formal, campus-verified platform to display their credentials, schedule appointments, and receive safe compensation.

Aqentra consolidates academic Q&A, verified peer tutoring, notes distribution, and focused messaging into one accessible mobile environment. Coursework inquiries are categorized by academic subjects with dynamic filter chips, peer tutors display verifiable credentials and student ratings, and a secure escrow wallet protects session payments until tutoring is delivered.

The value of the application stems from uniting academic collaboration with positive habit-forming reinforcement. Students build continuous study routines through daily streak flames (`🔥`) and reputation XP points (`⭐`), receive timely homework explanations without fear of judgment, and transition seamlessly between learning and tutoring without managing multiple accounts.

---

## III. Target Audience
- **Undergraduate and Graduate Students:** Learners across STEM, Humanities, Business, and Health Sciences who need prompt homework clarification, peer study partners, and verified exam study materials.
- **Peer Tutors and Teaching Assistants:** High-performing upperclassmen who want to monetize their subject mastery, build verifiable academic tutoring credentials, and share lecture summaries with their peers.
- **Campus Study Groups and Student Organizations:** Departmental student organizations and academic societies requiring a centralized, distraction-free repository for lecture notes, problem sets, and review guides.
- **Platform Administrators and Academic Moderators:** University moderators tasked with reviewing tutor credential applications (transcripts and GPA verification), managing community content reports, and supervising platform settings.

Students select their academic level and initial subjects during registration and can seamlessly apply for verified tutor status from their profile. Platform administrators have separately assigned credentials and protected dashboard tools to oversee users and content.

---

## IV. Core Functionalities

### 1. Community Academic Q&A Feed and Subject Discovery
Students post coursework questions with formatted text, optional code snippets, and homework images, with an option to toggle anonymous asking. Questions are tagged with academic disciplines (such as Computer Science, Mathematics, Physics, and Engineering) and academic levels. The campus feed enables filtering by subject pills and sorting by recent or trending activity. Original question authors can mark an accepted response as the "Best Answer," which awards celebratory XP to both participants and visually marks the thread as resolved.

A Form with TextFormField inputs collects question details, while horizontal ChoiceChip widgets make subject selection intuitive. ListView.builder and Card widgets present the feed in a responsive mobile layout.

### 2. Verified Peer Tutoring Directory, Escrow Booking, and 1-on-1 Chat
Students browse verified peer tutors displaying emerald verification badges (`#10B981`), star ratings, subject specialties, hourly rates, and availability windows. Students initiate a booking via an interactive bottom modal sheet, selecting the subject, date, time slot, and duration. The system places the required fee into a protected escrow hold. The tutor reviews the request and accepts or declines it. Once accepted, a dedicated one-on-one tutoring chat unlocks with monospace code formatting and real-time presence indicators (`🟢 Online`). Upon completion, the student confirms the session, the escrow is released to the tutor (minus the platform fee), and the student leaves a 5-star rating.

ListTile and ModalBottomSheet organize directory cards and booking sheets, TextFormField captures booking notes, and clearly labeled action buttons support session lifecycle state changes. Monospace terminal code containers preserve code indentation during academic chats.

### 3. Curated Study Materials Repository and Campus Gamification
Students upload and download peer-reviewed study notes, lecture slides, and formula cheat sheets, with real-time download counters and file format indicators. To foster consistent study habits, Aqentra integrates a retention engine: daily study streak flames (`🔥`) track continuous active days, and positive actions (asking questions, answering, uploading notes) trigger an animated overlay featuring 35 custom canvas confetti particles and XP level progression.

Card and ListView widgets present study resources, CustomPainter renders celebratory confetti, and LinearProgressIndicator displays XP milestones.

---

## V. Technical Feasibility & Flutter Elements
The proposed technical setup connects Flutter, native state management, and Supabase backend services with their purpose in the app and the main technical considerations that must be handled.

| Technical Area | Flutter Elements and Tools | Use and Technical Considerations |
| :--- | :--- | :--- |
| **Interface and Navigation** | Flutter, Dart, Form, TextFormField, Card, ListView, ModalBottomSheet, Hero | Build reusable mobile screens, forms, question cards, and modal sheets. Validate inputs and keep layouts responsive across diverse phone screen sizes. |
| **Profiles, Roles, and App State** | ChoiceChip, SegmentedButton, InheritedNotifier, ChangeNotifier, AppState | Maintain profile details, active academic disciplines, and wallet balances. Update UI reactively without third-party state libraries while separating administrative privileges. |
| **Account Access and Security** | Supabase Auth (GoTrue), PostgreSQL Row Level Security (RLS) | Provide institutional email registration, manage secure session tokens, and enforce data isolation policies at the database layer. |
| **Shared Data and Real-Time Chat** | Supabase Realtime (WebSockets), StreamBuilder, Badge, Custom Monospace Container | Store profiles, questions, answers, and study notes. Stream real-time chat messages, online presence indicators, and unread notification counts. |
| **Subject Discovery and Feed Filtering** | Dart list filtering, ChoiceChip, SearchDelegate, Spotlight Search Modal | Filter questions and tutors by academic discipline. Maintain fast client-side query performance and smooth scrolling. |
| **Escrow Booking and Session Lifecycle** | PostgreSQL Transactions, BottomSheet, Escrow Wallet Logic | Lock student booking funds in escrow upon request. Atomically release funds to tutor or issue refunds upon cancellation to avoid double-spend or state race conditions. |
| **Study Materials and Gamification Engine** | Supabase Storage, CustomPainter, AnimationController, AnimatedBuilder | Upload and download PDF/image study guides. Render 60 FPS 35-particle confetti celebrations and streak flame animations without frame drops. |

---
---

# CHAPTER 2

## VI. Wireframes
The screens in Aqentra follow the academic workflows students and tutors carry out daily: asking homework questions, booking a verified tutor, chatting in focused study rooms, downloading notes, and tracking learning progress. A student maintains one account and can access both learning and tutoring tools seamlessly. The descriptions below explain each functional group of screens.

### Account, Onboarding, and Academic Setup Screens
Users begin through an onboarding carousel highlighting the core features of the platform. They can sign in or register with their campus email, guided by a dynamic three-tier password strength indicator. After confirming their email, an academic setup wizard guides them to configure their grade level, major subjects, and avatar. From the profile screen, users can edit information, view their wallet balance, or sign out.  
`[Insert screenshots: Onboarding Carousel, Sign In, Register with Password Strength Bar, Email Confirmation, and Academic Setup Wizard.]`

### Campus Hub and Community Feed Screens
The community feed displays coursework inquiries with subject filter chips, search options, and pull-to-refresh. Students can open a question composer with an anonymous asking toggle, review detailed question threads with accepted best answers, or manage their own submitted questions.  
`[Insert screenshots: Community Q&A Feed, Ask Question Composer, Question Detail with Best Answer Badge, and My Questions Tab.]`

### Peer Tutoring and Booking Screens
Students browse certified peer tutors filtered by discipline, inspecting verified emerald badges, ratings, hourly rates, and specialties. Tapping a tutor opens their public profile, from which the student can open a request bottom sheet to choose an available date, time, and session duration.  
`[Insert screenshots: Tutoring Directory, Public Tutor Profile, and Request Tutoring Bottom Sheet.]`

### Academic Chat and Study Materials Screens
The messages inbox organizes ongoing conversations with online status dots and last-message previews. Opening a chat reveals a focused one-on-one study room featuring monospace syntax-highlighted code blocks for technical discussions. The materials screen displays peer-curated lecture slides and formula cheat sheets with download counters.  
`[Insert screenshots: Messages Inbox, Tutoring 1-on-1 Chat with Monospace Code Block, and Study Materials Repository.]`

### Gamification, Profile, and Management Screens
The profile screen presents student statistics, daily study streak flames, and XP progression. Users can open the campus shop to redeem XP for avatar items or top up their tutoring wallet. Tutors can submit transcript verification requests, and administrators can access a protected panel to review verification applications and moderate reported content.  
`[Insert screenshots: Own Profile with Streak Flames, Campus Shop & Top-Up Modal, Verify Tutor Application, and Admin Moderation Dashboard.]`

---

## VII. Task Analysis
The primary tutoring workflow starts when a student identifies a coursework need and concludes when the tutor delivers the session, the escrow payment is released, and feedback is recorded. The steps below detail how both participants take part:

1. **Sign in and open the campus hub:** The student logs into Aqentra and lands on the community hub, where they can browse questions or switch to the tutor directory.
2. **Discover a verified peer tutor:** The student filters tutors by subject (e.g., Data Structures) and selects a tutor with verified credentials and strong peer ratings.
3. **Configure and submit a session booking:** The student opens the booking sheet, selects an available time slot and duration, and reviews the hourly rate. Submitting places the required funds into an escrow hold, marking the session status as `Pending`.
4. **Tutor reviews the booking:** The tutor receives an in-app notification, inspects the requested topic and time slot, and accepts or declines the session.
5. **Session confirmed and chat unlocked:** Acceptance updates the session to `Accepted`, and a dedicated one-on-one academic chat room is established.
6. **Conduct the academic session:** Both users collaborate in the chat room, exchanging messages, explanations, and formatted code snippets with real-time presence indicators.
7. **Complete session and release escrow:** Once the tutoring session concludes, the student or tutor marks the session as `Completed`. The system automatically deducts the platform service fee (15%), transfers the remaining escrow balance to the tutor's wallet, and increments the tutor's completed session count.
8. **Submit peer review and earn XP:** The student rates the session from 1 to 5 stars with written feedback. Both student and tutor receive XP points, triggering an animated confetti celebration and updating their daily study streaks.

If a tutor declines a request or the student cancels before acceptance, the escrow funds are immediately refunded to the student's wallet balance. A tutor cannot accept overlapping sessions for the same time slot, keeping booking commitments accurate.

---

## VIII. Use Case
The application serves three primary actors: Students (Learners), Verified Peer Tutors, and Platform Administrators/Moderators. A single user can act as both a student and a peer tutor.

### Actor Summary
| Actor | Main Activities |
| :--- | :--- |
| **Student (Learner)** | Maintain profile and subjects, post questions (openly or anonymously), answer peer questions, browse tutors, book sessions with escrow, download study materials, and rate completed sessions. |
| **Peer Tutor** | Maintain tutor profile and availability, submit verification credentials, review and accept booking requests, conduct one-on-one chat tutoring, and receive wallet payouts. |
| **Platform Administrator** | Review and approve tutor credential applications, investigate content and user reports, adjust platform commission fees, and moderate public posts. |

### Use Case Specifications
| ID | Use Case | Actor | Main Flow |
| :--- | :--- | :--- | :--- |
| **UC-01** | Register and Complete Academic Setup | Student | Enter institutional email and password, verify email via token, select academic level and subjects, and initialize profile. |
| **UC-02** | Post Coursework Question | Student | Enter question title, body, subject, and optional attachments; optionally toggle anonymous asking; publish to campus feed. |
| **UC-03** | Answer Question and Mark Best Answer | Student | Post a step-by-step response to an inquiry. Original author selects "Mark as Best Answer," awarding XP to both users. |
| **UC-04** | Filter Feed and Search Content | Student | Select subject chips or use Spotlight Search (`Ctrl+K`) to filter open questions, tutors, and study guides. |
| **UC-05** | Book a Peer Tutoring Session | Student | Select a tutor, pick date and time slot, lock required funds in escrow, and submit booking request. |
| **UC-06** | Accept or Decline Booking | Peer Tutor | Open booking alert, review proposed topic and schedule, and either accept (unlocking chat) or decline (refunding student). |
| **UC-07** | Conduct Tutoring Chat | Student & Peer Tutor | Exchange messages and syntax-highlighted code blocks in a dedicated session chat with online presence dots. |
| **UC-08** | Complete Session and Release Escrow | Student & Peer Tutor | Conclude tutoring; student confirms completion. Platform deducts service fee, credits tutor balance, and prompts review. |
| **UC-09** | Upload and Download Study Materials | Student & Peer Tutor | Upload PDF/slide summaries categorized by subject; browse and download guides with real-time download counters. |
| **UC-10** | Verify Tutor and Moderate Content | Administrator | Inspect submitted transcripts and GPA proofs to approve tutor status; review flagged reports and moderate content. |

A student must have an active authenticated session and sufficient wallet balance before booking a paid tutoring session. If the balance is insufficient, the application prompts a wallet top-up modal. All escrow transactions are processed atomically: once a session is accepted, neither party can alter the rate. If an administrator revokes a tutor's verification, active sessions remain protected until concluded or refunded.

---

## IX. Conceptual Framework
The conceptual framework illustrates how data enters Aqentra, how the Flutter frontend and Supabase backend process it, and what outcomes and visual feedback users receive in return.

| Input | Process | Output |
| :--- | :--- | :--- |
| **Account credentials and academic setup** | Validate institutional domain, generate auth token, and initialize user profile record. | Authenticated student profile with customized subject feed and starting wallet balance. |
| **Coursework question details and anonymous toggle** | Sanitize text, attach subject tag, parse code snippets, and insert into `questions` table. | Published campus inquiry on the feed, hiding author profile if marked anonymous. |
| **Peer answer submission** | Validate minimum length, notify question author, and link answer to parent question. | Published answer thread and in-app notification sent to the author. |
| **Author selects Best Answer** | Trigger `award_xp` routine (+50 XP), update answer record flag, and mark question solved. | Confetti celebration overlay, updated user XP, and "Best Answer" badge displayed. |
| **Booking schedule, duration, and session fee** | Verify tutor availability window, deduct student wallet balance, and record escrow transaction. | A `Pending` session record, locked escrow hold, and booking alert sent to the tutor. |
| **Tutor decision (Accept or Decline)** | Atomically update session status; if declined, release escrow refund; if accepted, provision chat channel. | In-app notification to student and unlocked one-on-one tutoring chat room. |
| **Session completion confirmation** | Deduct 15% platform fee, credit net earnings to tutor's wallet, and increment completed sessions count. | Updated wallet balances, prompt for 5-star review, and tutor reputation update. |
| **Study notes file and subject tags** | Upload document to storage bucket, record metadata, and link to subject directory. | Available study guide with instant download counter tracking. |
| **Tutor transcript and GPA application** | Store credentials in `tutor_applications`, notify admin, and hold pending review flag. | Application listed on admin dashboard with verification action buttons. |

The database maintains relational consistency through foreign keys and cascade rules across profiles, questions, tutoring sessions, and wallet transactions. Supabase Row Level Security (RLS) ensures students access only their private chat rooms and transactions, while platform triggers automatically maintain answer counts and rating averages.

---

## X. Gantt Chart
The project development spans eight weeks, organized across structured planning, design, backend implementation, client feature development, quality assurance, and capstone finalization phases.

| ID | Phase | Task | Schedule | Duration | Depends on |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **T1** | **Planning** | Finalize project requirements, campus academic scope, and data models. | Week 1 | 1 week | None |
| **T2** | **Design** | Design Figma screen wireframes, design tokens, and tactile UI components. | Week 2 | 1 week | T1 |
| **T3** | **Database** | Create PostgreSQL schema, tables, RLS security policies, and triggers. | Week 2 | 1 week | T1 |
| **T4** | **Development** | Build authentication, academic setup wizard, and native AppState layer. | Week 3 | 1 week | T2, T3 |
| **T5** | **Development** | Build Community Q&A Feed, anonymous asking, and subject filter chips. | Week 4 | 1 week | T4 |
| **T6** | **Development** | Build Tutor Directory, interactive booking sheet, and escrow wallet system. | Week 5 | 1 week | T4, T5 |
| **T7** | **Development** | Build 1-on-1 real-time tutoring chat, code block rendering, and notes hub. | Week 6 | 1 week | T6 |
| **T8** | **Testing** | Execute unit and widget test suites, verify RLS security, and test escrow edge cases. | Week 7 | 1 week | T6, T7 |
| **T9** | **Finalization** | Polish UI animations, complete user documentation, and prepare presentation. | Week 8 | 1 week | T8 |

This schedule represents an agile working timeline. Tasks T2 and T3 run in parallel during Week 2 to accelerate development, while Week 7 allows buffer for bug resolution and test automation adjustments before final delivery.

---

## XI. Test Case
Testing evaluates whether students, tutors, and administrators can complete their core activities reliably and whether the system upholds data privacy, escrow integrity, and validation constraints.

| Test Case ID | Scenario | Steps | Expected Results | Actual Results | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **TC-01** | Student account registration | Enter valid institutional email, strong password, and submit. | Account created; verification email triggered; navigates to setup wizard. | As expected | Passed |
| **TC-02** | Weak password rejection | Enter password with fewer than 6 characters or weak complexity. | Password meter flags weak; submission blocked with inline guidance. | As expected | Passed |
| **TC-03** | Academic setup completion | Select academic level, add three subject tags, and save profile. | Setup marked complete; tags saved and applied to campus feed. | As expected | Passed |
| **TC-04** | Post public question | Fill title, body, select subject 'Computer Science', and submit. | Question appears on feed under 'Computer Science' with author name. | As expected | Passed |
| **TC-05** | Post anonymous question | Toggle 'Ask Anonymously', enter question details, and publish. | Question displays on feed with author listed as 'Anonymous Student'. | As expected | Passed |
| **TC-06** | Subject feed filtering | Tap 'Mathematics' choice chip in campus feed. | Feed refreshes to display only Mathematics questions; other items hidden. | As expected | Passed |
| **TC-07** | Mark Best Answer | Question author taps 'Mark as Best Answer' on a peer response. | Best answer badge displays; +50 XP confetti animation triggers for both users. | As expected | Passed |
| **TC-08** | Unauthorized best answer marking | Non-author user views thread and attempts to mark an answer. | Action button is hidden or disabled; non-authors cannot mark best answer. | As expected | Passed |
| **TC-09** | Submit tutor booking with escrow | Student with sufficient balance books a 1-hour session. | Fee deducted to pending escrow; session status set to `Pending`. | As expected | Passed |
| **TC-10** | Insufficient balance booking | Student with 0 balance attempts to book a paid tutoring session. | System prevents booking and presents a wallet top-up modal. | As expected | Passed |
| **TC-11** | Tutor accepts booking | Tutor opens pending request and selects 'Accept Booking'. | Session status becomes `Accepted`; 1-on-1 chat room unlocks for both. | As expected | Passed |
| **TC-12** | Tutor declines booking | Tutor opens pending request and selects 'Decline Booking'. | Session status becomes `Rejected`; escrow fee is fully refunded to student. | As expected | Passed |
| **TC-13** | Code snippet rendering in chat | User sends formatted code block surrounded by markdown backticks. | Chat renders dark monospace container preserving indentation and syntax. | As expected | Passed |
| **TC-14** | Complete session and fee deduction | Student confirms completed session on a ₱500 booking. | ₱75 (15%) platform fee deducted; ₱425 credited to tutor wallet balance. | As expected | Passed |
| **TC-15** | Submit tutor review | Student submits a 5-star rating and written review after completion. | Tutor average rating updates; review appears on tutor public profile. | As expected | Passed |
| **TC-16** | Daily study streak increment | User performs an academic action on consecutive calendar days. | Streak flame increments by +1; habit preservation toast displays. | As expected | Passed |
| **TC-17** | Download study resource | User taps 'Download Notes' on a curated lecture guide. | File opens or downloads; resource download counter increments by +1. | As expected | Passed |
| **TC-18** | Tutor verification submission | Student uploads transcript PDF and GPA proof to verify tutor status. | Application enters `Pending` state; badge remains unverified until review. | As expected | Passed |
| **TC-19** | Admin approves tutor application | Administrator reviews credentials and taps 'Approve Application'. | User record updated with `is_verified: true`; emerald badge displays on profile. | As expected | Passed |
| **TC-20** | Unauthorized admin panel access | Standard student attempts navigating to `/admin` route. | Route guard intercepts navigation and redirects to home feed with warning. | As expected | Passed |
