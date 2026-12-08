const fs = require('fs');
const path = require('path');
const zlib = require('zlib');

class SimpleZip {
  constructor() {
    this.entries = [];
  }

  addFile(name, content) {
    const data = Buffer.isBuffer(content) ? content : Buffer.from(content, 'utf8');
    const crc = zlib.crc32(data);
    const compressed = zlib.deflateRawSync(data);
    this.entries.push({
      name,
      uncompressedSize: data.length,
      compressedSize: compressed.length,
      crc,
      compressedData: compressed
    });
  }

  toBuffer() {
    const parts = [];
    let offset = 0;
    const cdHeaders = [];

    for (const entry of this.entries) {
      const nameBuf = Buffer.from(entry.name, 'utf8');
      const lh = Buffer.alloc(30);
      lh.writeUInt32LE(0x04034b50, 0); // signature
      lh.writeUInt16LE(20, 4); // version needed
      lh.writeUInt16LE(0, 6); // flags
      lh.writeUInt16LE(8, 8); // compression = deflate
      lh.writeUInt16LE(0, 10); // mod time
      lh.writeUInt16LE(0, 12); // mod date
      lh.writeUInt32LE(entry.crc, 14);
      lh.writeUInt32LE(entry.compressedSize, 18);
      lh.writeUInt32LE(entry.uncompressedSize, 22);
      lh.writeUInt16LE(nameBuf.length, 26);
      lh.writeUInt16LE(0, 28); // extra len

      const localEntryOffset = offset;
      parts.push(lh, nameBuf, entry.compressedData);
      offset += lh.length + nameBuf.length + entry.compressedData.length;

      const cd = Buffer.alloc(46);
      cd.writeUInt32LE(0x02014b50, 0);
      cd.writeUInt16LE(20, 4); // version made by
      cd.writeUInt16LE(20, 6); // version needed
      cd.writeUInt16LE(0, 8); // flags
      cd.writeUInt16LE(8, 10); // compression
      cd.writeUInt16LE(0, 12); // mod time
      cd.writeUInt16LE(0, 14); // mod date
      cd.writeUInt32LE(entry.crc, 16);
      cd.writeUInt32LE(entry.compressedSize, 20);
      cd.writeUInt32LE(entry.uncompressedSize, 24);
      cd.writeUInt16LE(nameBuf.length, 28);
      cd.writeUInt16LE(0, 30); // extra len
      cd.writeUInt16LE(0, 32); // comment len
      cd.writeUInt16LE(0, 34); // disk start
      cd.writeUInt16LE(0, 36); // internal attr
      cd.writeUInt32LE(0, 38); // external attr
      cd.writeUInt32LE(localEntryOffset, 42);

      cdHeaders.push(cd, nameBuf);
    }

    const cdStart = offset;
    let cdSize = 0;
    for (const b of cdHeaders) {
      parts.push(b);
      cdSize += b.length;
    }

    const eocd = Buffer.alloc(22);
    eocd.writeUInt32LE(0x06054b50, 0);
    eocd.writeUInt16LE(0, 4);
    eocd.writeUInt16LE(0, 6);
    eocd.writeUInt16LE(this.entries.length, 8);
    eocd.writeUInt16LE(this.entries.length, 10);
    eocd.writeUInt32LE(cdSize, 12);
    eocd.writeUInt32LE(cdStart, 16);
    eocd.writeUInt16LE(0, 20);
    parts.push(eocd);

    return Buffer.concat(parts);
  }
}

function escapeXml(str) {
  if (!str) return '';
  return String(str)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&apos;');
}

function p(text, options = {}) {
  const align = options.align ? `<w:jc w:val="${options.align}"/>` : '';
  const spacing = options.spacingBefore || options.spacingAfter ? 
    `<w:spacing ${options.spacingBefore ? `w:before="${options.spacingBefore}"` : ''} ${options.spacingAfter ? `w:after="${options.spacingAfter}"` : ''}/>` : '';
  const style = options.style ? `<w:pStyle w:val="${options.style}"/>` : '';
  const pPr = (align || spacing || style) ? `<w:pPr>${style}${align}${spacing}</w:pPr>` : '';

  const rPrItems = [];
  if (options.bold) rPrItems.push('<w:b/>');
  if (options.italic) rPrItems.push('<w:i/>');
  if (options.color) rPrItems.push(`<w:color w:val="${options.color}"/>`);
  if (options.size) rPrItems.push(`<w:sz w:val="${options.size}"/>`);
  if (options.font) rPrItems.push(`<w:rFonts w:ascii="${options.font}" w:hAnsi="${options.font}"/>`);
  const rPr = rPrItems.length > 0 ? `<w:rPr>${rPrItems.join('')}</w:rPr>` : '';

  return `<w:p>${pPr}<w:r>${rPr}<w:t xml:space="preserve">${escapeXml(text)}</w:t></w:r></w:p>`;
}

function multiRunP(runs, options = {}) {
  const align = options.align ? `<w:jc w:val="${options.align}"/>` : '';
  const spacing = options.spacingBefore || options.spacingAfter ? 
    `<w:spacing ${options.spacingBefore ? `w:before="${options.spacingBefore}"` : ''} ${options.spacingAfter ? `w:after="${options.spacingAfter}"` : ''}/>` : '';
  const pPr = (align || spacing) ? `<w:pPr>${align}${spacing}</w:pPr>` : '';

  const rXml = runs.map(run => {
    const rPrItems = [];
    if (run.bold) rPrItems.push('<w:b/>');
    if (run.italic) rPrItems.push('<w:i/>');
    if (run.color) rPrItems.push(`<w:color w:val="${run.color}"/>`);
    if (run.size) rPrItems.push(`<w:sz w:val="${run.size}"/>`);
    if (run.font) rPrItems.push(`<w:rFonts w:ascii="${run.font}" w:hAnsi="${run.font}"/>`);
    const rPr = rPrItems.length > 0 ? `<w:rPr>${rPrItems.join('')}</w:rPr>` : '';
    return `<w:r>${rPr}<w:t xml:space="preserve">${escapeXml(run.text)}</w:t></w:r>`;
  }).join('');

  return `<w:p>${pPr}${rXml}</w:p>`;
}

function heading1(text) {
  return p(text, { style: 'Heading1', bold: true, size: 28, color: '5865F2', spacingBefore: 280, spacingAfter: 120 });
}

function heading2(text) {
  return p(text, { style: 'Heading2', bold: true, size: 22, color: '0F172A', spacingBefore: 200, spacingAfter: 80 });
}

function heading3(text) {
  return p(text, { style: 'Heading3', bold: true, size: 20, color: '334155', spacingBefore: 160, spacingAfter: 60 });
}

function table(rows, colWidths = []) {
  const tblPr = `
    <w:tblPr>
      <w:tblW w:w="9600" w:type="dxa"/>
      <w:tblBorders>
        <w:top w:val="single" w:sz="4" w:space="0" w:color="CBD5E1"/>
        <w:bottom w:val="single" w:sz="4" w:space="0" w:color="CBD5E1"/>
        <w:left w:val="single" w:sz="4" w:space="0" w:color="CBD5E1"/>
        <w:right w:val="single" w:sz="4" w:space="0" w:color="CBD5E1"/>
        <w:insideH w:val="single" w:sz="4" w:space="0" w:color="E2E8F0"/>
        <w:insideV w:val="single" w:sz="4" w:space="0" w:color="E2E8F0"/>
      </w:tblBorders>
      <w:tblCellMar>
        <w:top w:w="120" w:type="dxa"/>
        <w:left w:w="140" w:type="dxa"/>
        <w:bottom w:w="120" w:type="dxa"/>
        <w:right w:w="140" w:type="dxa"/>
      </w:tblCellMar>
    </w:tblPr>`;

  const trs = rows.map((row, rIdx) => {
    const isHeader = rIdx === 0;
    const cells = row.map((cell, cIdx) => {
      const width = colWidths[cIdx] || 2400;
      const shd = cell.shd || (isHeader ? '0F172A' : (rIdx % 2 === 1 ? 'F8FAFC' : 'FFFFFF'));
      const tcPr = `<w:tcPr><w:tcW w:w="${width}" w:type="dxa"/><w:shd w:val="clear" w:color="auto" w:fill="${shd}"/></w:tcPr>`;
      const cellContent = cell.content || p(cell.text || '', {
        bold: isHeader || cell.bold,
        color: isHeader ? 'FFFFFF' : (cell.color || '0F172A'),
        size: cell.size || 18,
        align: cell.align || 'left'
      });
      return `<w:tc>${tcPr}${cellContent}</w:tc>`;
    }).join('');
    return `<w:tr>${cells}</w:tr>`;
  }).join('');

  return `<w:tbl>${tblPr}${trs}</w:tbl>`;
}

function generateContentTypesXml() {
  return `<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>
  <Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/>
</Types>`;
}

function generateRelsXml() {
  return `<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>
</Relationships>`;
}

function generateDocRelsXml() {
  return `<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>
</Relationships>`;
}

function generateStylesXml() {
  return `<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:styles xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:docDefaults>
    <w:rPrDefault>
      <w:rPr>
        <w:rFonts w:ascii="Segoe UI" w:hAnsi="Segoe UI" w:cs="Segoe UI"/>
        <w:sz w:val="21"/>
        <w:color w:val="0F172A"/>
      </w:rPr>
    </w:rPrDefault>
    <w:pPrDefault>
      <w:pPr>
        <w:spacing w:line="280" w:lineRule="auto" w:after="120"/>
      </w:pPr>
    </w:pPrDefault>
  </w:docDefaults>
  <w:style w:type="paragraph" w:styleId="Heading1">
    <w:name w:val="heading 1"/>
    <w:pPr>
      <w:spacing w:before="300" w:after="120"/>
    </w:pPr>
    <w:rPr>
      <w:rFonts w:ascii="Segoe UI" w:hAnsi="Segoe UI"/>
      <w:b/>
      <w:sz w:val="28"/>
      <w:color w:val="5865F2"/>
    </w:rPr>
  </w:style>
  <w:style w:type="paragraph" w:styleId="Heading2">
    <w:name w:val="heading 2"/>
    <w:pPr>
      <w:spacing w:before="240" w:after="80"/>
    </w:pPr>
    <w:rPr>
      <w:rFonts w:ascii="Segoe UI" w:hAnsi="Segoe UI"/>
      <w:b/>
      <w:sz w:val="22"/>
      <w:color w:val="0F172A"/>
    </w:rPr>
  </w:style>
  <w:style w:type="paragraph" w:styleId="Heading3">
    <w:name w:val="heading 3"/>
    <w:pPr>
      <w:spacing w:before="180" w:after="60"/>
    </w:pPr>
    <w:rPr>
      <w:rFonts w:ascii="Segoe UI" w:hAnsi="Segoe UI"/>
      <w:b/>
      <w:sz w:val="20"/>
      <w:color w:val="334155"/>
    </w:rPr>
  </w:style>
</w:styles>`;
}

function generateDocumentXml() {
  const bodyItems = [];

  // Title Block
  bodyItems.push(p('Chapter 1:\nConceptualizing the Mobile Application', { bold: true, color: '5865F2', size: 34, spacingBefore: 100, spacingAfter: 120 }));
  
  // Section I
  bodyItems.push(heading1('I. Introduction'));
  bodyItems.push(p('Aqentra is a proposed mobile application where university students can ask coursework questions, book verified peer tutors, and exchange curated academic study materials. Students describe their academic questions, attach code snippets or diagrams, and choose whether to post openly or anonymously. Peer tutors showcase their subject specialties, verified academic credentials, and availability schedules, offering structured one-on-one sessions. Students browse an academic feed organized by discipline, find relevant coursework discussions, and connect directly with tutors who have mastered specific courses.', { size: 21 }));
  bodyItems.push(p('Continuing this project is worthwhile because finding dependable academic assistance during late-night study sessions or before major examinations remains a persistent student struggle. Traditional university office hours are limited, professors cannot respond instantaneously to hundreds of student emails, and commercial tutoring services are expensive and detached from local campus syllabi. Aqentra brings academic inquiry, verified peer mentorship, notes distribution, and daily study motivation together into a single cohesive platform. A unified account allows a student to both seek help as a learner and offer tutoring in subjects where they excel. The project also provides concrete, well-defined features to engineer and test in Flutter, including multi-subject filtering, real-time messaging with syntax-highlighted code blocks, escrow-backed session booking, and gamified study streak mechanics.', { size: 21 }));
  bodyItems.push(p('Aqentra could earn revenue through a modest platform service fee (e.g., 10% to 15%) applied to paid one-on-one peer tutoring sessions, alongside optional cosmetic enhancements in the campus shop such as custom student badges or profile themes. Basic student registration, coursework Q&A, peer answer submissions, study materials browsing, and open resource downloads remain completely free. This proposed business model ensures platform self-sustainability to fund backend database infrastructure, cloud storage for PDF notes, and ongoing development while keeping foundational academic help freely accessible to the student community.', { size: 21 }));

  // Section II
  bodyItems.push(heading1('II. Purpose and Value Proposition'));
  bodyItems.push(p('University students often waste valuable study time navigating fragmented communication channels, including scattered group chats, unorganized cloud folders, and cluttered learning management systems. Course notes and formula sheets get lost in casual chat banter, and asking questions in large lecture halls often triggers intimidation and impostor syndrome. Concurrently, high-achieving students willing to tutor lack a formal, campus-verified platform to display their credentials, schedule appointments, and receive safe compensation.', { size: 21 }));
  bodyItems.push(p('Aqentra consolidates academic Q&A, verified peer tutoring, notes distribution, and focused messaging into one accessible mobile environment. Coursework inquiries are categorized by academic subjects with dynamic filter chips, peer tutors display verifiable credentials and student ratings, and a secure escrow wallet protects session payments until tutoring is delivered.', { size: 21 }));
  bodyItems.push(p('The value of the application stems from uniting academic collaboration with positive habit-forming reinforcement. Students build continuous study routines through daily streak flames (🔥) and reputation XP points (⭐), receive timely homework explanations without fear of judgment, and transition seamlessly between learning and tutoring without managing multiple accounts.', { size: 21 }));

  // Section III
  bodyItems.push(heading1('III. Target Audience'));
  bodyItems.push(multiRunP([{ text: 'Undergraduate and graduate students. ', bold: true }, { text: 'Learners across STEM, Humanities, Business, and Health Sciences who need prompt homework clarification, peer study partners, and verified exam study materials.' }], { size: 20 }));
  bodyItems.push(multiRunP([{ text: 'Peer tutors and teaching assistants. ', bold: true }, { text: 'High-performing upperclassmen who want to monetize their subject mastery, build verifiable academic tutoring credentials, and share lecture summaries with their peers.' }], { size: 20 }));
  bodyItems.push(multiRunP([{ text: 'Campus study groups and student organizations. ', bold: true }, { text: 'Departmental student organizations and academic societies requiring a centralized, distraction-free repository for lecture notes, problem sets, and review guides.' }], { size: 20 }));
  bodyItems.push(multiRunP([{ text: 'Platform administrators and academic moderators. ', bold: true }, { text: 'University moderators tasked with reviewing tutor credential applications (transcripts and GPA verification), managing community content reports, and supervising platform settings.' }], { size: 20 }));
  bodyItems.push(p('Students select their academic level and initial subjects during registration and can seamlessly apply for verified tutor status from their profile. Platform administrators have separately assigned credentials and protected dashboard tools to oversee users and content.', { size: 21, spacingBefore: 80 }));

  // Section IV
  bodyItems.push(heading1('IV. Core Functionalities'));
  bodyItems.push(heading2('1. Community Academic Q&A Feed and Subject Discovery'));
  bodyItems.push(p('Students post coursework questions with formatted text, optional code snippets, and homework images, with an option to toggle anonymous asking. Questions are tagged with academic disciplines (such as Computer Science, Mathematics, Physics, and Engineering) and academic levels. The campus feed enables filtering by subject pills and sorting by recent or trending activity. Original question authors can mark an accepted response as the "Best Answer," which awards celebratory XP to both participants and visually marks the thread as resolved.', { size: 21 }));
  bodyItems.push(p('A Form with TextFormField inputs collects question details, while horizontal ChoiceChip widgets make subject selection intuitive. ListView.builder and Card widgets present the feed in a responsive mobile layout.', { size: 20, italic: true }));

  bodyItems.push(heading2('2. Verified Peer Tutoring Directory, Escrow Booking, and 1-on-1 Chat'));
  bodyItems.push(p('Students browse verified peer tutors displaying emerald verification badges (#10B981), star ratings, subject specialties, hourly rates, and availability windows. Students initiate a booking via an interactive bottom modal sheet, selecting the subject, date, time slot, and duration. The system places the required fee into a protected escrow hold. The tutor reviews the request and accepts or declines it. Once accepted, a dedicated one-on-one tutoring chat unlocks with monospace code formatting and real-time presence indicators (🟢 Online). Upon completion, the student confirms the session, the escrow is released to the tutor (minus the platform fee), and the student leaves a 5-star rating.', { size: 21 }));
  bodyItems.push(p('ListTile and ModalBottomSheet organize directory cards and booking sheets, TextFormField captures booking notes, and clearly labeled action buttons support session lifecycle state changes. Monospace terminal code containers preserve code indentation during academic chats.', { size: 20, italic: true }));

  bodyItems.push(heading2('3. Curated Study Materials Repository and Campus Gamification'));
  bodyItems.push(p('Students upload and download peer-reviewed study notes, lecture slides, and formula cheat sheets, with real-time download counters and file format indicators. To foster consistent study habits, Aqentra integrates a retention engine: daily study streak flames (🔥) track continuous active days, and positive actions (asking questions, answering, uploading notes) trigger an animated overlay featuring 35 custom canvas confetti particles and XP level progression.', { size: 21 }));
  bodyItems.push(p('Card and ListView widgets present study resources, CustomPainter renders celebratory confetti, and LinearProgressIndicator displays XP milestones.', { size: 20, italic: true }));

  // Section V
  bodyItems.push(heading1('V. Technical Feasibility & Flutter Elements'));
  bodyItems.push(p('The proposed technical setup connects Flutter, native state management, and Supabase backend services with their purpose in the app and the main technical considerations that must be handled.', { size: 21, spacingAfter: 80 }));

  const techRows = [
    [
      { text: 'Technical Area', bold: true },
      { text: 'Flutter Elements and Tools', bold: true },
      { text: 'Use and Technical Considerations', bold: true }
    ],
    [
      { text: 'Interface and navigation', bold: true },
      { text: 'Flutter, Dart, Form, TextFormField, Card, ListView, ModalBottomSheet, Hero' },
      { text: 'Build reusable mobile screens, forms, question cards, and modal sheets. Validate inputs and keep layouts responsive across diverse phone screen sizes.' }
    ],
    [
      { text: 'Profiles, roles, and app state', bold: true },
      { text: 'ChoiceChip, SegmentedButton, InheritedNotifier, ChangeNotifier, AppState' },
      { text: 'Maintain profile details, active academic disciplines, and wallet balances. Update UI reactively without third-party state libraries while keeping administrative privileges separate.' }
    ],
    [
      { text: 'Account access and security', bold: true },
      { text: 'Supabase Auth (GoTrue), PostgreSQL Row Level Security (RLS)' },
      { text: 'Provide institutional email registration, manage secure session tokens, and enforce data isolation policies directly at the database layer.' }
    ],
    [
      { text: 'Shared data and real-time chat', bold: true },
      { text: 'Supabase Realtime (WebSockets), StreamBuilder, Badge, Custom Monospace Container' },
      { text: 'Store profiles, questions, answers, and study notes. Stream real-time chat messages, online presence indicators, and unread notification counts.' }
    ],
    [
      { text: 'Subject discovery and feed filtering', bold: true },
      { text: 'Dart list filtering, ChoiceChip, SearchDelegate, Spotlight Search Modal' },
      { text: 'Filter questions and tutors by academic discipline. Maintain fast client-side query performance and smooth scrolling.' }
    ],
    [
      { text: 'Escrow booking and session lifecycle', bold: true },
      { text: 'PostgreSQL Transactions, BottomSheet, Escrow Wallet Logic' },
      { text: 'Lock student booking funds in escrow upon request. Atomically release funds to tutor or issue refunds upon cancellation to avoid double-spend or race conditions.' }
    ],
    [
      { text: 'Study materials and gamification engine', bold: true },
      { text: 'Supabase Storage, CustomPainter, AnimationController, AnimatedBuilder' },
      { text: 'Upload and download PDF/image study guides. Render 60 FPS 35-particle confetti celebrations and streak flame animations without frame drops.' }
    ]
  ];
  bodyItems.push(table(techRows, [2000, 3400, 4200]));

  // Page Break or Heading for Chapter 2
  bodyItems.push(p('', { spacingBefore: 240, spacingAfter: 120 }));
  bodyItems.push(p('CHAPTER 2', { bold: true, color: '5865F2', size: 34, spacingBefore: 180, spacingAfter: 120 }));

  // Section VI: Wireframes
  bodyItems.push(heading1('VI. Wireframes'));
  bodyItems.push(p('The screens in Aqentra follow the academic workflows students and tutors carry out daily: asking homework questions, booking a verified tutor, chatting in focused study rooms, downloading notes, and tracking learning progress. A student maintains one account and can access both learning and tutoring tools seamlessly. The descriptions below explain each functional group of screens.', { size: 21 }));

  bodyItems.push(heading2('Account, Onboarding, and Academic Setup Screens'));
  bodyItems.push(p('Users begin through an onboarding carousel highlighting the core features of the platform. They can sign in or register with their campus email, guided by a dynamic three-tier password strength indicator. After confirming their email, an academic setup wizard guides them to configure their grade level, major subjects, and avatar. From the profile screen, users can edit information, view their wallet balance, or sign out.'));
  bodyItems.push(p('[Insert screenshots: Onboarding Carousel, Sign In, Register with Password Strength Bar, Email Confirmation, and Academic Setup Wizard.]', { italic: true, color: '5865F2' }));

  bodyItems.push(heading2('Campus Hub and Community Feed Screens'));
  bodyItems.push(p('The community feed displays coursework inquiries with subject filter chips, search options, and pull-to-refresh. Students can open a question composer with an anonymous asking toggle, review detailed question threads with accepted best answers, or manage their own submitted questions.'));
  bodyItems.push(p('[Insert screenshots: Community Q&A Feed, Ask Question Composer, Question Detail with Best Answer Badge, and My Questions Tab.]', { italic: true, color: '5865F2' }));

  bodyItems.push(heading2('Peer Tutoring and Booking Screens'));
  bodyItems.push(p('Students browse certified peer tutors filtered by discipline, inspecting verified emerald badges, ratings, hourly rates, and specialties. Tapping a tutor opens their public profile, from which the student can open a request bottom sheet to choose an available date, time, and session duration.'));
  bodyItems.push(p('[Insert screenshots: Tutoring Directory, Public Tutor Profile, and Request Tutoring Bottom Sheet.]', { italic: true, color: '5865F2' }));

  bodyItems.push(heading2('Academic Chat and Study Materials Screens'));
  bodyItems.push(p('The messages inbox organizes ongoing conversations with online status dots and last-message previews. Opening a chat reveals a focused one-on-one study room featuring monospace syntax-highlighted code blocks for technical discussions. The materials screen displays peer-curated lecture slides and formula cheat sheets with download counters.'));
  bodyItems.push(p('[Insert screenshots: Messages Inbox, Tutoring 1-on-1 Chat with Monospace Code Block, and Study Materials Repository.]', { italic: true, color: '5865F2' }));

  bodyItems.push(heading2('Gamification, Profile, and Management Screens'));
  bodyItems.push(p('The profile screen presents student statistics, daily study streak flames, and XP progression. Users can open the campus shop to redeem XP for avatar items or top up their tutoring wallet. Tutors can submit transcript verification requests, and administrators can access a protected panel to review verification applications and moderate reported content.'));
  bodyItems.push(p('[Insert screenshots: Own Profile with Streak Flames, Campus Shop & Top-Up Modal, Verify Tutor Application, and Admin Moderation Dashboard.]', { italic: true, color: '5865F2' }));

  // Section VII: Task Analysis
  bodyItems.push(heading1('VII. Task Analysis'));
  bodyItems.push(p('The primary tutoring workflow starts when a student identifies a coursework need and concludes when the tutor delivers the session, the escrow payment is released, and feedback is recorded. The steps below detail how both participants take part:', { size: 21 }));

  const steps = [
    'Sign in and open the campus hub. The student logs into Aqentra and lands on the community hub, where they can browse questions or switch to the tutor directory.',
    'Discover a verified peer tutor. The student filters tutors by subject (e.g., Data Structures) and selects a tutor with verified credentials and strong peer ratings.',
    'Configure and submit a session booking. The student opens the booking sheet, selects an available time slot and duration, and reviews the hourly rate. Submitting places the required funds into an escrow hold, marking the session status as Pending.',
    'Tutor reviews the booking. The tutor receives an in-app notification, inspects the requested topic and time slot, and accepts or declines the session.',
    'Session confirmed and chat unlocked. Acceptance updates the session to Accepted, and a dedicated one-on-one academic chat room is established.',
    'Conduct the academic session. Both users collaborate in the chat room, exchanging messages, explanations, and formatted code snippets with real-time presence indicators.',
    'Complete session and release escrow. Once the tutoring session concludes, the student or tutor marks the session as Completed. The system automatically deducts the platform service fee (15%), transfers the remaining escrow balance to the tutor\'s wallet, and increments the tutor\'s completed session count.',
    'Submit peer review and earn XP. The student rates the session from 1 to 5 stars with written feedback. Both student and tutor receive XP points, triggering an animated confetti celebration and updating their daily study streaks.'
  ];
  steps.forEach((st, idx) => {
    bodyItems.push(p(`${idx + 1}. ${st}`, { size: 20, spacingBefore: 40, spacingAfter: 40 }));
  });
  bodyItems.push(p('If a tutor declines a request or the student cancels before acceptance, the escrow funds are immediately refunded to the student\'s wallet balance. A tutor cannot accept overlapping sessions for the same time slot, keeping booking commitments accurate.', { size: 21, spacingBefore: 80 }));

  // Section VIII: Use Case
  bodyItems.push(heading1('VIII. Use Case'));
  bodyItems.push(p('The application serves three primary actors: Students (Learners), Verified Peer Tutors, and Platform Administrators/Moderators. A single user can act as both a student and a peer tutor.', { size: 21 }));

  const actorRows = [
    [{ text: 'Actor', bold: true }, { text: 'Main activities', bold: true }],
    [{ text: 'Student (Learner)', bold: true }, { text: 'Maintain profile and subjects, post questions (openly or anonymously), answer peer questions, browse tutors, book sessions with escrow, download study materials, and rate completed sessions.' }],
    [{ text: 'Peer Tutor', bold: true }, { text: 'Maintain tutor profile and availability, submit verification credentials, review and accept booking requests, conduct one-on-one chat tutoring, and receive wallet payouts.' }],
    [{ text: 'Platform Administrator', bold: true }, { text: 'Review and approve tutor credential applications, investigate content and user reports, adjust platform commission fees, and moderate public posts.' }]
  ];
  bodyItems.push(table(actorRows, [3000, 6600]));
  bodyItems.push(p('', { spacingBefore: 80, spacingAfter: 80 }));

  const ucRows = [
    [{ text: 'ID', bold: true }, { text: 'Use case', bold: true }, { text: 'Actor', bold: true }, { text: 'Main flow', bold: true }],
    [{ text: 'UC-01' }, { text: 'Register and Complete Academic Setup' }, { text: 'Student' }, { text: 'Enter institutional email and password, verify email via token, select academic level and subjects, and initialize profile.' }],
    [{ text: 'UC-02' }, { text: 'Post Coursework Question' }, { text: 'Student' }, { text: 'Enter question title, body, subject, and optional attachments; optionally toggle anonymous asking; publish to campus feed.' }],
    [{ text: 'UC-03' }, { text: 'Answer Question and Mark Best Answer' }, { text: 'Student' }, { text: 'Post a step-by-step response to an inquiry. Original author selects "Mark as Best Answer," awarding XP to both users.' }],
    [{ text: 'UC-04' }, { text: 'Filter Feed and Search Content' }, { text: 'Student' }, { text: 'Select subject chips or use Spotlight Search (Ctrl+K) to filter open questions, tutors, and study guides.' }],
    [{ text: 'UC-05' }, { text: 'Book a Peer Tutoring Session' }, { text: 'Student' }, { text: 'Select a tutor, pick date and time slot, lock required funds in escrow, and submit booking request.' }],
    [{ text: 'UC-06' }, { text: 'Accept or Decline Booking' }, { text: 'Peer Tutor' }, { text: 'Open booking alert, review proposed topic and schedule, and either accept (unlocking chat) or decline (refunding student).' }],
    [{ text: 'UC-07' }, { text: 'Conduct Tutoring Chat' }, { text: 'Student & Tutor' }, { text: 'Exchange messages and syntax-highlighted code blocks in a dedicated session chat with online presence dots.' }],
    [{ text: 'UC-08' }, { text: 'Complete Session and Release Escrow' }, { text: 'Student & Tutor' }, { text: 'Conclude tutoring; student confirms completion. Platform deducts service fee, credits tutor balance, and prompts review.' }],
    [{ text: 'UC-09' }, { text: 'Upload and Download Study Materials' }, { text: 'Student & Tutor' }, { text: 'Upload PDF/slide summaries categorized by subject; browse and download guides with real-time download counters.' }],
    [{ text: 'UC-10' }, { text: 'Verify Tutor and Moderate Content' }, { text: 'Administrator' }, { text: 'Inspect submitted transcripts and GPA proofs to approve tutor status; review flagged reports and moderate content.' }]
  ];
  bodyItems.push(table(ucRows, [1200, 2800, 1800, 3800]));
  bodyItems.push(p('A student must have an active authenticated session and sufficient wallet balance before booking a paid tutoring session. If the balance is insufficient, the application prompts a wallet top-up modal. All escrow transactions are processed atomically: once a session is accepted, neither party can alter the rate. If an administrator revokes a tutor\'s verification, active sessions remain protected until concluded or refunded.', { size: 21, spacingBefore: 80 }));

  // Section IX: Conceptual Framework
  bodyItems.push(heading1('IX. Conceptual Framework'));
  bodyItems.push(p('The conceptual framework illustrates how data enters Aqentra, how the Flutter frontend and Supabase backend process it, and what outcomes and visual feedback users receive in return.', { size: 21 }));

  const cfRows = [
    [{ text: 'Input', bold: true }, { text: 'Process', bold: true }, { text: 'Output', bold: true }],
    [{ text: 'Account credentials and academic setup' }, { text: 'Validate institutional domain, generate auth token, and initialize user profile record.' }, { text: 'Authenticated student profile with customized subject feed and starting wallet balance.' }],
    [{ text: 'Coursework question details and anonymous toggle' }, { text: 'Sanitize text, attach subject tag, parse code snippets, and insert into questions table.' }, { text: 'Published campus inquiry on the feed, hiding author profile if marked anonymous.' }],
    [{ text: 'Peer answer submission' }, { text: 'Validate minimum length, notify question author, and link answer to parent question.' }, { text: 'Published answer thread and in-app notification sent to the author.' }],
    [{ text: 'Author selects Best Answer' }, { text: 'Trigger award_xp routine (+50 XP), update answer record flag, and mark question solved.' }, { text: 'Confetti celebration overlay, updated user XP, and "Best Answer" badge displayed.' }],
    [{ text: 'Booking schedule, duration, and session fee' }, { text: 'Verify tutor availability window, deduct student wallet balance, and record escrow transaction.' }, { text: 'A Pending session record, locked escrow hold, and booking alert sent to the tutor.' }],
    [{ text: 'Tutor decision (Accept or Decline)' }, { text: 'Atomically update session status; if declined, release escrow refund; if accepted, provision chat channel.' }, { text: 'In-app notification to student and unlocked one-on-one tutoring chat room.' }],
    [{ text: 'Session completion confirmation' }, { text: 'Deduct 15% platform fee, credit net earnings to tutor\'s wallet, and increment completed sessions count.' }, { text: 'Updated wallet balances, prompt for 5-star review, and tutor reputation update.' }],
    [{ text: 'Study notes file and subject tags' }, { text: 'Upload document to storage bucket, record metadata, and link to subject directory.' }, { text: 'Available study guide with instant download counter tracking.' }],
    [{ text: 'Tutor transcript and GPA application' }, { text: 'Store credentials in tutor_applications, notify admin, and hold pending review flag.' }, { text: 'Application listed on admin dashboard with verification action buttons.' }]
  ];
  bodyItems.push(table(cfRows, [2600, 3600, 3400]));
  bodyItems.push(p('The database maintains relational consistency through foreign keys and cascade rules across profiles, questions, tutoring sessions, and wallet transactions. Supabase Row Level Security (RLS) ensures students access only their private chat rooms and transactions, while platform triggers automatically maintain answer counts and rating averages.', { size: 21, spacingBefore: 80 }));

  // Section X: Gantt Chart
  bodyItems.push(heading1('X. Gantt Chart'));
  bodyItems.push(p('The project development spans eight weeks, organized across structured planning, design, backend implementation, client feature development, quality assurance, and capstone finalization phases.', { size: 21 }));

  const ganttRows = [
    [{ text: 'ID', bold: true }, { text: 'Phase', bold: true }, { text: 'Task', bold: true }, { text: 'Schedule', bold: true }, { text: 'Duration', bold: true }, { text: 'Depends on', bold: true }],
    [{ text: 'T1' }, { text: 'Planning' }, { text: 'Finalize project requirements, campus academic scope, and data models.' }, { text: 'Week 1' }, { text: '1 week' }, { text: 'None' }],
    [{ text: 'T2' }, { text: 'Design' }, { text: 'Design Figma screen wireframes, design tokens, and tactile UI components.' }, { text: 'Week 2' }, { text: '1 week' }, { text: 'T1' }],
    [{ text: 'T3' }, { text: 'Database' }, { text: 'Create PostgreSQL schema, tables, RLS security policies, and triggers.' }, { text: 'Week 2' }, { text: '1 week' }, { text: 'T1' }],
    [{ text: 'T4' }, { text: 'Development' }, { text: 'Build authentication, academic setup wizard, and native AppState layer.' }, { text: 'Week 3' }, { text: '1 week' }, { text: 'T2, T3' }],
    [{ text: 'T5' }, { text: 'Development' }, { text: 'Build Community Q&A Feed, anonymous asking, and subject filter chips.' }, { text: 'Week 4' }, { text: '1 week' }, { text: 'T4' }],
    [{ text: 'T6' }, { text: 'Development' }, { text: 'Build Tutor Directory, interactive booking sheet, and escrow wallet system.' }, { text: 'Week 5' }, { text: '1 week' }, { text: 'T4, T5' }],
    [{ text: 'T7' }, { text: 'Development' }, { text: 'Build 1-on-1 real-time tutoring chat, code block rendering, and notes hub.' }, { text: 'Week 6' }, { text: '1 week' }, { text: 'T6' }],
    [{ text: 'T8' }, { text: 'Testing' }, { text: 'Execute unit and widget test suites, verify RLS security, and test escrow edge cases.' }, { text: 'Week 7' }, { text: '1 week' }, { text: 'T6, T7' }],
    [{ text: 'T9' }, { text: 'Finalization' }, { text: 'Polish UI animations, complete user documentation, and prepare presentation.' }, { text: 'Week 8' }, { text: '1 week' }, { text: 'T8' }]
  ];
  bodyItems.push(table(ganttRows, [1000, 1600, 3600, 1200, 1100, 1100]));
  bodyItems.push(p('This schedule represents an agile working timeline. Tasks T2 and T3 run in parallel during Week 2 to accelerate development, while Week 7 allows buffer for bug resolution and test automation adjustments before final delivery.', { size: 21, spacingBefore: 80 }));

  // Section XI: Test Case
  bodyItems.push(heading1('XI. Test Case'));
  bodyItems.push(p('Testing evaluates whether students, tutors, and administrators can complete their core activities reliably and whether the system upholds data privacy, escrow integrity, and validation constraints.', { size: 21 }));

  const tcRows = [
    [{ text: 'ID', bold: true }, { text: 'Scenario', bold: true }, { text: 'Steps', bold: true }, { text: 'Expected results', bold: true }, { text: 'Actual results', bold: true }, { text: 'Status', bold: true }],
    [{ text: 'TC-01' }, { text: 'Student account registration' }, { text: 'Enter valid institutional email, strong password, and submit.' }, { text: 'Account created; verification email triggered; navigates to setup wizard.' }, { text: 'As expected' }, { text: 'Passed', bold: true, color: '10B981' }],
    [{ text: 'TC-02' }, { text: 'Weak password rejection' }, { text: 'Enter password with fewer than 6 characters or weak complexity.' }, { text: 'Password meter flags weak; submission blocked with inline guidance.' }, { text: 'As expected' }, { text: 'Passed', bold: true, color: '10B981' }],
    [{ text: 'TC-03' }, { text: 'Academic setup completion' }, { text: 'Select academic level, add three subject tags, and save profile.' }, { text: 'Setup marked complete; tags saved and applied to campus feed.' }, { text: 'As expected' }, { text: 'Passed', bold: true, color: '10B981' }],
    [{ text: 'TC-04' }, { text: 'Post public question' }, { text: 'Fill title, body, select subject "Computer Science", and submit.' }, { text: 'Question appears on feed under "Computer Science" with author name.' }, { text: 'As expected' }, { text: 'Passed', bold: true, color: '10B981' }],
    [{ text: 'TC-05' }, { text: 'Post anonymous question' }, { text: 'Toggle "Ask Anonymously", enter question details, and publish.' }, { text: 'Question displays on feed with author listed as "Anonymous Student".' }, { text: 'As expected' }, { text: 'Passed', bold: true, color: '10B981' }],
    [{ text: 'TC-06' }, { text: 'Subject feed filtering' }, { text: 'Tap "Mathematics" choice chip in campus feed.' }, { text: 'Feed refreshes to display only Mathematics questions; other items hidden.' }, { text: 'As expected' }, { text: 'Passed', bold: true, color: '10B981' }],
    [{ text: 'TC-07' }, { text: 'Mark Best Answer' }, { text: 'Question author taps "Mark as Best Answer" on a peer response.' }, { text: 'Best answer badge displays; +50 XP confetti animation triggers for both users.' }, { text: 'As expected' }, { text: 'Passed', bold: true, color: '10B981' }],
    [{ text: 'TC-08' }, { text: 'Unauthorized best answer marking' }, { text: 'Non-author user views thread and attempts to mark an answer.' }, { text: 'Action button is hidden or disabled; non-authors cannot mark best answer.' }, { text: 'As expected' }, { text: 'Passed', bold: true, color: '10B981' }],
    [{ text: 'TC-09' }, { text: 'Submit tutor booking with escrow' }, { text: 'Student with sufficient balance books a 1-hour session.' }, { text: 'Fee deducted to pending escrow; session status set to Pending.' }, { text: 'As expected' }, { text: 'Passed', bold: true, color: '10B981' }],
    [{ text: 'TC-10' }, { text: 'Insufficient balance booking' }, { text: 'Student with 0 balance attempts to book a paid tutoring session.' }, { text: 'System prevents booking and presents a wallet top-up modal.' }, { text: 'As expected' }, { text: 'Passed', bold: true, color: '10B981' }],
    [{ text: 'TC-11' }, { text: 'Tutor accepts booking' }, { text: 'Tutor opens pending request and selects "Accept Booking".' }, { text: 'Session status becomes Accepted; 1-on-1 chat room unlocks for both.' }, { text: 'As expected' }, { text: 'Passed', bold: true, color: '10B981' }],
    [{ text: 'TC-12' }, { text: 'Tutor declines booking' }, { text: 'Tutor opens pending request and selects "Decline Booking".' }, { text: 'Session status becomes Rejected; escrow fee is fully refunded to student.' }, { text: 'As expected' }, { text: 'Passed', bold: true, color: '10B981' }],
    [{ text: 'TC-13' }, { text: 'Code snippet rendering in chat' }, { text: 'User sends formatted code block surrounded by markdown backticks.' }, { text: 'Chat renders dark monospace container preserving indentation and syntax.' }, { text: 'As expected' }, { text: 'Passed', bold: true, color: '10B981' }],
    [{ text: 'TC-14' }, { text: 'Complete session and fee deduction' }, { text: 'Student confirms completed session on a ₱500 booking.' }, { text: '₱75 (15%) platform fee deducted; ₱425 credited to tutor wallet balance.' }, { text: 'As expected' }, { text: 'Passed', bold: true, color: '10B981' }],
    [{ text: 'TC-15' }, { text: 'Submit tutor review' }, { text: 'Student submits a 5-star rating and written review after completion.' }, { text: 'Tutor average rating updates; review appears on tutor public profile.' }, { text: 'As expected' }, { text: 'Passed', bold: true, color: '10B981' }],
    [{ text: 'TC-16' }, { text: 'Daily study streak increment' }, { text: 'User performs an academic action on consecutive calendar days.' }, { text: 'Streak flame increments by +1; habit preservation toast displays.' }, { text: 'As expected' }, { text: 'Passed', bold: true, color: '10B981' }],
    [{ text: 'TC-17' }, { text: 'Download study resource' }, { text: 'User taps "Download Notes" on a curated lecture guide.' }, { text: 'File opens or downloads; resource download counter increments by +1.' }, { text: 'As expected' }, { text: 'Passed', bold: true, color: '10B981' }],
    [{ text: 'TC-18' }, { text: 'Tutor verification submission' }, { text: 'Student uploads transcript PDF and GPA proof to verify tutor status.' }, { text: 'Application enters Pending state; badge remains unverified until review.' }, { text: 'As expected' }, { text: 'Passed', bold: true, color: '10B981' }],
    [{ text: 'TC-19' }, { text: 'Admin approves tutor application' }, { text: 'Administrator reviews credentials and taps "Approve Application".' }, { text: 'User record updated with is_verified: true; emerald badge displays on profile.' }, { text: 'As expected' }, { text: 'Passed', bold: true, color: '10B981' }],
    [{ text: 'TC-20' }, { text: 'Unauthorized admin panel access' }, { text: 'Standard student attempts navigating to /admin route.' }, { text: 'Route guard intercepts navigation and redirects to home feed with warning.' }, { text: 'As expected' }, { text: 'Passed', bold: true, color: '10B981' }]
  ];
  bodyItems.push(table(tcRows, [900, 1900, 2400, 2500, 1000, 900]));

  return `<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:body>
    ${bodyItems.join('\n')}
    <w:sectPr>
      <w:pgSz w:w="12240" w:h="15840"/>
      <w:pgMar w:top="1440" w:right="1440" w:bottom="1440" w:left="1440"/>
    </w:sectPr>
  </w:body>
</w:document>`;
}

function buildDocx() {
  const zip = new SimpleZip();
  zip.addFile('[Content_Types].xml', generateContentTypesXml());
  zip.addFile('_rels/.rels', generateRelsXml());
  zip.addFile('word/_rels/document.xml.rels', generateDocRelsXml());
  zip.addFile('word/styles.xml', generateStylesXml());
  zip.addFile('word/document.xml', generateDocumentXml());

  const docxBuffer = zip.toBuffer();

  const targetDocx = path.join(__dirname, '..', 'docs', 'Aqentra_Chapter_1_and_2_Documentation.docx');
  fs.writeFileSync(targetDocx, docxBuffer);

  const copies = [
    path.join(__dirname, '..', 'Aqentra_Chapter_1_and_2_Documentation.docx'),
    path.join(__dirname, '..', 'aqentra_documentation', 'Aqentra_Chapter_1_and_2_Documentation.docx')
  ];

  for (const c of copies) {
    fs.writeFileSync(c, docxBuffer);
  }

  console.log(`Successfully generated DOCX document: ${targetDocx} (${docxBuffer.length} bytes)`);
}

function buildHtml() {
  const mdContent = fs.readFileSync(path.join(__dirname, '..', 'docs', 'AQENTRA_DOCUMENTATION_CHAPTER_1_AND_2.md'), 'utf8');
  
  // Basic markdown to HTML converter for rendering
  let htmlBody = mdContent
    .replace(/^# (.*$)/gim, '<h1 class="main-title">$1</h1>')
    .replace(/^## (.*$)/gim, '<h2 class="section-title">$1</h2>')
    .replace(/^### (.*$)/gim, '<h3 class="sub-title">$1</h3>')
    .replace(/^---$/gim, '<hr/>')
    .replace(/\*\*(.*?)\*\*/gim, '<strong>$1</strong>')
    .replace(/\*(.*?)\*/gim, '<em>$1</em>')
    .replace(/`([^`]+)`/gim, '<code>$1</code>')
    .replace(/\[Insert screenshots: (.*?)\]/gim, '<div class="screenshot-placeholder">📸 <strong>Insert Screenshots:</strong> $1</div>');

  // Convert markdown tables
  const lines = htmlBody.split('\n');
  const processedLines = [];
  let inTable = false;
  let tableRows = [];

  for (let i = 0; i < lines.length; i++) {
    const line = lines[i].trim();
    if (line.startsWith('|') && line.endsWith('|')) {
      if (!inTable) {
        inTable = true;
        tableRows = [];
      }
      if (!line.includes('---')) {
        const cells = line.split('|').slice(1, -1).map(c => c.trim());
        tableRows.push(cells);
      }
    } else {
      if (inTable) {
        // flush table
        let tableHtml = '<div class="table-container"><table><thead><tr>';
        const headers = tableRows[0];
        headers.forEach(h => { tableHtml += `<th>${h}</th>`; });
        tableHtml += '</tr></thead><tbody>';
        for (let r = 1; r < tableRows.length; r++) {
          tableHtml += '<tr>';
          tableRows[r].forEach(c => {
            const isStatus = c === 'Passed' ? 'status-pass' : '';
            tableHtml += `<td class="${isStatus}">${c}</td>`;
          });
          tableHtml += '</tr>';
        }
        tableHtml += '</tbody></table></div>';
        processedLines.push(tableHtml);
        inTable = false;
        tableRows = [];
      }
      processedLines.push(line);
    }
  }

  if (inTable) {
    let tableHtml = '<div class="table-container"><table><thead><tr>';
    const headers = tableRows[0];
    headers.forEach(h => { tableHtml += `<th>${h}</th>`; });
    tableHtml += '</tr></thead><tbody>';
    for (let r = 1; r < tableRows.length; r++) {
      tableHtml += '<tr>';
      tableRows[r].forEach(c => {
        const isStatus = c === 'Passed' ? 'status-pass' : '';
        tableHtml += `<td class="${isStatus}">${c}</td>`;
      });
      tableHtml += '</tr>';
    }
    tableHtml += '</tbody></table></div>';
    processedLines.push(tableHtml);
  }

  const finalHtml = `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <title>Aqentra — Chapter 1 & 2 Documentation</title>
  <style>
    @import url('https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=JetBrains+Mono:wght@400;500&display=swap');
    
    @page {
      size: A4;
      margin: 20mm;
    }
    
    body {
      font-family: 'Inter', -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
      line-height: 1.65;
      color: #0F172A;
      max-width: 900px;
      margin: 0 auto;
      padding: 40px 24px;
      background-color: #FFFFFF;
    }
    
    .main-title {
      font-size: 26pt;
      font-weight: 800;
      color: #5865F2;
      border-bottom: 3px solid #5865F2;
      padding-bottom: 12px;
      margin-top: 36px;
      margin-bottom: 24px;
    }
    
    .section-title {
      font-size: 18pt;
      font-weight: 700;
      color: #0F172A;
      margin-top: 32px;
      margin-bottom: 14px;
      border-bottom: 1px solid #E2E8F0;
      padding-bottom: 6px;
    }
    
    .sub-title {
      font-size: 14pt;
      font-weight: 600;
      color: #334155;
      margin-top: 22px;
      margin-bottom: 10px;
    }
    
    p {
      margin-bottom: 14px;
      font-size: 11pt;
      color: #334155;
      text-align: justify;
    }
    
    ul, ol {
      margin-bottom: 16px;
      padding-left: 24px;
    }
    
    li {
      margin-bottom: 8px;
      font-size: 11pt;
      color: #334155;
    }
    
    code {
      font-family: 'JetBrains Mono', monospace;
      font-size: 9.5pt;
      background: #F1F5F9;
      padding: 2px 6px;
      border-radius: 4px;
      color: #5865F2;
    }
    
    .table-container {
      width: 100%;
      overflow-x: auto;
      margin: 20px 0;
    }
    
    table {
      width: 100%;
      border-collapse: collapse;
      font-size: 10pt;
      margin: 12px 0 24px 0;
    }
    
    th, td {
      border: 1px solid #CBD5E1;
      padding: 10px 14px;
      text-align: left;
      vertical-align: top;
    }
    
    th {
      background-color: #0F172A;
      color: #FFFFFF;
      font-weight: 600;
    }
    
    tr:nth-child(even) td {
      background-color: #F8FAFC;
    }
    
    .status-pass {
      color: #10B981;
      font-weight: 700;
    }
    
    .screenshot-placeholder {
      background: #F8FAFC;
      border: 1.5px dashed #5865F2;
      border-radius: 8px;
      padding: 12px 16px;
      margin: 12px 0 20px 0;
      font-size: 10pt;
      color: #5865F2;
    }
    
    hr {
      border: none;
      border-top: 2px solid #E2E8F0;
      margin: 36px 0;
    }
  </style>
</head>
<body>
  ${processedLines.join('\n')}
</body>
</html>`;

  const targetHtml = path.join(__dirname, '..', 'docs', 'Aqentra_Chapter_1_and_2_Documentation.html');
  fs.writeFileSync(targetHtml, finalHtml);
  console.log(`Successfully generated HTML document: ${targetHtml}`);
}

buildDocx();
buildHtml();
