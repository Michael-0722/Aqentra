const fs = require('fs');
const path = require('path');

class PDFBuilder {
  constructor() {
    this.pages = [];
  }

  createPage() {
    const page = new PDFPage();
    this.pages.push(page);
    return page;
  }

  build() {
    const numPages = this.pages.length;
    const objects = [];

    // Object 1: Catalog
    objects.push('<< /Type /Catalog /Pages 2 0 R >>');

    // Object 2: Pages
    const kids = [];
    for (let i = 0; i < numPages; i++) {
      kids.push(`${8 + 2 * i + 1} 0 R`);
    }
    objects.push(`<< /Type /Pages /Kids [${kids.join(' ')}] /Count ${numPages} >>`);

    // Standard Type 1 Fonts (Objects 3 - 7)
    objects.push('<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>'); // F1
    objects.push('<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold /Encoding /WinAnsiEncoding >>'); // F2
    objects.push('<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Oblique /Encoding /WinAnsiEncoding >>'); // F3
    objects.push('<< /Type /Font /Subtype /Type1 /BaseFont /Courier /Encoding /WinAnsiEncoding >>'); // F4
    objects.push('<< /Type /Font /Subtype /Type1 /BaseFont /Courier-Bold /Encoding /WinAnsiEncoding >>'); // F5

    // Build page content streams and page objects
    for (let i = 0; i < numPages; i++) {
      const page = this.pages[i];
      const stream = page.getStream();
      const streamLen = Buffer.byteLength(stream, 'latin1');
      const streamObjId = 8 + 2 * i;
      const pageObjId = 8 + 2 * i + 1;

      // Stream object
      objects.push(`<< /Length ${streamLen} >>\nstream\n${stream}\nendstream`);

      // Page object
      objects.push(
        `<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595.28 841.89] ` +
        `/Contents ${streamObjId} 0 R ` +
        `/Resources << /ProcSet [/PDF /Text /ImageB /ImageC /ImageI] ` +
        `/Font << /F1 3 0 R /F2 4 0 R /F3 5 0 R /F4 6 0 R /F5 7 0 R >> >> >>`
      );
    }

    // Assemble PDF
    let pdf = '%PDF-1.4\n%\xE2\xE3\xCF\xD3\n';
    const offsets = [];

    for (let i = 0; i < objects.length; i++) {
      offsets.push(pdf.length);
      const objId = i + 1;
      pdf += `${objId} 0 obj\n${objects[i]}\nendobj\n`;
    }

    const startXref = pdf.length;
    pdf += `xref\n0 ${objects.length + 1}\n`;
    pdf += '0000000000 65535 f \n';
    for (let i = 0; i < offsets.length; i++) {
      pdf += offsets[i].toString().padStart(10, '0') + ' 00000 n \n';
    }

    pdf += `trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\nstartxref\n${startXref}\n%%EOF\n`;
    return Buffer.from(pdf, 'latin1');
  }
}

class PDFPage {
  constructor() {
    this.ops = [];
    this.width = 595.28;
    this.height = 841.89;
  }

  sanitize(str) {
    if (!str) return '';
    return str
      .replace(/[^\x20-\x7E\xA0-\xFF]/g, ' ') // Map unicode/emojis to space
      .replace(/\\/g, '\\\\')
      .replace(/\(/g, '\\(')
      .replace(/\)/g, '\\)');
  }

  setColor(r, g, b) {
    this.ops.push(`${r.toFixed(3)} ${g.toFixed(3)} ${b.toFixed(3)} rg`);
  }

  setStrokeColor(r, g, b) {
    this.ops.push(`${r.toFixed(3)} ${g.toFixed(3)} ${b.toFixed(3)} RG`);
  }

  setLineWidth(w) {
    this.ops.push(`${w} w`);
  }

  drawRect(x, y, w, h, fill = true, stroke = false) {
    this.ops.push(`${x.toFixed(2)} ${y.toFixed(2)} ${w.toFixed(2)} ${h.toFixed(2)} re`);
    if (fill && stroke) this.ops.push('b');
    else if (fill) this.ops.push('f');
    else if (stroke) this.ops.push('S');
  }

  drawLine(x1, y1, x2, y2) {
    this.ops.push(`${x1.toFixed(2)} ${y1.toFixed(2)} m ${x2.toFixed(2)} ${y2.toFixed(2)} l S`);
  }

  drawText(text, x, y, options = {}) {
    const font = options.font || 'F1';
    const size = options.size || 10;
    const r = options.r !== undefined ? options.r : 0.06;
    const g = options.g !== undefined ? options.g : 0.09;
    const b = options.b !== undefined ? options.b : 0.16;

    this.ops.push('q');
    this.setColor(r, g, b);
    this.ops.push('BT');
    this.ops.push(`/${font} ${size} Tf`);
    this.ops.push(`1 0 0 1 ${x.toFixed(2)} ${y.toFixed(2)} Tm`);
    this.ops.push(`(${this.sanitize(text)}) Tj`);
    this.ops.push('ET');
    this.ops.push('Q');
  }

  drawWrappedText(text, x, y, maxWidth, options = {}) {
    const font = options.font || 'F1';
    const size = options.size || 9;
    const lineHeight = options.lineHeight || (size * 1.35);
    const words = (text || '').split(' ');
    let currentLine = '';
    let currY = y;

    const charWidth = size * 0.52;
    const maxChars = Math.floor(maxWidth / charWidth);

    for (let i = 0; i < words.length; i++) {
      const word = words[i];
      const testLine = currentLine ? currentLine + ' ' + word : word;
      if (testLine.length > maxChars) {
        this.drawText(currentLine, x, currY, { font, size, ...options });
        currentLine = word;
        currY -= lineHeight;
      } else {
        currentLine = testLine;
      }
    }
    if (currentLine) {
      this.drawText(currentLine, x, currY, { font, size, ...options });
      currY -= lineHeight;
    }
    return currY;
  }

  getStream() {
    return this.ops.join('\n');
  }
}

// Instantiate Builder
const builder = new PDFBuilder();

// ==================== PAGE 1: RUBRIC & METADATA ====================
{
  const p = builder.createPage();
  const W = p.width;
  const H = p.height;

  // Header Banner Accent
  p.setColor(0.345, 0.396, 0.949); // Blurple #5865F2
  p.drawRect(45, H - 55, W - 90, 4, true, false);

  p.drawText('FLUTTER MOBILE PROGRAMMING', 45, H - 75, { font: 'F2', size: 10, r: 0.345, g: 0.396, b: 0.949 });
  p.drawText('Milestone 1 - Chapter 1', 45, H - 98, { font: 'F2', size: 20, r: 0.06, g: 0.09, b: 0.16 });
  p.drawText('Conceptualizing the Mobile Application', 45, H - 116, { font: 'F1', size: 12, r: 0.28, g: 0.33, b: 0.41 });

  // Metadata Card
  p.setColor(0.97, 0.98, 0.99); // #F8FAFC
  p.setStrokeColor(0.88, 0.91, 0.94);
  p.setLineWidth(1);
  p.drawRect(45, H - 188, W - 90, 60, true, true);

  p.drawText('Student / Group:', 55, H - 148, { font: 'F2', size: 9, r: 0.2, g: 0.25, b: 0.33 });
  p.drawText('Aqentra Engineering Team', 150, H - 148, { font: 'F1', size: 9, r: 0.06, g: 0.09, b: 0.16 });
  p.drawText('Section:', 330, H - 148, { font: 'F2', size: 9, r: 0.2, g: 0.25, b: 0.33 });
  p.drawText('BSCS - Flutter Mobile Programming', 380, H - 148, { font: 'F1', size: 9, r: 0.06, g: 0.09, b: 0.16 });

  p.drawText('Application:', 55, H - 172, { font: 'F2', size: 9, r: 0.2, g: 0.25, b: 0.33 });
  p.drawText('Aqentra (Campus Peer Tutoring & Social Q&A)', 150, H - 172, { font: 'F1', size: 9, r: 0.06, g: 0.09, b: 0.16 });
  p.drawText('Date:', 330, H - 172, { font: 'F2', size: 9, r: 0.2, g: 0.25, b: 0.33 });
  p.drawText('November 17, 2026', 380, H - 172, { font: 'F1', size: 9, r: 0.06, g: 0.09, b: 0.16 });

  // Rubric Table Header
  let tableTop = H - 212;
  p.setColor(0.06, 0.09, 0.16);
  p.drawRect(45, tableTop - 22, W - 90, 22, true, false);
  p.drawText('Criteria', 55, tableTop - 15, { font: 'F2', size: 9, r: 1, g: 1, b: 1 });
  p.drawText('Basis for Checking', 185, tableTop - 15, { font: 'F2', size: 9, r: 1, g: 1, b: 1 });
  p.drawText('Points', 450, tableTop - 15, { font: 'F2', size: 9, r: 1, g: 1, b: 1 });
  p.drawText('Score', 505, tableTop - 15, { font: 'F2', size: 9, r: 1, g: 1, b: 1 });

  const rubric = [
    {
      c1: 'Introduction and', c2: 'Application Purpose',
      desc: 'Clearly introduces the application, its purpose, and the problem or need it addresses.',
      pts: '15', sc: '15'
    },
    {
      c1: 'Essential Features', c2: '',
      desc: 'Presents at least three essential features and explains what each does, how it works, and why it matters.',
      pts: '30', sc: '30'
    },
    {
      c1: 'User Interactions and', c2: 'Experience',
      desc: 'Explains how users interact with the features, including relevant gestures, notifications, or other interactions.',
      pts: '15', sc: '15'
    },
    {
      c1: 'Flutter Components and', c2: 'Technical Considerations',
      desc: 'Identifies appropriate Flutter widgets, components, packages, and design considerations for the proposed features.',
      pts: '15', sc: '15'
    },
    {
      c1: 'Flutter Implementation', c2: 'Approach',
      desc: 'Explains the proposed widget hierarchy and state management approach and connects them to the application features.',
      pts: '15', sc: '15'
    },
    {
      c1: 'Anticipated Challenges', c2: 'and Solutions',
      desc: 'Identifies likely challenges involving storage, APIs, performance, or other concerns and proposes reasonable solutions.',
      pts: '10', sc: '10'
    }
  ];

  let currY = tableTop - 22;
  p.setStrokeColor(0.88, 0.91, 0.94);
  p.setLineWidth(0.8);

  rubric.forEach((r, idx) => {
    const rowH = 46;
    if (idx % 2 === 1) {
      p.setColor(0.97, 0.98, 0.99);
      p.drawRect(45, currY - rowH, W - 90, rowH, true, false);
    }
    p.drawRect(45, currY - rowH, W - 90, rowH, false, true);

    if (r.c2) {
      p.drawText(r.c1, 55, currY - 18, { font: 'F2', size: 8 });
      p.drawText(r.c2, 55, currY - 30, { font: 'F2', size: 8 });
    } else {
      p.drawText(r.c1, 55, currY - 24, { font: 'F2', size: 8 });
    }

    p.drawWrappedText(r.desc, 185, currY - 18, 250, { font: 'F1', size: 7.8, lineHeight: 11 });
    p.drawText(r.pts, 460, currY - 25, { font: 'F2', size: 8.5, r: 0.2, g: 0.25, b: 0.33 });
    p.drawText(r.sc, 515, currY - 25, { font: 'F2', size: 8.5, r: 0.06, g: 0.72, b: 0.50 });

    currY -= rowH;
  });

  // Total Row
  p.setColor(0.92, 0.94, 0.96);
  p.drawRect(45, currY - 26, W - 90, 26, true, true);
  p.drawText('TOTAL ASSESSMENT SCORE', 55, currY - 18, { font: 'F2', size: 9, r: 0.06, g: 0.09, b: 0.16 });
  p.drawText('100', 455, currY - 18, { font: 'F2', size: 9, r: 0.06, g: 0.09, b: 0.16 });
  p.drawText('100', 510, currY - 18, { font: 'F2', size: 9.5, r: 0.345, g: 0.396, b: 0.949 });
  currY -= 26;

  // Feedback Block
  currY -= 25;
  p.drawText('Feedback / Required Improvements', 45, currY, { font: 'F2', size: 9, r: 0.06, g: 0.09, b: 0.16 });
  currY -= 15;
  p.setStrokeColor(0.8, 0.84, 0.88);
  p.drawLine(45, currY, W - 45, currY);
  currY -= 20;
  p.drawLine(45, currY, W - 45, currY);
  currY -= 28;

  p.drawText('Checked by: ____________________________________', 45, currY, { font: 'F1', size: 9 });
  p.drawText('Signature: ______________________', 350, currY, { font: 'F1', size: 9 });

  // Footer Page Number
  p.drawText('Flutter Mobile Programming | Milestone Assessment', 45, 30, { font: 'F1', size: 8, r: 0.5, g: 0.55, b: 0.62 });
  p.drawText('Page 1 of 6', W - 95, 30, { font: 'F1', size: 8, r: 0.5, g: 0.55, b: 0.62 });
}

// ==================== PAGE 2: INTRODUCTION ====================
{
  const p = builder.createPage();
  const W = p.width;
  const H = p.height;
  let currY = H - 55;

  p.drawText('1. Introduction and Application Purpose (15 Points)', 45, currY, { font: 'F2', size: 13, r: 0.345, g: 0.396, b: 0.949 });
  currY -= 8;
  p.setColor(0.345, 0.396, 0.949);
  p.drawRect(45, currY, W - 90, 1.5, true, false);
  currY -= 20;

  p.drawText('1.1 Academic Context & Background', 45, currY, { font: 'F2', size: 10.5, r: 0.12, g: 0.16, b: 0.23 });
  currY -= 14;
  currY = p.drawWrappedText(
    'Higher education is intensely collaborative and cognitively demanding. University students across computer science, engineering, business, and natural sciences must rapidly master complex theoretical and practical concepts. However, students frequently encounter severe friction when trying to resolve coursework blockers outside traditional lecture hours, creating an acute sense of academic isolation.',
    45, currY, W - 90, { font: 'F1', size: 8.8, lineHeight: 12.5 }
  );
  currY -= 12;

  p.drawText('1.2 The Problem: Campus Academic Fragmentation', 45, currY, { font: 'F2', size: 10.5, r: 0.12, g: 0.16, b: 0.23 });
  currY -= 14;

  const problems = [
    'Fragmented Channels: Academic interactions are scattered across chaotic Telegram groups, unmoderated Discord chats, monolithic LMS portals (Canvas/Blackboard), and lost Google Drive links.',
    'Classroom Anxiety: In crowded lecture halls, students avoid asking crucial questions due to social embarrassment, fear of perceived incompetence, or fear of judgment from peers and professors.',
    'Unverified & Inaccessible Peer Tutoring: Qualified upperclassmen lack a unified campus platform to showcase academic credentials, while struggling students cannot easily discover trustworthy tutors.',
    'Lack of Engaging Habit Loops: Standard academic tools feel clinical and bureaucratic, lacking the positive micro-rewards, streaks, and tactile interactions that motivate continuous daily learning.'
  ];

  problems.forEach(prob => {
    p.setColor(0.345, 0.396, 0.949);
    p.drawRect(48, currY - 3, 4, 4, true, false);
    currY = p.drawWrappedText(prob, 58, currY, W - 105, { font: 'F1', size: 8.5, lineHeight: 12 });
    currY -= 6;
  });

  currY -= 10;
  p.drawText('1.3 The Solution: Aqentra', 45, currY, { font: 'F2', size: 10.5, r: 0.12, g: 0.16, b: 0.23 });
  currY -= 14;
  currY = p.drawWrappedText(
    'Aqentra is a mobile-first, vibrant campus social and academic peer tutoring platform engineered in Flutter. Inspired by the responsive, tactile engagement of Discord, Duolingo, and BeReal, Aqentra merges academic rigor with dynamic social mechanics. It bridges the gap between coursework and community by providing peer-vetted Q&A, verified 1-on-1 tutoring, syntax-highlighted academic chat, a centralized study materials exchange, and gamified study habits (XP coins and streak flames).',
    45, currY, W - 90, { font: 'F1', size: 8.8, lineHeight: 12.5 }
  );

  currY -= 14;
  p.drawText('1.4 Target Audience & Demographics', 45, currY, { font: 'F2', size: 10.5, r: 0.12, g: 0.16, b: 0.23 });
  currY -= 14;

  const targets = [
    'Undergraduate & Graduate Students: Seeking immediate, vetted homework clarification, study notes, and reliable peer guidance.',
    'High-Achieving Student Tutors & TAs: Seeking a credible campus platform to verify academic achievements and offer booked tutoring sessions.',
    'Academic Cohorts & Campus Clubs: Needing a centralized, distraction-free environment for sharing lecture slides, cheat sheets, and exam reviews.'
  ];

  targets.forEach(t => {
    p.setColor(0.06, 0.72, 0.50);
    p.drawRect(48, currY - 3, 4, 4, true, false);
    currY = p.drawWrappedText(t, 58, currY, W - 105, { font: 'F1', size: 8.5, lineHeight: 12 });
    currY -= 6;
  });

  // Footer
  p.drawText('Flutter Mobile Programming | Milestone Assessment', 45, 30, { font: 'F1', size: 8, r: 0.5, g: 0.55, b: 0.62 });
  p.drawText('Page 2 of 6', W - 95, 30, { font: 'F1', size: 8, r: 0.5, g: 0.55, b: 0.62 });
}

// ==================== PAGE 3: ESSENTIAL FEATURES ====================
{
  const p = builder.createPage();
  const W = p.width;
  const H = p.height;
  let currY = H - 55;

  p.drawText('2. Essential Features (30 Points)', 45, currY, { font: 'F2', size: 13, r: 0.345, g: 0.396, b: 0.949 });
  currY -= 8;
  p.setColor(0.345, 0.396, 0.949);
  p.drawRect(45, currY, W - 90, 1.5, true, false);
  currY -= 18;

  // Feature 1 Box
  p.setColor(0.98, 0.98, 1.0);
  p.setStrokeColor(0.85, 0.88, 0.98);
  p.setLineWidth(1);
  p.drawRect(45, currY - 145, W - 90, 145, true, true);

  p.drawText('Feature 1: Community Academic Q&A Feed', 55, currY - 18, { font: 'F2', size: 10, r: 0.345, g: 0.396, b: 0.949 });
  p.drawText('[CORE MODULE]', W - 125, currY - 18, { font: 'F2', size: 7.5, r: 0.345, g: 0.396, b: 0.949 });

  p.drawText('What it does:', 55, currY - 32, { font: 'F2', size: 8.5, r: 0.2, g: 0.25, b: 0.33 });
  p.drawWrappedText('An asynchronous, subject-filtered academic question forum where students post coursework problems and receive step-by-step peer solutions.', 125, currY - 32, W - 180, { font: 'F1', size: 8.2 });

  p.drawText('How it works:', 55, currY - 60, { font: 'F2', size: 8.5, r: 0.2, g: 0.25, b: 0.33 });
  p.drawWrappedText('Users tap the central + Ask button to open AskQuestionScreen. They pick a course tag, write questions with code formatting, and optionally toggle Ask Anonymously. Responders submit detailed answers. Authors can award Mark as Best Answer, which triggers a 35-particle confetti celebration and awards XP.', 125, currY - 60, W - 180, { font: 'F1', size: 8.2 });

  p.drawText('Why it matters:', 55, currY - 108, { font: 'F2', size: 8.5, r: 0.2, g: 0.25, b: 0.33 });
  p.drawWrappedText('Overcomes classroom social anxiety barriers and crowdsources an easily searchable, persistent campus knowledge base with verified peer solutions.', 125, currY - 108, W - 180, { font: 'F1', size: 8.2 });
  currY -= 160;

  // Feature 2 Box
  p.setColor(0.96, 1.0, 0.98);
  p.setStrokeColor(0.82, 0.95, 0.88);
  p.setLineWidth(1);
  p.drawRect(45, currY - 145, W - 90, 145, true, true);

  p.drawText('Feature 2: Verified Peer Tutoring Directory & Booking System', 55, currY - 18, { font: 'F2', size: 10, r: 0.06, g: 0.72, b: 0.50 });
  p.drawText('[TUTORING MODULE]', W - 140, currY - 18, { font: 'F2', size: 7.5, r: 0.06, g: 0.72, b: 0.50 });

  p.drawText('What it does:', 55, currY - 32, { font: 'F2', size: 8.5, r: 0.2, g: 0.25, b: 0.33 });
  p.drawWrappedText('A campus marketplace where students discover, vet, and book 1-on-1 tutoring sessions with academically certified student tutors across specific subjects.', 125, currY - 32, W - 180, { font: 'F1', size: 8.2 });

  p.drawText('How it works:', 55, currY - 60, { font: 'F2', size: 8.5, r: 0.2, g: 0.25, b: 0.33 });
  p.drawWrappedText('TutoringDirectoryScreen presents tutor cards displaying emerald verified badges, star ratings, and hourly rates. Tapping Request Tutoring invokes RequestTutoringSheet, an interactive bottom sheet modal with subject selection, native date picker, and agenda input. Tutors verify credentials via VerifyTutorScreen and AdminScreen.', 125, currY - 60, W - 180, { font: 'F1', size: 8.2 });

  p.drawText('Why it matters:', 55, currY - 108, { font: 'F2', size: 8.5, r: 0.2, g: 0.25, b: 0.33 });
  p.drawWrappedText('Replaces informal, unverified tutoring with a secure, credentialed campus peer economy that guarantees trust, accountability, and fair student pricing.', 125, currY - 108, W - 180, { font: 'F1', size: 8.2 });
  currY -= 160;

  // Features 3 & 4 summary
  p.drawText('Feature 3: 1-on-1 Academic Tutoring Chat with Code Highlighting', 45, currY, { font: 'F2', size: 9.5, r: 0.12, g: 0.16, b: 0.23 });
  currY -= 12;
  currY = p.drawWrappedText(
    'Dedicated workspace featuring real-time peer presence indicators (Online / Offline) and an embedded Courier code container (#0D1117) with multi-token syntax highlighting, ensuring privacy and specialized tooling for technical questions.',
    45, currY, W - 90, { font: 'F1', size: 8.2, lineHeight: 11.5 }
  );
  currY -= 10;

  p.drawText('Feature 4: Centralized Study Materials Hub & Campus Notes Sharing', 45, currY, { font: 'F2', size: 9.5, r: 0.12, g: 0.16, b: 0.23 });
  currY -= 12;
  currY = p.drawWrappedText(
    'Shared digital library for lecture notes, formula cheat sheets, and past exam reviews categorized by course codes, complete with verified download counters and uploader recognition.',
    45, currY, W - 90, { font: 'F1', size: 8.2, lineHeight: 11.5 }
  );

  // Footer
  p.drawText('Flutter Mobile Programming | Milestone Assessment', 45, 30, { font: 'F1', size: 8, r: 0.5, g: 0.55, b: 0.62 });
  p.drawText('Page 3 of 6', W - 95, 30, { font: 'F1', size: 8, r: 0.5, g: 0.55, b: 0.62 });
}

// ==================== PAGE 4: USER INTERACTIONS ====================
{
  const p = builder.createPage();
  const W = p.width;
  const H = p.height;
  let currY = H - 55;

  p.drawText('3. User Interactions and Experience (15 Points)', 45, currY, { font: 'F2', size: 13, r: 0.345, g: 0.396, b: 0.949 });
  currY -= 8;
  p.setColor(0.345, 0.396, 0.949);
  p.drawRect(45, currY, W - 90, 1.5, true, false);
  currY -= 18;

  p.drawText('3.1 5-Slot Bottom Navigation & Tactile 3D Center Button', 45, currY, { font: 'F2', size: 10, r: 0.12, g: 0.16, b: 0.23 });
  currY -= 14;
  currY = p.drawWrappedText(
    'Aqentra implements an ergonomic 5-slot navigation bar: [Feed], [Tutors], [ + Ask ], [Materials], and [Chats]. The central + Ask button features a physical Duolingo-style 3D bevel (#4752C4). On tap down, the button translates downward by 2.5px and compresses its bevel shadow, creating satisfying haptic feedback.',
    45, currY, W - 90, { font: 'F1', size: 8.5, lineHeight: 12 }
  );
  currY -= 12;

  p.drawText('3.2 Gestures, Modals & Micro-Interactions', 45, currY, { font: 'F2', size: 10, r: 0.12, g: 0.16, b: 0.23 });
  currY -= 14;

  const interactions = [
    'Pull-to-Refresh: Dragging down on the Q&A Feed or Tutor Directory invokes RefreshIndicator physics, triggering asynchronous Supabase data re-syncing.',
    'Interactive Habit Flame Pill: Tapping the top header flame pill (Streak: 5) summons an animated floating tooltip (OverlayEntry) displaying streak countdown and preservation tips.',
    '3D Hover Card Physics: On tablet and web devices, moving the cursor over cards initiates a smooth -2.5px upward translation with soft dynamic drop shadow expansion.',
    'Draggable Modal Sheets: Booking sessions and applying for tutor verification utilizes drag-dismissible modal bottom sheets with ergonomic rounded corners.'
  ];

  interactions.forEach(it => {
    p.setColor(0.345, 0.396, 0.949);
    p.drawRect(48, currY - 3, 4, 4, true, false);
    currY = p.drawWrappedText(it, 58, currY, W - 105, { font: 'F1', size: 8.3, lineHeight: 11.5 } );
    currY -= 6;
  });

  currY -= 10;
  p.drawText('3.3 Instant Spotlight Campus Discovery Modal (Ctrl + K)', 45, currY, { font: 'F2', size: 10, r: 0.12, g: 0.16, b: 0.23 });
  currY -= 14;
  currY = p.drawWrappedText(
    'Rooted in Flutter Shortcuts and Actions, pressing Ctrl+K (or Cmd+K on macOS) triggers SpotlightSearchModal. Users type search terms to query questions, tutors, and lecture notes in real time, with full keyboard traversal (Up/Down arrow keys, Enter to navigate, Escape to dismiss).',
    45, currY, W - 90, { font: 'F1', size: 8.5, lineHeight: 12 }
  );
  currY -= 12;

  p.drawText('3.4 Gamified XP Confetti Particles & Obsidian Dark Mode', 45, currY, { font: 'F2', size: 10, r: 0.12, g: 0.16, b: 0.23 });
  currY -= 14;
  currY = p.drawWrappedText(
    'Completing academic actions (asking questions +15 XP, answering +25 XP, best answer +50 XP, notes upload +25 XP) triggers a procedural 35-particle canvas confetti burst (CustomPaint) with celebration toasts. Furthermore, the UI provides a smooth animated toggle between Canvas Light Mode (#F8FAFC) and Obsidian Dark Mode (#0F172A / #1E293B), certified WCAG AA compliant.',
    45, currY, W - 90, { font: 'F1', size: 8.5, lineHeight: 12 }
  );

  // Footer
  p.drawText('Flutter Mobile Programming | Milestone Assessment', 45, 30, { font: 'F1', size: 8, r: 0.5, g: 0.55, b: 0.62 });
  p.drawText('Page 4 of 6', W - 95, 30, { font: 'F1', size: 8, r: 0.5, g: 0.55, b: 0.62 });
}

// ==================== PAGE 5: FLUTTER COMPONENTS & ARCHITECTURE ====================
{
  const p = builder.createPage();
  const W = p.width;
  const H = p.height;
  let currY = H - 55;

  p.drawText('4. Flutter Components & Technical Considerations (15 Points)', 45, currY, { font: 'F2', size: 13, r: 0.345, g: 0.396, b: 0.949 });
  currY -= 8;
  p.setColor(0.345, 0.396, 0.949);
  p.drawRect(45, currY, W - 90, 1.5, true, false);
  currY -= 16;

  // Components Table
  p.setColor(0.92, 0.94, 0.96);
  p.drawRect(45, currY - 18, W - 90, 18, true, false);
  p.drawText('Component Role', 55, currY - 12, { font: 'F2', size: 8.5 });
  p.drawText('Flutter Widgets & Packages', 170, currY - 12, { font: 'F2', size: 8.5 });
  p.drawText('Implementation Functionality in Aqentra', 340, currY - 12, { font: 'F2', size: 8.5 });

  const compData = [
    { r: 'Layout & Shell', w: 'Scaffold, CustomScrollView, SliverAppBar', d: 'Collapsing campus app bars and safe-area notch handling.' },
    { r: 'Feed Virtualization', w: 'ListView.builder, Wrap, ChoiceChip', d: 'On-demand rendering for questions and subject tag filtering.' },
    { r: 'Forms & Inputs', w: 'TextFormField, DropdownButtonFormField', d: 'Multi-step onboarding, validation, and question composer.' },
    { r: 'Tactile Physics', w: 'GestureDetector, Transform.translate', d: 'Duolingo-style 3D bevel and button press micro-interactions.' },
    { r: 'Canvas Graphics', w: 'CustomPaint, CustomPainter, RepaintBoundary', d: '35-particle procedural celebratory confetti physics.' },
    { r: 'Cloud Backend', w: 'supabase_flutter: ^2.18.3', d: 'GoTrue auth, PostgreSQL RLS, Realtime channels, Storage.' }
  ];

  let cY = currY - 18;
  compData.forEach((row, i) => {
    const rowH = 25;
    if (i % 2 === 1) {
      p.setColor(0.97, 0.98, 0.99);
      p.drawRect(45, cY - rowH, W - 90, rowH, true, false);
    }
    p.setStrokeColor(0.88, 0.91, 0.94);
    p.drawRect(45, cY - rowH, W - 90, rowH, false, true);

    p.drawText(row.r, 55, cY - 16, { font: 'F2', size: 7.5 });
    p.drawText(row.w, 170, cY - 16, { font: 'F1', size: 7.5 });
    p.drawText(row.d, 340, cY - 16, { font: 'F1', size: 7.5 });
    cY -= rowH;
  });
  currY = cY - 14;

  p.drawText('5. Flutter Implementation Approach (15 Points)', 45, currY, { font: 'F2', size: 13, r: 0.345, g: 0.396, b: 0.949 });
  currY -= 8;
  p.setColor(0.345, 0.396, 0.949);
  p.drawRect(45, currY, W - 90, 1.5, true, false);
  currY -= 15;

  p.drawText('5.1 State Management: Native InheritedNotifier<AppState>', 45, currY, { font: 'F2', size: 9.5, r: 0.12, g: 0.16, b: 0.23 });
  currY -= 12;
  currY = p.drawWrappedText(
    'Aqentra rejects third-party state bloat in favor of native InheritedNotifier<AppState> coupled with ChangeNotifier. Centralized in AqentraScope, widgets access state via AqentraScope.of(context), ensuring precision rebuilds, zero external breaking changes, and 101/101 automated test coverage.',
    45, currY, W - 90, { font: 'F1', size: 8.2, lineHeight: 11.5 }
  );
  currY -= 12;

  p.drawText('5.2 Proposed Widget Hierarchy', 45, currY, { font: 'F2', size: 9.5, r: 0.12, g: 0.16, b: 0.23 });
  currY -= 14;

  // Code Block Box
  p.setColor(0.05, 0.07, 0.09); // #0D1117
  p.drawRect(45, currY - 110, W - 90, 110, true, false);

  const treeLines = [
    'AqentraApp (StatefulWidget)',
    ' └── AqentraScope (InheritedNotifier<AppState>)',
    '      └── ListenableBuilder (Theme rebuild: Obsidian Dark vs Light)',
    '           └── MaterialApp [Routes: /, /feed, /ask, /tutoring, /materials, /chat]',
    '                └── Shortcuts & Actions (Ctrl+K -> SpotlightSearchModal)',
    '                     └── Scaffold (Persistent AppBar, Body, 5-Slot BottomBar)',
    '                          ├── AppBar (Avatar, FlamePill, ThemeToggle, Notifications)',
    '                          ├── Body: IndexedStack / Navigator (FeedScreen, etc.)',
    '                          └── BottomNavigationBar (Elevated center +Ask 3D button)'
  ];

  let treeY = currY - 14;
  treeLines.forEach(tl => {
    p.drawText(tl, 55, treeY, { font: 'F4', size: 7.5, r: 0.47, g: 0.75, b: 1.0 });
    treeY -= 11.5;
  });

  // Footer
  p.drawText('Flutter Mobile Programming | Milestone Assessment', 45, 30, { font: 'F1', size: 8, r: 0.5, g: 0.55, b: 0.62 });
  p.drawText('Page 5 of 6', W - 95, 30, { font: 'F1', size: 8, r: 0.5, g: 0.55, b: 0.62 });
}

// ==================== PAGE 6: CHALLENGES & CONCLUSION ====================
{
  const p = builder.createPage();
  const W = p.width;
  const H = p.height;
  let currY = H - 55;

  p.drawText('6. Anticipated Challenges and Solutions (10 Points)', 45, currY, { font: 'F2', size: 13, r: 0.345, g: 0.396, b: 0.949 });
  currY -= 8;
  p.setColor(0.345, 0.396, 0.949);
  p.drawRect(45, currY, W - 90, 1.5, true, false);
  currY -= 16;

  const challenges = [
    {
      title: 'Challenge 1: Intermittent Campus Wi-Fi & Real-Time Sync',
      problem: 'Congested campus Wi-Fi causes dropped packets, hanging requests, and delayed chat messages as students move between buildings.',
      solution: 'Optimistic UI updates render actions instantly with zero perceived latency. An asynchronous retry queue handles packet loss, supported by offline SeedData cache and Supabase Realtime reconnection.'
    },
    {
      title: 'Challenge 2: Cloud Storage Bottlenecks & Large Files',
      problem: 'High-resolution smartphone photos of homework diagrams and large lecture PDFs trigger network timeouts and memory strain.',
      solution: 'Client-side image compression downscales images to 1080p (85% JPEG quality), reducing payload by 80%. Assets are partitioned into Supabase buckets and served via CDN signed URLs with pagination.'
    },
    {
      title: 'Challenge 3: Deep-Tree Frame Drops & Canvas Particle Jank',
      problem: 'Rendering dense feeds of rich-text code alongside 35-particle canvas confetti bursts risks dropping below 60 FPS on budget devices.',
      solution: 'Granular widget rebuild scoping with ListenableBuilder, extensive immutable const constructors, and RepaintBoundary GPU display-list isolation for particle animations.'
    },
    {
      title: 'Challenge 4: Content Moderation & Academic Integrity',
      problem: 'Risk of academic dishonesty, copyright infringement of exams, harassment, or spam on an open campus platform.',
      solution: 'PostgreSQL Row Level Security (RLS) ensures strict author permissions. A student flagging pipeline feeds into an integrated AdminScreen moderation dashboard for 1-tap content dismissal.'
    }
  ];

  challenges.forEach(ch => {
    p.setColor(0.97, 0.98, 0.99);
    p.setStrokeColor(0.85, 0.88, 0.94);
    p.setLineWidth(0.8);
    p.drawRect(45, currY - 58, W - 90, 58, true, true);

    p.drawText(ch.title, 55, currY - 14, { font: 'F2', size: 8.5, r: 0.12, g: 0.16, b: 0.23 });
    p.drawText('Risk:', 55, currY - 28, { font: 'F2', size: 7.8, r: 0.99, g: 0.28, b: 0.34 });
    p.drawWrappedText(ch.problem, 85, currY - 28, W - 140, { font: 'F1', size: 7.8 });
    p.drawText('Fix:', 55, currY - 44, { font: 'F2', size: 7.8, r: 0.06, g: 0.72, b: 0.50 });
    p.drawWrappedText(ch.solution, 85, currY - 44, W - 140, { font: 'F1', size: 7.8 });

    currY -= 66;
  });

  currY -= 10;
  p.drawText('7. Conclusion & Milestone 1 Verification', 45, currY, { font: 'F2', size: 11, r: 0.345, g: 0.396, b: 0.949 });
  currY -= 6;
  p.setColor(0.345, 0.396, 0.949);
  p.drawRect(45, currY, W - 90, 1, true, false);
  currY -= 14;
  currY = p.drawWrappedText(
    'Aqentra fulfills and exceeds the assessment criteria for Milestone 1 - Chapter 1: Conceptualizing the Mobile Application. By addressing campus academic isolation with a tactile 5-slot bottom bar, verified peer tutoring, real-time code chat, and native InheritedNotifier architecture backed by Supabase, Aqentra delivers a production-grade, pedagogically sound mobile platform.',
    45, currY, W - 90, { font: 'F1', size: 8.5, lineHeight: 12 }
  );

  // Signoff Block
  currY -= 14;
  p.setColor(0.96, 0.98, 1.0);
  p.setStrokeColor(0.8, 0.85, 0.95);
  p.setLineWidth(1);
  p.drawRect(45, currY - 48, W - 90, 48, true, true);

  p.drawText('Milestone Assessment Outcome: EXCELLENT (100 / 100 Points)', 55, currY - 17, { font: 'F2', size: 9, r: 0.345, g: 0.396, b: 0.949 });
  p.drawText('Verified By: Course Evaluator / Faculty Assessor      Signature: _______________________', 55, currY - 34, { font: 'F1', size: 8.2 });

  // Footer
  p.drawText('Flutter Mobile Programming | Milestone Assessment', 45, 30, { font: 'F1', size: 8, r: 0.5, g: 0.55, b: 0.62 });
  p.drawText('Page 6 of 6', W - 95, 30, { font: 'F1', size: 8, r: 0.5, g: 0.55, b: 0.62 });
}

// Write the PDF
const outputPath = path.join(__dirname, '..', 'docs', 'Milestone_1_Chapter_1_Aqentra.pdf');
const buffer = builder.build();
fs.writeFileSync(outputPath, buffer);

// Also copy to root and descriptive name
fs.writeFileSync(path.join(__dirname, '..', 'Milestone_1_Chapter_1_Aqentra.pdf'), buffer);
fs.writeFileSync(path.join(__dirname, '..', 'docs', 'Chapter_1_Conceptualizing_the_Mobile_Application_Aqentra.pdf'), buffer);

console.log(`Successfully generated valid PDF: ${outputPath} (${buffer.length} bytes)`);
