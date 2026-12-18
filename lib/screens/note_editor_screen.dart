import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../models/note_model.dart';
import '../widgets/color_palette.dart';

class NoteEditorScreen extends StatefulWidget {
  final Note? note;

  const NoteEditorScreen({super.key, this.note});

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;
  late final FocusNode _contentFocusNode;
  late final ValueNotifier<({int words, int chars})> _statsNotifier;

  late int _selectedColor;
  late String _selectedCategory;
  late bool _isPinned;
  late bool _isFavorite;
  bool _showColorPicker = false;
  bool _isPopping = false;

  @override
  void initState() {
    super.initState();
    final initialNote = widget.note;

    _titleController = TextEditingController(text: initialNote?.title ?? '');
    _contentController = TextEditingController(text: initialNote?.content ?? '');
    _contentFocusNode = FocusNode();

    _selectedColor = initialNote?.colorValue ?? Note.noteColors.first;
    _selectedCategory = initialNote?.category ?? Note.categories[1]; // 'Personal'
    _isPinned = initialNote?.isPinned ?? false;
    _isFavorite = initialNote?.isFavorite ?? false;

    _statsNotifier = ValueNotifier(_computeStats(_contentController.text));
    _contentController.addListener(_updateStats);
  }

  @override
  void dispose() {
    _contentController.removeListener(_updateStats);
    _titleController.dispose();
    _contentController.dispose();
    _contentFocusNode.dispose();
    _statsNotifier.dispose();
    super.dispose();
  }

  ({int words, int chars}) _computeStats(String raw) {
    final text = raw.trim();
    final chars = text.length;
    final words = text.isEmpty
        ? 0
        : text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
    return (words: words, chars: chars);
  }

  void _updateStats() {
    _statsNotifier.value = _computeStats(_contentController.text);
  }

  String _readingTime(int wordCount) {
    if (wordCount == 0) return '0 min';
    final minutes = (wordCount / 200).ceil();
    return '$minutes min read';
  }

  void _insertFormatting(String prefix) {
    final text = _contentController.text;
    final selection = _contentController.selection;

    if (selection.isValid && selection.start >= 0) {
      final newText = text.replaceRange(selection.start, selection.end, prefix);
      _contentController.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(
          offset: selection.start + prefix.length,
        ),
      );
    } else {
      _contentController.text = text.isEmpty ? prefix : '$text\n$prefix';
    }
    _contentFocusNode.requestFocus();
  }

  void _insertTimestamp() {
    final now = DateTime.now();
    final formatted = DateFormat('EEE, MMM d, y • h:mm a').format(now);
    _insertFormatting('[$formatted]\n');
  }

  void _copyAllToClipboard() {
    final fullText = '${_titleController.text}\n\n${_contentController.text}'.trim();
    if (fullText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Note is empty')),
      );
      return;
    }
    Clipboard.setData(ClipboardData(text: fullText));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Note copied to clipboard! 📋'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _shareNote() {
    final fullText = '${_titleController.text}\n\n${_contentController.text}'.trim();
    if (fullText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cannot share an empty note')),
      );
      return;
    }
    Clipboard.setData(ClipboardData(text: fullText));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Note copied! Ready to paste into any chat or app.'),
        duration: Duration(seconds: 3),
      ),
    );
  }

  Note? _buildNote() {
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();

    if (title.isEmpty && content.isEmpty) {
      return null;
    }

    final now = DateTime.now();
    return Note(
      id: widget.note?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      content: content,
      createdAt: widget.note?.createdAt ?? now,
      updatedAt: now,
      isPinned: _isPinned,
      isFavorite: _isFavorite,
      colorValue: _selectedColor,
      category: _selectedCategory,
    );
  }

  void _saveAndClose() {
    if (_isPopping) return;
    _isPopping = true;
    final note = _buildNote();
    Navigator.of(context).pop(note);
  }

  void _confirmDelete() async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Note'),
        content: const Text('Are you sure you want to permanently delete this note?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (shouldDelete == true && mounted && !_isPopping) {
      _isPopping = true;
      Navigator.of(context).pop('DELETE');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final noteBgColor = _selectedColor == 0xFFFFFFFF
        ? (isDark ? const Color(0xFF1E1E1E) : const Color(0xFFFAF9F6))
        : (isDark ? Color(_selectedColor).withAlpha(180) : Color(_selectedColor));

    final textColor = isDark && _selectedColor == 0xFFFFFFFF
        ? Colors.white
        : Colors.black87;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _saveAndClose();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        color: noteBgColor,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded),
              tooltip: 'Save & Back',
              onPressed: _saveAndClose,
            ),
            actions: [
              // Pin Note
              IconButton(
                icon: Icon(
                  _isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                  color: _isPinned ? Theme.of(context).colorScheme.primary : null,
                ),
                tooltip: _isPinned ? 'Unpin Note' : 'Pin Note',
                onPressed: () {
                  setState(() => _isPinned = !_isPinned);
                },
              ),
              // Favorite Star
              IconButton(
                icon: Icon(
                  _isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: _isFavorite ? Colors.amber.shade700 : null,
                ),
                tooltip: _isFavorite ? 'Remove from favorites' : 'Mark as favorite',
                onPressed: () {
                  setState(() => _isFavorite = !_isFavorite);
                },
              ),
              // Color Palette Toggle
              IconButton(
                icon: const Icon(Icons.palette_outlined),
                tooltip: 'Note Color',
                onPressed: () {
                  setState(() => _showColorPicker = !_showColorPicker);
                },
              ),
              // Share
              IconButton(
                icon: const Icon(Icons.share_outlined),
                tooltip: 'Share Note',
                onPressed: _shareNote,
              ),
              // Delete (if existing note)
              if (widget.note != null)
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                  tooltip: 'Delete Note',
                  onPressed: _confirmDelete,
                ),
              // Save Button
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: IconButton(
                  icon: const Icon(Icons.check_circle_rounded, color: Colors.green),
                  tooltip: 'Done',
                  onPressed: _saveAndClose,
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              // Smoothly Expandable Color Picker Bar
              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                child: _showColorPicker
                    ? Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: isDark ? Colors.black26 : Colors.white60,
                          border: Border(
                            bottom: BorderSide(
                              color: Colors.black.withAlpha(20),
                            ),
                          ),
                        ),
                        child: ColorPalettePicker(
                          selectedColor: _selectedColor,
                          onColorSelected: (color) {
                            setState(() => _selectedColor = color);
                          },
                        ),
                      )
                    : const SizedBox.shrink(),
              ),

              // Category Selector Pill Row
              Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: Note.categories.where((c) => c != 'All').map((cat) {
                    final isSelected = _selectedCategory == cat;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(
                          cat,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight:
                                isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                        selected: isSelected,
                        onSelected: (selected) {
                          if (selected) {
                            setState(() => _selectedCategory = cat);
                          }
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),

              const Divider(height: 1),

              // Note Content Editing Area
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title Input
                      TextField(
                        controller: _titleController,
                        textCapitalization: TextCapitalization.sentences,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                          letterSpacing: -0.5,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Title',
                          hintStyle: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: textColor.withAlpha(100),
                          ),
                          border: InputBorder.none,
                        ),
                        maxLines: null,
                      ),

                      const SizedBox(height: 8),

                      // Timestamp indicator
                      Row(
                        children: [
                          Icon(
                            Icons.access_time_rounded,
                            size: 13,
                            color: textColor.withAlpha(130),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            DateFormat('MMMM d, y • h:mm a').format(
                              widget.note?.updatedAt ?? DateTime.now(),
                            ),
                            style: TextStyle(
                              fontSize: 12,
                              color: textColor.withAlpha(130),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Body Input
                      TextField(
                        controller: _contentController,
                        focusNode: _contentFocusNode,
                        textCapitalization: TextCapitalization.sentences,
                        style: TextStyle(
                          fontSize: 16,
                          height: 1.5,
                          color: textColor,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Start writing your note here...',
                          hintStyle: TextStyle(
                            fontSize: 16,
                            height: 1.5,
                            color: textColor.withAlpha(100),
                          ),
                          border: InputBorder.none,
                        ),
                        maxLines: null,
                        keyboardType: TextInputType.multiline,
                      ),
                    ],
                  ),
                ),
              ),

              // Quick Formatting Bar
              Container(
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF242424) : Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(15),
                      blurRadius: 4,
                      offset: const Offset(0, -1),
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Tool shortcuts row
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        child: Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.check_box_outlined, size: 20),
                              tooltip: 'Insert checkbox [ ]',
                              onPressed: () => _insertFormatting('[ ] '),
                            ),
                            IconButton(
                              icon: const Icon(Icons.format_list_bulleted_rounded, size: 20),
                              tooltip: 'Insert bullet •',
                              onPressed: () => _insertFormatting('• '),
                            ),
                            IconButton(
                              icon: const Icon(Icons.format_list_numbered_rounded, size: 20),
                              tooltip: 'Insert numbered list',
                              onPressed: () => _insertFormatting('1. '),
                            ),
                            IconButton(
                              icon: const Icon(Icons.horizontal_rule_rounded, size: 20),
                              tooltip: 'Insert divider',
                              onPressed: () => _insertFormatting('\n──────────\n'),
                            ),
                            IconButton(
                              icon: const Icon(Icons.today_rounded, size: 20),
                              tooltip: 'Insert current date & time',
                              onPressed: _insertTimestamp,
                            ),
                            IconButton(
                              icon: const Icon(Icons.copy_all_rounded, size: 20),
                              tooltip: 'Copy all text',
                              onPressed: _copyAllToClipboard,
                            ),
                            IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 20),
                              tooltip: 'Clear content',
                              onPressed: () {
                                if (_contentController.text.isNotEmpty) {
                                  _contentController.clear();
                                }
                              },
                            ),
                          ],
                        ),
                      ),

                      const Divider(height: 1),

                      // Stats bar (isolated rebuilds via ValueListenableBuilder)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        child: ValueListenableBuilder<({int words, int chars})>(
                          valueListenable: _statsNotifier,
                          builder: (context, stats, child) {
                            return Row(
                              children: [
                                Text(
                                  '${stats.words} words  •  ${stats.chars} characters',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDark ? Colors.white60 : Colors.black54,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  _readingTime(stats.words),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: Theme.of(context).colorScheme.primary,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
