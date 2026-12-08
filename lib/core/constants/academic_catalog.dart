/// Catalog of University of Mindanao (UM) colleges, degree programs, and tutoring subjects.
class AcademicCatalog {
  AcademicCatalog._();

  static const List<String> academicLevels = [
    '1st Year',
    '2nd Year',
    '3rd Year',
    '4th Year',
    'Graduate / Law',
  ];

  /// Official UM Colleges mapped to their core tutoring subjects (not degree programs).
  static const Map<String, List<String>> collegeCategories = {
    'College of Computing Education (CCE)': [
      'Computer Science',
      'Data Structures & Algorithms',
      'Object-Oriented Programming',
      'Database Management',
      'Web & Mobile Development',
      'Discrete Mathematics',
    ],
    'College of Engineering Education (CEE)': [
      'Engineering',
      'Engineering Calculus',
      'Thermodynamics',
      'Statics & Dynamics',
      'Circuits & Electronics',
      'Differential Equations',
    ],
    'College of Accounting Education (CAE)': [
      'Financial Accounting',
      'Cost Accounting',
      'Taxation',
      'Auditing',
      'Business Law',
    ],
    'College of Business Administration Education (CBAE)': [
      'Economics',
      'Microeconomics',
      'Macroeconomics',
      'Financial Management',
      'Marketing Principles',
      'Business Statistics',
    ],
    'College of Arts and Sciences Education (CASE)': [
      'Mathematics',
      'Calculus',
      'Physics',
      'Chemistry',
      'Biology',
      'Psychology',
      'Purposive Communication',
      'Literature & Writing',
      'History',
    ],
    'College of Health Sciences Education (CHSE)': [
      'Anatomy & Physiology',
      'Pharmacology',
      'Microbiology',
      'Pathophysiology',
      'Biochemistry',
    ],
    'College of Architecture & Fine Arts (CAFAE)': [
      'Architectural Design',
      'Visual Graphics',
      'History of Architecture',
    ],
    'College of Criminal Justice Education (CCJE)': [
      'Criminal Law',
      'Forensic Science',
      'Law Enforcement Administration',
    ],
    'College of Hospitality Education (CHE)': [
      'Food & Beverage Service',
      'Tourism & Travel Operations',
      'Hospitality Accounting',
    ],
    'College of Teacher Education (CTE)': [
      'Child & Adolescent Development',
      'Assessment of Learning',
      'Curriculum Development',
    ],
    'College of Legal Education (CLE)': [
      'Constitutional Law',
      'Obligations & Contracts',
      'Criminal Procedure',
    ],
  };

  static List<String> get colleges => collegeCategories.keys.toList(growable: false);

  /// Short college codes for compact filter pills (e.g. 'CCE', 'CEE').
  static const Map<String, String> collegeShortNames = {
    'College of Computing Education (CCE)': 'CCE • Computing',
    'College of Engineering Education (CEE)': 'CEE • Engineering',
    'College of Accounting Education (CAE)': 'CAE • Accounting',
    'College of Business Administration Education (CBAE)': 'CBAE • Business',
    'College of Arts and Sciences Education (CASE)': 'CASE • Arts & Sci',
    'College of Health Sciences Education (CHSE)': 'CHSE • Health',
    'College of Architecture & Fine Arts (CAFAE)': 'CAFAE • Arch & Arts',
    'College of Criminal Justice Education (CCJE)': 'CCJE • Crim Justice',
    'College of Hospitality Education (CHE)': 'CHE • Hospitality',
    'College of Teacher Education (CTE)': 'CTE • Education',
    'College of Legal Education (CLE)': 'CLE • Law',
  };

  static final List<String> subjects = collegeCategories.values
      .expand((list) => list)
      .toSet()
      .toList(growable: false);

  /// Returns whether [subject] is an official preset in [subjects].
  static bool isPresetSubject(String subject) {
    final normalized = subject.trim().toLowerCase();
    return subjects.any((s) => s.toLowerCase() == normalized);
  }

  /// Returns the parent UM college name for a preset [subject], or null if custom.
  static String? collegeForSubject(String subject) {
    final normalized = subject.trim().toLowerCase();
    for (final entry in collegeCategories.entries) {
      if (entry.value.any((s) => s.toLowerCase() == normalized)) {
        return entry.key;
      }
    }
    return null;
  }

  /// Returns unique custom subjects from [candidates] that are not presets,
  /// preserving insertion order, case-insensitively deduplicated.
  static List<String> extractCustomSubjects(Iterable<String> candidates) {
    final result = <String>[];
    final seenLower = subjects.map((s) => s.toLowerCase()).toSet();
    for (final raw in candidates) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) continue;
      final lower = trimmed.toLowerCase();
      if (seenLower.add(lower)) {
        result.add(trimmed);
      }
    }
    return result;
  }

  /// Combines official preset [subjects] with any non-empty custom [extraSubjects]
  /// (placing custom subjects after presets unless [customFirst] is true).
  static List<String> mergeWithCustomSubjects(
    Iterable<String> extraSubjects, {
    bool customFirst = false,
  }) {
    final custom = extractCustomSubjects(extraSubjects);
    return customFirst ? [...custom, ...subjects] : [...subjects, ...custom];
  }

  static const Map<String, String> subjectIcons = {
    'Computer Science': '💻',
    'Data Structures & Algorithms': '🧩',
    'Object-Oriented Programming': '🧱',
    'Database Management': '🗄️',
    'Web & Mobile Development': '📱',
    'Discrete Mathematics': '🔢',
    'Engineering': '⚙️',
    'Engineering Calculus': '📐',
    'Thermodynamics': '🔥',
    'Statics & Dynamics': '🏗️',
    'Circuits & Electronics': '🔌',
    'Differential Equations': '📈',
    'Financial Accounting': '📊',
    'Cost Accounting': '🧾',
    'Taxation': '📑',
    'Auditing': '🔍',
    'Business Law': '⚖️',
    'Economics': '📈',
    'Microeconomics': '📉',
    'Macroeconomics': '🌐',
    'Financial Management': '💼',
    'Marketing Principles': '📣',
    'Business Statistics': '📊',
    'Mathematics': '📐',
    'Calculus': '∫',
    'Physics': '⚡',
    'Chemistry': '🧪',
    'Biology': '🧬',
    'Psychology': '🧠',
    'Purposive Communication': '🎙️',
    'Literature & Writing': '✍️',
    'History': '🏛️',
    'Anatomy & Physiology': '🫀',
    'Pharmacology': '💊',
    'Microbiology': '🔬',
    'Pathophysiology': '🩺',
    'Biochemistry': '🧪',
    'Architectural Design': '📐',
    'Visual Graphics': '🎨',
    'History of Architecture': '🏛️',
    'Criminal Law': '⚖️',
    'Forensic Science': '🔬',
    'Law Enforcement Administration': '🛡️',
    'Food & Beverage Service': '🍽️',
    'Tourism & Travel Operations': '✈️',
    'Hospitality Accounting': '🏨',
    'Child & Adolescent Development': '🧸',
    'Assessment of Learning': '📝',
    'Curriculum Development': '📚',
    'Constitutional Law': '📜',
    'Obligations & Contracts': '🤝',
    'Criminal Procedure': '⚖️',
  };
}
