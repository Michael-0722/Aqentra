import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aqentra/core/constants/academic_catalog.dart';
import 'package:aqentra/core/widgets/searchable_subject_picker.dart';

void main() {
  group('SearchableSubjectPicker & AcademicCatalog custom subject tests', () {
    test('AcademicCatalog helpers merge and deduplicate custom subjects cleanly', () {
      expect(AcademicCatalog.isPresetSubject('Computer Science'), isTrue);
      expect(AcademicCatalog.isPresetSubject('computer science'), isTrue);
      expect(AcademicCatalog.isPresetSubject('Calculus 2'), isFalse);

      expect(
        AcademicCatalog.collegeForSubject('Thermodynamics'),
        equals('College of Engineering Education (CEE)'),
      );
      expect(AcademicCatalog.collegeForSubject('Calculus 2'), isNull);

      final custom = AcademicCatalog.extractCustomSubjects([
        'Calculus 2',
        'calculus 2',
        'Computer Science',
        '  ',
        'CE 212',
      ]);
      expect(custom, equals(['Calculus 2', 'CE 212']));
    });

    testWidgets('Filters presets live and allows adding a custom subject', (WidgetTester tester) async {
      final selected = <String>['Computer Science'];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return SingleChildScrollView(
                  child: SearchableSubjectPicker(
                    selectedSubjects: selected,
                    onToggleSubject: (subj) {
                      setState(() {
                        if (selected.contains(subj)) {
                          selected.remove(subj);
                        } else {
                          selected.add(subj);
                        }
                      });
                    },
                  ),
                );
              },
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('subject_picker_search_field')), findsOneWidget);
      expect(find.text('1 selected'), findsOneWidget);
      expect(find.byKey(const Key('add_custom_subject_button')), findsNothing);

      // Search for a preset subject in a college
      await tester.enterText(
        find.byKey(const Key('subject_picker_search_field')),
        'Pharmacology',
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: find.byType(Wrap), matching: find.text('Pharmacology')),
        findsOneWidget,
      );
      expect(find.text('Financial Accounting'), findsNothing);
      // Pharmacology is an exact preset match, so "+ Add" custom banner stays hidden.
      expect(find.byKey(const Key('add_custom_subject_button')), findsNothing);

      // Type a custom subject not in the catalog
      await tester.enterText(
        find.byKey(const Key('subject_picker_search_field')),
        'Calculus 2',
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('add_custom_subject_button')), findsOneWidget);
      expect(find.text('+ Add "Calculus 2" as custom subject'), findsOneWidget);

      await tester.tap(find.byKey(const Key('add_custom_subject_button')));
      await tester.pumpAndSettle();

      expect(selected, containsAll(['Computer Science', 'Calculus 2']));
      expect(find.text('2 selected'), findsOneWidget);
      expect(find.text('Custom Subjects'), findsOneWidget);
    });

    testWidgets('Ask / Feed Browse modal returns selected custom subject', (WidgetTester tester) async {
      String? pickedResult;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  pickedResult = await SubjectPickerSheet.show(context);
                },
                child: const Text('Open Sheet'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('subject_picker_search_field')),
        'Quantum Computing 401',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('add_custom_subject_button')));
      await tester.pumpAndSettle();

      expect(pickedResult, equals('Quantum Computing 401'));
    });
  });
}
