import 'package:material_ui/material_ui.dart';
import '../models/note_model.dart';
import '../services/storage_service.dart';
import '../widgets/note_card.dart';
import 'note_editor_screen.dart';

enum SortOption {
  dateModifiedDesc,
  dateCreatedDesc,
  titleAsc,
}

class HomeScreen extends StatefulWidget {
  final List<Note>? initialNotes;

  const HomeScreen({super.key, this.initialNotes});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final StorageService _storageService = StorageService();

  late List<Note> _allNotes;
  late bool _isLoading;

  String _searchQuery = '';
  String _selectedCategory = 'All';
  bool _showFavoritesOnly = false;
  bool _isGridView = false;
  SortOption _sortOption = SortOption.dateModifiedDesc;

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.initialNotes != null) {
      _allNotes = List<Note>.from(widget.initialNotes!);
      _isLoading = false;
    } else {
      _allNotes = [];
      _isLoading = true;
      _loadNotes();
    }

    _searchController.addListener(() {
      final nextQuery = _searchController.text.trim().toLowerCase();
      if (nextQuery != _searchQuery) {
        setState(() => _searchQuery = nextQuery);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadNotes() async {
    setState(() => _isLoading = true);
    final notes = await _storageService.loadNotes();
    if (mounted) {
      setState(() {
        _allNotes = notes;
        _isLoading = false;
      });
    }
  }

  Future<void> _saveNotes() async {
    await _storageService.saveNotes(_allNotes);
  }

  void _addOrUpdateNote(Note note) {
    setState(() {
      final index = _allNotes.indexWhere((n) => n.id == note.id);
      if (index >= 0) {
        _allNotes[index] = note;
      } else {
        _allNotes.insert(0, note);
      }
    });
    _saveNotes();
  }

  void _deleteNote(Note note) {
    final deletedIndex = _allNotes.indexWhere((n) => n.id == note.id);
    if (deletedIndex == -1) return;

    setState(() {
      _allNotes.removeAt(deletedIndex);
    });
    _saveNotes();

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Text('Deleted "${note.title.isEmpty ? 'Untitled note' : note.title}"'),
        action: SnackBarAction(
          label: 'UNDO',
          textColor: Colors.amberAccent,
          onPressed: () {
            if (!mounted) return;
            setState(() {
              final safeIndex = deletedIndex.clamp(0, _allNotes.length);
              _allNotes.insert(safeIndex, note);
            });
            _saveNotes();
          },
        ),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _togglePin(Note note) {
    final updated = note.copyWith(
      isPinned: !note.isPinned,
      updatedAt: DateTime.now(),
    );
    _addOrUpdateNote(updated);
  }

  void _toggleFavorite(Note note) {
    final updated = note.copyWith(
      isFavorite: !note.isFavorite,
      updatedAt: DateTime.now(),
    );
    _addOrUpdateNote(updated);
  }

  Future<void> _openNoteEditor([Note? note]) async {
    final result = await Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 280),
        reverseTransitionDuration: const Duration(milliseconds: 240),
        pageBuilder: (_, animation, secondaryAnimation) =>
            NoteEditorScreen(note: note),
        transitionsBuilder: (_, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.06),
              end: Offset.zero,
            ).animate(curved),
            child: FadeTransition(
              opacity: curved,
              child: child,
            ),
          );
        },
      ),
    );

    if (result == 'DELETE' && note != null) {
      _deleteNote(note);
    } else if (result is Note) {
      _addOrUpdateNote(result);
    }
  }

  List<Note> _getFilteredAndSortedNotes() {
    List<Note> list = List.from(_allNotes);

    // Search query filter
    if (_searchQuery.isNotEmpty) {
      list = list.where((note) {
        final title = note.title.toLowerCase();
        final content = note.content.toLowerCase();
        final category = note.category.toLowerCase();
        return title.contains(_searchQuery) ||
            content.contains(_searchQuery) ||
            category.contains(_searchQuery);
      }).toList();
    }

    // Category filter
    if (_selectedCategory != 'All') {
      list = list.where((note) => note.category == _selectedCategory).toList();
    }

    // Favorites filter
    if (_showFavoritesOnly) {
      list = list.where((note) => note.isFavorite).toList();
    }

    // Sort
    list.sort((a, b) {
      // Pinned notes always come first
      if (a.isPinned && !b.isPinned) return -1;
      if (!a.isPinned && b.isPinned) return 1;

      switch (_sortOption) {
        case SortOption.dateModifiedDesc:
          return b.updatedAt.compareTo(a.updatedAt);
        case SortOption.dateCreatedDesc:
          return b.createdAt.compareTo(a.createdAt);
        case SortOption.titleAsc:
          return a.title.toLowerCase().compareTo(b.title.toLowerCase());
      }
    });

    return list;
  }

  void _showStatsDialog() {
    final total = _allNotes.length;
    final pinned = _allNotes.where((n) => n.isPinned).length;
    final favorites = _allNotes.where((n) => n.isFavorite).length;
    final totalWords = _allNotes.fold<int>(0, (sum, n) {
      final words = n.content.trim().isEmpty
          ? 0
          : n.content.trim().split(RegExp(r'\s+')).length;
      return sum + words;
    });

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.analytics_rounded, color: Colors.deepPurple),
            SizedBox(width: 8),
            Text('Notepad Overview'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildStatRow('Total Notes', '$total', Icons.note_alt_rounded),
            _buildStatRow('Pinned Notes', '$pinned', Icons.push_pin_rounded),
            _buildStatRow('Favorite Notes', '$favorites', Icons.star_rounded),
            _buildStatRow('Total Words Written', '$totalWords', Icons.text_snippet_rounded),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey.shade600),
          const SizedBox(width: 12),
          Text(label, style: const TextStyle(fontSize: 14)),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  void _confirmClearAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Clear All Notes?'),
        content: const Text(
          'This will delete all notes in Perfect Notepad. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete All'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() {
        _allNotes.clear();
      });
      _saveNotes();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All notes cleared')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredNotes = _getFilteredAndSortedNotes();
    final pinnedNotes = filteredNotes.where((n) => n.isPinned).toList();
    final otherNotes = filteredNotes.where((n) => !n.isPinned).toList();

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                'assets/icon/app_icon.png',
                width: 34,
                height: 34,
                cacheWidth: 128,
                cacheHeight: 128,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF8B5CF6), Color(0xFF3B82F6)],
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.edit_note_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'Perfect Notepad',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
        actions: [
          // Grid / List View Toggle
          IconButton(
            icon: Icon(
              _isGridView ? Icons.view_agenda_outlined : Icons.grid_view_rounded,
            ),
            tooltip: _isGridView ? 'List View' : 'Grid View',
            onPressed: () => setState(() => _isGridView = !_isGridView),
          ),
          // Sort & Overflow Menu
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            onSelected: (value) {
              if (value == 'stats') {
                _showStatsDialog();
              } else if (value == 'clear_all') {
                _confirmClearAll();
              } else if (value == 'sort_modified') {
                setState(() => _sortOption = SortOption.dateModifiedDesc);
              } else if (value == 'sort_created') {
                setState(() => _sortOption = SortOption.dateCreatedDesc);
              } else if (value == 'sort_title') {
                setState(() => _sortOption = SortOption.titleAsc);
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'sort_modified',
                child: Row(
                  children: [
                    Icon(Icons.update_rounded, size: 18),
                    SizedBox(width: 8),
                    Text('Sort: Recently Modified'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'sort_created',
                child: Row(
                  children: [
                    Icon(Icons.calendar_today_rounded, size: 18),
                    SizedBox(width: 8),
                    Text('Sort: Date Created'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'sort_title',
                child: Row(
                  children: [
                    Icon(Icons.sort_by_alpha_rounded, size: 18),
                    SizedBox(width: 8),
                    Text('Sort: Title (A-Z)'),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'stats',
                child: Row(
                  children: [
                    Icon(Icons.insights_rounded, size: 18),
                    SizedBox(width: 8),
                    Text('Notepad Stats'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'clear_all',
                child: Row(
                  children: [
                    Icon(Icons.delete_forever_rounded, size: 18, color: Colors.redAccent),
                    SizedBox(width: 8),
                    Text('Clear All Notes', style: TextStyle(color: Colors.redAccent)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Real-time Search Box
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search notes by title, text, or tag...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () => _searchController.clear(),
                            )
                          : null,
                      filled: true,
                      fillColor: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest
                          .withAlpha(120),
                      contentPadding: const EdgeInsets.symmetric(vertical: 0),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),

                // Category & Favorite Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Row(
                    children: [
                      // Favorite Filter Pill
                      FilterChip(
                        avatar: Icon(
                          _showFavoritesOnly
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: 16,
                          color: _showFavoritesOnly
                              ? Colors.amber.shade700
                              : null,
                        ),
                        label: const Text('Favorites'),
                        selected: _showFavoritesOnly,
                        onSelected: (selected) {
                          setState(() => _showFavoritesOnly = selected);
                        },
                      ),
                      const SizedBox(width: 8),
                      // Category Chips
                      ...Note.categories.map((cat) {
                        final isSelected = _selectedCategory == cat;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(cat),
                            selected: isSelected,
                            onSelected: (selected) {
                              if (selected) {
                                setState(() => _selectedCategory = cat);
                              }
                            },
                          ),
                        );
                      }),
                    ],
                  ),
                ),

                const SizedBox(height: 6),

                // Smoothly Animated Notes List / Grid
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: filteredNotes.isEmpty
                        ? _buildEmptyState()
                        : _buildNotesView(pinnedNotes, otherNotes),
                  ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openNoteEditor(),
        elevation: 4,
        icon: const Icon(Icons.add_rounded, size: 24),
        label: const Text(
          'New Note',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final isSearching = _searchQuery.isNotEmpty ||
        _selectedCategory != 'All' ||
        _showFavoritesOnly;

    return Center(
      key: const ValueKey('empty_state'),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withAlpha(20),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isSearching
                    ? Icons.search_off_rounded
                    : Icons.note_add_rounded,
                size: 64,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              isSearching ? 'No Matching Notes' : 'No Notes Yet',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isSearching
                  ? 'Try adjusting your search terms or filter chips.'
                  : 'Start capturing your thoughts, to-do lists, and ideas.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 20),
            if (isSearching)
              OutlinedButton.icon(
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Clear Filters'),
                onPressed: () {
                  setState(() {
                    _searchController.clear();
                    _selectedCategory = 'All';
                    _showFavoritesOnly = false;
                  });
                },
              )
            else
              FilledButton.icon(
                icon: const Icon(Icons.add_rounded),
                label: const Text('Create First Note'),
                onPressed: () => _openNoteEditor(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotesView(List<Note> pinnedNotes, List<Note> otherNotes) {
    if (_isGridView) {
      return GridView.builder(
        key: const ValueKey('grid_view'),
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 0.86,
        ),
        itemCount: pinnedNotes.length + otherNotes.length,
        itemBuilder: (context, index) {
          final note = index < pinnedNotes.length
              ? pinnedNotes[index]
              : otherNotes[index - pinnedNotes.length];

          return NoteCard(
            note: note,
            isGrid: true,
            onTap: () => _openNoteEditor(note),
            onPinToggle: () => _togglePin(note),
            onFavoriteToggle: () => _toggleFavorite(note),
            onDelete: () => _deleteNote(note),
          );
        },
      );
    }

    return ListView(
      key: const ValueKey('list_view'),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 88, top: 4),
      children: [
        if (pinnedNotes.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                Icon(
                  Icons.push_pin_rounded,
                  size: 16,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  'PINNED (${pinnedNotes.length})',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ],
            ),
          ),
          ...pinnedNotes.map((note) => NoteCard(
                note: note,
                onTap: () => _openNoteEditor(note),
                onPinToggle: () => _togglePin(note),
                onFavoriteToggle: () => _toggleFavorite(note),
                onDelete: () => _deleteNote(note),
              )),
          if (otherNotes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Text(
                'OTHERS (${otherNotes.length})',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                  color: Colors.grey.shade600,
                ),
              ),
            ),
        ],
        ...otherNotes.map((note) => NoteCard(
              note: note,
              onTap: () => _openNoteEditor(note),
              onPinToggle: () => _togglePin(note),
              onFavoriteToggle: () => _toggleFavorite(note),
              onDelete: () => _deleteNote(note),
            )),
      ],
    );
  }
}
