import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/note_model.dart';

class StorageService {
  static const String _storageKey = 'perfect_notepad_notes_v1';
  static const String _firstLaunchKey = 'perfect_notepad_first_launch';

  Future<List<Note>> loadNotes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final bool isFirstLaunch = prefs.getBool(_firstLaunchKey) ?? true;

      if (isFirstLaunch) {
        final initialNotes = _getInitialNotes();
        await saveNotes(initialNotes);
        await prefs.setBool(_firstLaunchKey, false);
        return initialNotes;
      }

      final String? notesJson = prefs.getString(_storageKey);
      if (notesJson == null || notesJson.isEmpty) {
        return [];
      }

      final dynamic decoded = json.decode(notesJson);
      if (decoded is! List) {
        return [];
      }

      final List<Note> loaded = [];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          loaded.add(Note.fromMap(item));
        } else if (item is Map) {
          loaded.add(Note.fromMap(Map<String, dynamic>.from(item)));
        }
      }
      return loaded;
    } catch (e) {
      return [];
    }
  }

  Future<bool> saveNotes(List<Note> notes) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String encoded = json.encode(notes.map((n) => n.toMap()).toList());
      return await prefs.setString(_storageKey, encoded);
    } catch (e) {
      return false;
    }
  }

  List<Note> _getInitialNotes() {
    final now = DateTime.now();
    return [
      Note(
        id: 'welcome-1',
        title: 'Welcome to Perfect Notepad! 📝',
        content:
            'Welcome! Here are some powerful features you can try:\n\n'
            '• Tap any note to edit or read it\n'
            '• Tap the pin icon to keep important notes on top\n'
            '• Choose from custom pastel colors for organization\n'
            '• Filter notes by category chips (Personal, Work, Ideas, etc.)\n'
            '• Use the quick formatting bar for checklists [ ], bullet points •, and timestamps\n'
            '• Swipe or tap delete with instant UNDO recovery',
        createdAt: now.subtract(const Duration(minutes: 5)),
        updatedAt: now.subtract(const Duration(minutes: 5)),
        isPinned: true,
        isFavorite: true,
        colorValue: 0xFFFFF9C4, // Soft Yellow
        category: 'Ideas',
      ),
      Note(
        id: 'welcome-2',
        title: 'Weekly Goals & Checklist ✅',
        content:
            '[x] Complete project roadmap\n'
            '[ ] Review new Flutter UI components\n'
            '[ ] Team sync on Wednesday at 2:00 PM\n'
            '[ ] Brainstorm creative note themes\n'
            '[ ] 30 minutes reading',
        createdAt: now.subtract(const Duration(hours: 2)),
        updatedAt: now.subtract(const Duration(hours: 2)),
        isPinned: false,
        isFavorite: true,
        colorValue: 0xFFC8E6C9, // Mint Green
        category: 'Tasks',
      ),
      Note(
        id: 'welcome-3',
        title: 'Design Inspiration & Color Ideas 🎨',
        content:
            'Minimalist aesthetic with soft pastel tones:\n'
            '1. Modern typography with clean line height\n'
            '2. Fluid staggered card transitions\n'
            '3. Instant real-time search with zero lag',
        createdAt: now.subtract(const Duration(days: 1)),
        updatedAt: now.subtract(const Duration(days: 1)),
        isPinned: false,
        isFavorite: false,
        colorValue: 0xFFBBDEFB, // Sky Blue
        category: 'Work',
      ),
    ];
  }
}
