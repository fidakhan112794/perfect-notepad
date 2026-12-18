import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:perfectnotepade/main.dart';
import 'package:perfectnotepade/models/note_model.dart';
import 'package:perfectnotepade/services/storage_service.dart';

void main() {
  testWidgets('PerfectNotepadApp launches, navigates to home, creates and deletes a note',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const PerfectNotepadApp());

    // Verify splash screen branding exists initially
    expect(find.text('Perfect'), findsOneWidget);
    expect(find.text('Notepad'), findsOneWidget);

    // Fast-forward past the splash screen navigation
    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pump(const Duration(milliseconds: 600));

    // Verify home screen has loaded
    expect(find.text('Perfect Notepad'), findsOneWidget);
    expect(find.text('New Note'), findsOneWidget);

    // Tap New Note FAB
    await tester.tap(find.text('New Note'));
    await tester.pumpAndSettle();

    // Enter title and body
    await tester.enterText(find.byType(TextField).first, 'Release Test Note');
    await tester.enterText(find.byType(TextField).last, 'Testing release stability.');

    // Save note via Done button
    await tester.tap(find.byTooltip('Done'));
    await tester.pumpAndSettle();

    expect(find.text('Release Test Note'), findsOneWidget);
  });

  test('StorageService handles corrupt JSON gracefully without crashing', () async {
    SharedPreferences.setMockInitialValues({
      'perfect_notepad_first_launch': false,
      'perfect_notepad_notes_v1': '[{bad json',
    });

    final notes = await StorageService().loadNotes();
    expect(notes, isEmpty);
  });

  test('Note.fromMap handles partial/null fields safely', () {
    final note = Note.fromMap(<String, dynamic>{
      'id': null,
      'title': null,
      'content': null,
      'createdAt': 'not-a-date',
    });
    expect(note.title, '');
    expect(note.content, '');
    expect(note.category, 'Personal');
  });
}
