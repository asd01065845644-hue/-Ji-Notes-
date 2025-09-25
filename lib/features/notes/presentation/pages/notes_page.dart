import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:to_do_list_app/features/notes/data/notes_repository.dart';
import 'package:to_do_list_app/features/notes/domain/note.dart';
import 'package:to_do_list_app/features/notes/presentation/pages/note_editor_page.dart';
import 'package:to_do_list_app/features/notes/presentation/widgets/note_card.dart';
import 'package:to_do_list_app/app/theme_controller.dart';

class NotesPage extends StatefulWidget {
  const NotesPage({super.key});

  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends State<NotesPage>
    with SingleTickerProviderStateMixin {
  final NotesRepository _repository = NotesRepository();
  final TextEditingController _searchController = TextEditingController();
  List<Note> _allNotes = [];
  List<Note> _filteredNotes = [];
  late AnimationController _controller;
  String? _recentAddedId;
  String? _recentPinnedId;
  Note? _recentDeleted;
  int? _recentDeletedIndex;

  static const List<int> _palette = [
    0xFFFFF3E0, // light orange
    0xFFE3F2FD, // light blue
    0xFFE8F5E9, // light green
    0xFFF3E5F5, // light purple
    0xFFFFEBEE, // light red
    0xFFE0F7FA, // light cyan
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _load();
    _searchController.addListener(_applyFilter);
  }

  Future<void> _load() async {
    final notes = await _repository.getNotes();
    setState(() {
      _allNotes = notes;
      _filteredNotes = notes;
    });
    _controller.forward();
  }

  Future<void> _save() async {
    await _repository.saveNotes(_allNotes);
  }

  void _applyFilter() {
    final q = _searchController.text.toLowerCase();
    setState(() {
      if (q.isEmpty) {
        _filteredNotes = _allNotes;
      } else {
        _filteredNotes = _allNotes
            .where(
              (n) =>
                  n.title.toLowerCase().contains(q) ||
                  n.content.toLowerCase().contains(q),
            )
            .toList();
      }
    });
  }

  void _addNote() async {
    final now = DateTime.now();
    final newNote = Note(
      id: now.microsecondsSinceEpoch.toString(),
      title: '',
      content: '',
      createdAt: now,
      updatedAt: now,
      color: _palette[Random().nextInt(_palette.length)],
    );
    final edited = await Navigator.of(context).push<Note>(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => NoteEditorPage(note: newNote),
        transitionsBuilder: (_, anim, __, child) {
          final curved = CurvedAnimation(
            parent: anim,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(opacity: curved, child: child);
        },
      ),
    );
    if (edited != null) {
      setState(() {
        _allNotes.insert(0, edited);
        _applyFilter();
        _recentAddedId = edited.id;
      });
      await _save();
      Future.delayed(const Duration(milliseconds: 800), () {
        if (!mounted) return;
        setState(() => _recentAddedId = null);
      });
    }
  }

  void _editNote(Note note) async {
    final idx = _allNotes.indexWhere((n) => n.id == note.id);
    if (idx == -1) return;
    final edited = await Navigator.of(context).push<Note>(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => NoteEditorPage(note: note),
        transitionsBuilder: (_, anim, __, child) {
          final curved = CurvedAnimation(
            parent: anim,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(opacity: curved, child: child);
        },
      ),
    );
    if (edited != null) {
      setState(() {
        _allNotes[idx] = edited;
        _applyFilter();
      });
      await _save();
    }
  }

  void _togglePin(Note note) async {
    final idx = _allNotes.indexWhere((n) => n.id == note.id);
    if (idx == -1) return;
    setState(() {
      _allNotes[idx] = _allNotes[idx].copyWith(pinned: !_allNotes[idx].pinned);
      // Reorder: pinned first
      _allNotes.sort((a, b) {
        if (a.pinned == b.pinned) {
          return b.updatedAt.compareTo(a.updatedAt);
        }
        return a.pinned ? -1 : 1;
      });
      _applyFilter();
      _recentPinnedId = note.id;
    });
    await _save();
    HapticFeedback.lightImpact();
    if (mounted) {
      final pinnedNow = _allNotes.firstWhere((n) => n.id == note.id).pinned;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(pinnedNow ? 'Note pinned' : 'Note unpinned'),
          duration: const Duration(milliseconds: 900),
        ),
      );
    }
    Future.delayed(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      setState(() => _recentPinnedId = null);
    });
  }

  void _showActions(Note note) async {
    final result = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: Icon(
                    note.pinned
                        ? Icons.push_pin_outlined
                        : Icons.push_pin_rounded,
                  ),
                  title: Text(note.pinned ? 'Unpin' : 'Pin'),
                  onTap: () => Navigator.pop(context, 'pin'),
                ),
                ListTile(
                  leading: const Icon(Icons.edit_rounded),
                  title: const Text('Edit'),
                  onTap: () => Navigator.pop(context, 'edit'),
                ),
                // Copy removed along with media-related features to simplify
                ListTile(
                  leading: const Icon(
                    Icons.delete_forever_rounded,
                    color: Colors.redAccent,
                  ),
                  title: const Text('Delete'),
                  onTap: () => Navigator.pop(context, 'delete'),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );

    switch (result) {
      case 'pin':
        _togglePin(note);
        break;
      case 'edit':
        _editNote(note);
        break;
      case 'copy':
        await Clipboard.setData(
          ClipboardData(text: '${note.title}\n\n${note.content}'),
        );
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Copied to clipboard')));
        }
        break;
      case 'delete':
        _deleteNote(note);
        break;
      default:
        break;
    }
  }

  void _deleteNote(Note note) async {
    final idx = _allNotes.indexWhere((n) => n.id == note.id);
    if (idx == -1) return;
    _recentDeleted = note;
    _recentDeletedIndex = idx;
    setState(() {
      _allNotes.removeAt(idx);
      _applyFilter();
    });
    await _save();
    HapticFeedback.lightImpact();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Note deleted'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () async {
              if (_recentDeleted != null && _recentDeletedIndex != null) {
                setState(() {
                  _allNotes.insert(_recentDeletedIndex!, _recentDeleted!);
                  _applyFilter();
                });
                await _save();
              }
            },
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notes'),
        actions: const [_ThemeToggleAction()],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search notes...',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: Theme.of(
                  context,
                ).colorScheme.surfaceContainerHighest,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: _filteredNotes.isEmpty
                  ? _EmptyState(onCreate: _addNote)
                  : _SectionedNotesList(
                      notes: _filteredNotes,
                      onEdit: _editNote,
                      onDelete: _deleteNote,
                      onActions: _showActions,
                      onTogglePin: _togglePin,
                      recentlyAddedId: _recentAddedId,
                      recentlyPinnedId: _recentPinnedId,
                      searchTerm: _searchController.text,
                    ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addNote,
        icon: const Icon(Icons.edit_note_rounded),
        label: const Text('Add Note'),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onCreate});
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.note_add_rounded, size: 64),
          const SizedBox(height: 12),
          Text('No notes yet', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: onCreate,
            icon: const Icon(Icons.add),
            label: const Text('Create your first note'),
          ),
        ],
      ),
    );
  }
}

class _ThemeToggleAction extends StatefulWidget {
  const _ThemeToggleAction();

  @override
  State<_ThemeToggleAction> createState() => _ThemeToggleActionState();
}

class _ThemeToggleActionState extends State<_ThemeToggleAction> {
  @override
  Widget build(BuildContext context) {
    final controller = ThemeController.of(context);
    final brightness = Theme.of(context).brightness;
    return IconButton(
      tooltip: 'Theme',
      icon: Icon(
        brightness == Brightness.dark ? Icons.dark_mode : Icons.light_mode,
      ),
      onPressed: () {
        if (controller == null) return;
        final ThemeMode newMode = brightness == Brightness.dark
            ? ThemeMode.light
            : ThemeMode.dark;
        controller.setTheme(newMode);
      },
    );
  }
}

class _SectionedNotesList extends StatelessWidget {
  const _SectionedNotesList({
    required this.notes,
    required this.onEdit,
    required this.onDelete,
    required this.onActions,
    required this.onTogglePin,
    this.recentlyAddedId,
    this.recentlyPinnedId,
    required this.searchTerm,
  });

  final List<Note> notes;
  final void Function(Note) onEdit;
  final void Function(Note) onDelete;
  final void Function(Note) onActions;
  final void Function(Note) onTogglePin;
  final String? recentlyAddedId;
  final String? recentlyPinnedId;
  final String searchTerm;

  Map<String, List<Note>> _groupByDate(List<Note> items) {
    String bucket(DateTime d) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final that = DateTime(d.year, d.month, d.day);
      final diff = today.difference(that).inDays;
      if (diff == 0) return 'Today';
      if (diff == 1) return 'Yesterday';
      if (diff < 7) return 'This week';
      return '${that.year}-${that.month.toString().padLeft(2, '0')}-${that.day.toString().padLeft(2, '0')}';
    }

    final map = <String, List<Note>>{};
    for (final n in items) {
      final b = bucket(n.updatedAt);
      map.putIfAbsent(b, () => []).add(n);
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final currentSearch = searchTerm;
    final grouped = _groupByDate(notes);
    final sectionKeys = grouped.keys.toList();
    // Keep stable order: Today, Yesterday, This week, then dates desc
    sectionKeys.sort((a, b) {
      int weight(String k) {
        if (k == 'Today') return 0;
        if (k == 'Yesterday') return 1;
        if (k == 'This week') return 2;
        return 3;
      }

      final wa = weight(a);
      final wb = weight(b);
      if (wa != wb) return wa.compareTo(wb);
      // For dated buckets, sort desc by key string
      return b.compareTo(a);
    });

    return CustomScrollView(
      key: ValueKey(notes.length),
      slivers: [
        const SliverPadding(padding: EdgeInsets.all(12)),
        for (final key in sectionKeys) ...[
          SliverPersistentHeader(
            pinned: true,
            delegate: _SectionHeaderDelegate(title: key),
          ),
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final items = grouped[key]!;
                if (index.isOdd) {
                  return const SizedBox(height: 12);
                }
                final itemIndex = index ~/ 2;
                final note = items[itemIndex];
                return Dismissible(
                  key: ValueKey(note.id),
                  direction: DismissDirection.horizontal,
                  background: Container(
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade600,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.push_pin_rounded,
                      color: Colors.white,
                    ),
                  ),
                  secondaryBackground: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.redAccent,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.delete_forever,
                      color: Colors.white,
                    ),
                  ),
                  confirmDismiss: (direction) async {
                    if (direction == DismissDirection.startToEnd) {
                      onTogglePin(note);
                      return false;
                    }
                    return true;
                  },
                  onDismissed: (direction) async {
                    // Guard against setState after dispose by checking mounted upstream
                    if (direction == DismissDirection.endToStart) {
                      await Future<void>.delayed(
                        const Duration(milliseconds: 1),
                      );
                      onDelete(note);
                    }
                  },
                  child: _AnimatedNoteItem(
                    note: note,
                    isNew: note.id == recentlyAddedId,
                    isPinnedNow: note.id == recentlyPinnedId,
                    searchTerm: currentSearch,
                    onTap: () => onEdit(note),
                    onLongPress: () => onActions(note),
                  ),
                );
              },
              childCount: grouped[key]!.isEmpty
                  ? 0
                  : (grouped[key]!.length * 2) - 1,
            ),
          ),
          const SliverPadding(padding: EdgeInsets.only(bottom: 16)),
        ],
      ],
    );
  }
}

class _SectionHeaderDelegate extends SliverPersistentHeaderDelegate {
  _SectionHeaderDelegate({required this.title});
  final String title;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final theme = Theme.of(context);
    return Container(
      color: theme.colorScheme.surface.withOpacity(0.94),
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      alignment: Alignment.bottomLeft,
      child: Text(
        title,
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: 0.2,
          color: theme.colorScheme.onSurface.withOpacity(0.7),
        ),
      ),
    );
  }

  @override
  double get maxExtent => 38;

  @override
  double get minExtent => 38;

  @override
  bool shouldRebuild(covariant _SectionHeaderDelegate oldDelegate) {
    return oldDelegate.title != title;
  }
}

class _AnimatedNoteItem extends StatelessWidget {
  const _AnimatedNoteItem({
    required this.note,
    required this.isNew,
    required this.isPinnedNow,
    required this.searchTerm,
    required this.onTap,
    required this.onLongPress,
  });

  final Note note;
  final bool isNew;
  final bool isPinnedNow;
  final String searchTerm;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final beginOffset = isNew ? const Offset(0, -0.08) : const Offset(0, 0);
    final beginScale = isNew ? 0.98 : 1.0;
    final highlight = isPinnedNow;

    Widget child = GestureDetector(
      onLongPress: onLongPress,
      child: NoteCard(note: note, onTap: onTap, searchTerm: searchTerm),
    );

    if (highlight) {
      child = TweenAnimationBuilder<Color?>(
        tween: ColorTween(begin: Colors.amber.withOpacity(0.2), end: null),
        duration: const Duration(milliseconds: 600),
        builder: (context, color, c) {
          return DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(16),
            ),
            child: c,
          );
        },
        child: child,
      );
    }

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: beginScale, end: 1),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      builder: (context, scale, c) {
        return Opacity(
          opacity: 0.9 + (scale - 0.98).clamp(0, 0.1),
          child: SlideTransition(
            position: Tween<Offset>(begin: beginOffset, end: Offset.zero)
                .animate(
                  CurvedAnimation(
                    parent: kAlwaysCompleteAnimation,
                    curve: Curves.easeOut,
                  ),
                ),
            child: Transform.scale(
              scale: scale,
              alignment: Alignment.topCenter,
              child: c,
            ),
          ),
        );
      },
      child: child,
    );
  }
}
