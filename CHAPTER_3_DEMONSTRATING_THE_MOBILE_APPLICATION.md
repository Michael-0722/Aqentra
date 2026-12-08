# Chapter 3: Demonstrating the Mobile Application

This chapter follows the Milestone 6 rubric. Part A is the **UI Manual** (completeness, navigation and interactions, accuracy and clarity). Part B is the **Feature Highlights** (coverage and user benefits).

> Replace each `[Screenshot: ...]` placeholder with a readable, labeled capture of the final build before submission.

---

## PART A. UI MANUAL

### A.1 Getting Started

| Item | Details |
| :--- | :--- |
| Requirements | A University of Mindanao email (`@umindanao.edu.ph`) and a password of at least 8 characters with at least 1 number. |
| Running the app | `flutter pub get`, then `flutter run` (Chrome, Windows, or an Android/iOS device). Supabase credentials are read from the environment configuration (`.env.example`). |
| Light/Dark mode | The moon/sun toggle switches between the Daylight and Obsidian Dark themes. |

### A.2 Screen Inventory and Routes

| # | Screen | Route | Section |
| :-- | :--- | :--- | :--- |
| 1 | Splash | `/` | A.3 |
| 2 | Onboarding | `/onboarding` | A.3 |
| 3 | Login | `/login` | A.3 |
| 4 | Register | `/register` | A.3 |
| 5 | Email Confirmation | `/confirm-email` | A.3 |
| 6 | Academic Setup | `/setup` | A.3 |
| 7 | Home | `/home` | A.4 |
| 8 | Campus Feed | `/feed` | A.5 |
| 9 | Ask a Question | `/ask` | A.5 |
| 10 | Question Detail | `/question/:id` | A.5 |
| 11 | My Questions | `/my-questions` | A.5 |
| 12 | Peer Tutors (Find Tutors / My Tutor Desk) | `/tutoring` | A.6 |
| 13 | Public Profile | `/profile/:id` | A.6 |
| 14 | Request Tutoring sheet | modal | A.6 |
| 15 | Messages Inbox | `/messages`, `/chats` | A.7 |
| 16 | Tutoring Chat | `/chat/:sessionId` | A.7 |
| 17 | Study Materials | study materials screen | A.7 |
| 18 | Notifications | `/notifications` | A.8 |
| 19 | My Profile | `/me` | A.8 |
| 20 | Edit Profile | `/me/edit` | A.8 |
| 21 | Campus Shop, Top-Up, Achievements | modals | A.8 |
| 22 | Become a Campus Tutor | `/verify-tutor` | A.9 |
| 23 | Admin & Moderation | `/admin` | A.9 |

### A.3 Account Access and Setup

**Task 1: Create an account and finish setup**

1. Open the app. The splash screen checks for a saved session. New users go to the onboarding carousel; signed-in users go to the app.
2. Swipe or tap **Next** through the 3 onboarding pages. **Skip** goes to Login; **Get Started** on the last page goes to Register.
   `[Screenshot: Onboarding carousel]`
3. On **Register**, enter your full name (2-60 characters), UM email, password, and confirmation. The strength bar shows weak, medium (8+ characters with a number), or strong (12+ characters with a special character). Tick the UM Student Honor Code box and tap the register button.
   `[Screenshot: Register with strength bar and validation message]`
4. On **Email Confirmation**, enter the 6-digit code sent to your email (pasting works). **Resend** is available after a 60-second countdown.
   `[Screenshot: 6-box code entry]`
5. In the **Academic Setup** wizard (3 steps, with a progress bar):
   - Step 1: choose your academic level (1st-4th Year).
   - Step 2: choose 1 to 5 subjects.
   - Step 3: enter your school or college name (optional), then tap finish.
   `[Screenshot: Setup steps 1-3]`
6. You land on the Campus Feed.

**Task 2: Sign in and recover access**

1. On **Login**, enter your UM email and password, then sign in. Users who have finished setup go to Home; others go to Setup.
2. **Continue with Google** is available as an alternative.
3. **Forgot password** opens a sheet. Enter your UM email to receive a reset link.
4. If the email is not yet confirmed, the error message shows a **Verify** action that opens the confirmation screen.
   `[Screenshot: Login and Forgot Password sheet]`

### A.4 Home

The Home screen is the landing hub after login.

1. The header shows a time-based greeting, your college, and a flame pill with your streak. Tap the pill for a streak message.
2. The top bar shows the logo, your Study Coins balance (tap to top up), the Campus Shop icon, the notification bell, and your avatar (opens My Profile).
3. Two summary cards follow: **Unanswered Q&A** (opens the Feed) and **My Week** (opens Chats if you have active sessions, otherwise Tutors).
4. **Up next** shows your nearest pending or accepted session. Below it are the Peer Tutors carousel and a featured question.
5. Pull down to refresh.
   `[Screenshot: Home screen]`

### A.5 Questions and Answers

**Bottom navigation (every main screen):** `Home | Feed | + Ask | Tutors | Chats`. The center **+ Ask** button opens the question composer.
`[Screenshot: Bottom navigation bar]`

**Task 3: Browse and search the Feed**

1. Open **Feed**. Type in the search box to filter by title or body.
2. Tap a subject chip (for example Mathematics) to narrow the list. An academic-level filter is also available.
3. Pull down to refresh. Tap a question card to open it.
   `[Screenshot: Campus Feed with filters]`

**Task 4: Ask a question**

1. Tap **+ Ask**. Choose a subject.
2. Enter a title (10-120 characters) and a description (20-2000 characters). Character limits appear in the form.
3. Optionally add up to 3 image attachments and switch on **Ask Anonymously**.
4. Submit. The XP celebration overlay appears and you return to the Feed.
   `[Screenshot: Ask composer with validation]`

**Task 5: Answer, reply, and mark the best answer**

1. Open a question. Sort answers by **Most Relevant**, **Newest**, or **All**.
2. Type an answer (at least 20 characters) and post it.
3. Tap the thumbs-up to like. Tap **Reply** to add a threaded reply.
4. The question author taps **Mark Best Answer** and confirms. The answer gets a green **Best Answer** badge.
5. Authors can edit or delete their own content. The flag icon opens the report dialog for any answer or question.
   `[Screenshot: Question Detail with Best Answer badge]`

**Task 6: Manage your questions**

Open **My Questions** from the profile area and use the tabs (All, Open, Answered) to find your posts.
`[Screenshot: My Questions]`

### A.6 Peer Tutoring

**Task 7: Find a tutor and book a session**

1. Open **Tutors**. Filter by subject chip, turn on **Online Now**, or search by name, school, or subject.
2. Each tutor card shows a verified badge, rating, and hourly rate. Tap the card for the **Public Profile**.
   `[Screenshot: Tutor directory and public profile]`
3. Tap **Request**. In the sheet, choose a duration (30, 45, or 60 minutes, depending on the tutor), choose a subject, and describe what you need.
4. The estimated cost is shown (hourly rate x duration). Paid sessions are held in escrow; free volunteer tutors cost 0 coins.
5. Tap **Confirm Tutoring Request**. If your balance is too low, an error explains the shortfall and you can top up.
   `[Screenshot: Request Tutoring sheet with escrow estimate]`

**Task 8: Run the tutor desk (verified tutors)**

1. On **Tutors**, switch to **My Tutor Desk**. A badge shows pending requests.
2. Accept or decline incoming requests. Use **Customize Schedule** to set your available days, time window, and durations.
3. Use **Withdraw Earnings** to request a payout to an e-wallet account. An administrator must approve it.
   `[Screenshot: My Tutor Desk]`

### A.7 Chats and Study Materials

**Task 9: Chat and finish a session**

1. Open **Chats** to see all conversations. Search by name, subject, or message text, and filter by All, Active, or Completed.
   `[Screenshot: Messages inbox]`
2. Open a chat. The top bar shows the peer's Online/Offline status. A "typing" bubble appears while the peer types.
3. The **session bar** shows the state and escrow amount:
   - Tutor on a pending request: **Accept** or **Decline**.
   - Student on a pending request: **Cancel & Refund**.
   - Accepted session: **Complete Session** (either participant).
4. Type a message and tap send. Tap the **code** icon first to send monospace, syntax-highlighted code (triple backticks also work).
5. Tap the **paperclip** to share a note, PDF, or slide link. The **folder** icon lists all materials shared in the session.
6. On completion, the escrow is released to the tutor minus the platform fee (default 15%). Declined or cancelled paid sessions are refunded in full.
   `[Screenshot: Tutoring chat with code block and session bar]`

**Task 10: Use the study materials library**

1. Open **Study Materials**. Filter by All, Notes, PDFs, or Slides; filter by subject; or search by title.
2. Tap **Download** on a resource. Its download counter increases.
3. Tap the upload button to share your own resource (title, subject, type, file link).
   `[Screenshot: Study Materials library and upload sheet]`

### A.8 Profile, Wallet, and Rewards

**Task 11: Notifications**

Tap the bell. Unread items have a dot; use mark-all-read to clear them. Tapping an item opens the related screen.
`[Screenshot: Notifications]`

**Task 12: Profile and wallet**

1. Tap your avatar to open **My Profile**: bio, subjects, level progress (200 XP per level), answers, questions, day streak, and rating.
2. Tap **Edit Profile** to change your details.
   `[Screenshot: My Profile and Edit Profile]`
3. **Top Up:** tap the coins pill, pick a package (50, 100, 250, or 500 pesos), pick a payment method, and confirm. Coins are added to your balance.
4. **Campus Shop:** open it from the shop icon. Filter by Boosters, Exam Vaults, or Cosmetics and buy with coins. An error shows if you have too few coins.
5. **Achievements:** open the sheet, filter by category (Q&A, Tutoring, Streaks, Campus), and **claim** completed badges for XP and coins.
6. Use the theme toggle for Dark Mode, and **Sign Out** to leave the account.
   `[Screenshot: Top-Up dialog, Campus Shop, Achievements sheet]`

**Task 13: Global search**

Press `Ctrl+K` (or `Cmd+K`) on desktop or web to open Spotlight Search. Use the arrow keys to move, Enter to open, and Esc to close.
`[Screenshot: Spotlight Search]`

### A.9 Tutor Verification and Administration

**Task 14: Apply to become a verified tutor**

1. In My Profile, open **Become a Tutor**. The 4-step form has a progress bar.
2. Step 1: select the subjects you will teach. Step 2: describe your experience (at least 50 characters). Step 3: attach proof of your grades or credentials. Step 4: review and submit.
3. Your application shows as pending until an administrator decides.
   `[Screenshot: Verify Tutor steps and confirmation]`

**Task 15: Moderate the platform (administrators only)**

1. Open **Admin & Moderation**. Non-administrators see an **Access Denied (403)** screen with a **Return to Feed** button.
2. **Applications** tab: **Approve** or **Deny** each pending tutor application.
3. **Flags** tab: **Dismiss** a report or **Remove Content**.
4. **Users** tab: search members by name, email, or school and see their role.
   `[Screenshot: Admin tabs and 403 screen]`

### A.10 Quick Reference: Buttons and Components

| Component | Where | Action |
| :--- | :--- | :--- |
| Streak flame pill | Home header | Shows streak message |
| Coins pill | Top bar | Opens Top-Up |
| Shop icon | Top bar | Opens Campus Shop |
| Bell with badge | Top bar | Opens Notifications |
| Avatar | Top bar | Opens My Profile |
| Subject chips | Feed, Tutors, Materials | Filter lists |
| `+ Ask` button | Bottom bar | Opens question composer |
| Emerald badge | Tutor cards, profiles | Marks a verified tutor |
| Green dot | Avatars | Marks a user who is online |
| Paperclip / `</>` icon | Chat composer | Share material / code mode |

---

## PART B. FEATURE HIGHLIGHTS

### B.1 Coverage Summary

| # | Core Feature | What It Does | Where to Find It |
| :-- | :--- | :--- | :--- |
| 1 | Campus-verified accounts | Registration and sign-in accept only `@umindanao.edu.ph` emails, require OTP confirmation, and use a 3-step academic setup. | Register, Email Confirmation, Setup |
| 2 | Community Q&A | Post questions (optionally anonymous, with up to 3 images), filter by subject and level, answer, reply in threads, like, report, and mark a Best Answer. | Feed, Ask, Question Detail |
| 3 | Verified peer tutoring | Browse tutors by subject and availability, view profiles, and send booking requests with a chosen duration. | Tutors, Public Profile |
| 4 | Escrow wallet | Funds are held at booking, released to the tutor minus the platform fee on completion, and refunded on decline or cancellation. | Request sheet, Chat session bar, Wallet |
| 5 | Real-time tutoring chat | Live messages, presence, typing indicator, syntax-highlighted code, and in-chat file sharing. | Chats |
| 6 | Study materials | Browse, upload, and download notes, PDFs, and slides with download counters. | Study Materials, Chat |
| 7 | Gamification | XP, levels, daily streak, confetti celebration, achievements, and coin rewards. | Home, Profile, Achievements |
| 8 | Study Coins and Campus Shop | Top up coins, spend them on boosters, exam vaults, and cosmetics. | Top-Up, Campus Shop |
| 9 | Tutor desk and verification | Apply for verified status, manage requests and schedule, and request withdrawals. | Become a Tutor, My Tutor Desk |
| 10 | Administration | Review tutor applications, moderate reports, search users, and approve withdrawals; protected by an access guard. | Admin |
| 11 | Notifications and search | Unread alerts, mark all read, and Spotlight Search across the app. | Notifications, `Ctrl+K` |
| 12 | Personalization | Light and Obsidian Dark themes, editable profile. | Top bar, Edit Profile |

### B.2 User Benefits

| Feature | User Need | How It Helps |
| :--- | :--- | :--- |
| Campus-verified accounts | Trust that peers are real UM students. | Restricting sign-up to the school domain reduces impersonation and keeps help relevant to local courses. |
| Community Q&A | Quick help outside office hours. | Subject filters surface relevant questions fast. Anonymous posting lowers the fear of looking uninformed, and the Best Answer badge points readers to the solution that worked. |
| Verified peer tutoring | Reliable one-on-one help from someone who has passed the course. | Verified badges, ratings, rates, and schedules let students pick a tutor with confidence and without long message exchanges. |
| Escrow wallet | Safety when paying a classmate. | Students pay only for sessions that happen; tutors know the funds are reserved. Refunds are automatic when a session is declined or cancelled. |
| Real-time chat with code blocks | Clear explanations of technical problems. | Monospace, highlighted code keeps indentation readable, and presence and typing cues show when the peer is available. |
| Study materials | One place for notes instead of scattered chats and drives. | Subject and type filters make material easy to find; sharing inside a session keeps files tied to the lesson. |
| Gamification | Motivation to study consistently. | Streaks, XP, levels, and instant celebrations reward daily habits. Achievements add clear short-term goals. |
| Study Coins and Shop | A simple way to pay and be rewarded. | One balance covers tutoring, boosters, and rewards, and earned coins reduce the need to top up. |
| Tutor desk and verification | A way for strong students to teach and earn. | Tutors control their rate, days, and durations, and can withdraw earnings after admin approval. |
| Administration | A safe, well-moderated community. | Credential checks and report handling keep the platform trustworthy; the access guard protects admin tools. |
| Notifications and search | Not missing replies or bookings, and finding things quickly. | Badges and alerts prompt timely responses; Spotlight Search reaches any question, tutor, or resource in a few keystrokes. |
| Dark Mode | Comfortable late-night studying. | The Obsidian theme reduces glare during evening sessions. |

---

## Notes Before Submission

- Capture screenshots from the final build and label each with its screen name.
- Confirm the XP values you quote against the build you demonstrate, since the app currently shows slightly different values in different places for answers and best answers.
- The rubric's completion check counts a feature only if its behavior is demonstrated, so have each task above ready to run live.
