import 'package:flutter/material.dart';
import 'package:to_do_list_app/features/notes/domain/note.dart';

class NoteEditorPage extends StatefulWidget {
  const NoteEditorPage({super.key, required this.note});

  final Note note;

  @override
  State<NoteEditorPage> createState() => _NoteEditorPageState();
}

class _NoteEditorPageState extends State<NoteEditorPage> {
  late TextEditingController _titleController;
  late TextEditingController _contentController;
  late int _selectedColor;
  // Media attachments removed

  static const List<int> _palette = [
    0xFFFFF3E0, // light orange
    0xFFE3F2FD, // light blue
    0xFFE8F5E9, // light green
    0xFFF3E5F5, // light purple
    0xFFFFEBEE, // light red
    0xFFE0F7FA, // light cyan
    0xFFFFF9C4, // light yellow
    0xFFE8EAF6, // light indigo
  ];

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.note.title);
    _contentController = TextEditingController(text: widget.note.content);
    _selectedColor = widget.note.color;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  void _save() {
    final now = DateTime.now();
    final updated = widget.note.copyWith(
      title: _titleController.text.trim(),
      content: _contentController.text.trim(),
      updatedAt: now,
      color: _selectedColor,
    );
    Navigator.of(context).pop(updated);
  }

  @override
  Widget build(BuildContext context) {
    return Hero(
      tag: 'note-${widget.note.id}',
      child: Scaffold(
        backgroundColor: Color(_selectedColor),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.black87),
          actions: [
            IconButton(
              icon: const Icon(Icons.color_lens_outlined),
              onPressed: () async {
                final picked = await showDialog<int>(
                  context: context,
                  builder: (_) => _AdvancedColorDialog(initial: _selectedColor),
                );
                if (picked != null) {
                  setState(() => _selectedColor = picked);
                }
              },
              tooltip: 'Pick color',
            ),
            IconButton(
              icon: const Icon(Icons.save_rounded),
              onPressed: _save,
              tooltip: 'Save',
            ),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ColorPickerStrip(
                  colors: _palette,
                  selected: _selectedColor,
                  onSelected: (c) => setState(() => _selectedColor = c),
                ),
                const SizedBox(height: 12),
                const SizedBox(height: 12),
                TextField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    hintText: 'Title',
                    border: InputBorder.none,
                  ),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _contentController,
                  decoration: const InputDecoration(
                    hintText: 'Start typing...',
                    border: InputBorder.none,
                  ),
                  maxLines: null,
                  keyboardType: TextInputType.multiline,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(color: Colors.black87),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ColorPickerStrip extends StatelessWidget {
  const _ColorPickerStrip({
    required this.colors,
    required this.selected,
    required this.onSelected,
  });

  final List<int> colors;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final c in colors)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: _ColorDot(
                color: c,
                selected: c == selected,
                onTap: () => onSelected(c),
              ),
            ),
        ],
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final int color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        width: selected ? 34 : 28,
        height: selected ? 34 : 28,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Color(color),
          boxShadow: [
            if (selected)
              BoxShadow(
                color: Colors.black.withOpacity(0.15),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
          ],
          border: Border.all(
            color: selected
                ? Colors.black.withOpacity(0.35)
                : Colors.black.withOpacity(0.1),
          ),
        ),
      ),
    );
  }
}

class _AdvancedColorDialog extends StatefulWidget {
  const _AdvancedColorDialog({required this.initial});
  final int initial;

  @override
  State<_AdvancedColorDialog> createState() => _AdvancedColorDialogState();
}

class _AdvancedColorDialogState extends State<_AdvancedColorDialog> {
  late double _hue; // 0..360
  late double _saturation; // 0..1
  late double _lightness; // 0..1

  @override
  void initState() {
    super.initState();
    final c = HSLColor.fromColor(Color(widget.initial));
    _hue = c.hue;
    _saturation = c.saturation;
    _lightness = c.lightness;
  }

  Color get _currentColor =>
      HSLColor.fromAHSL(1, _hue, _saturation, _lightness).toColor();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('Pick a color'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: double.infinity,
            height: 60,
            decoration: BoxDecoration(
              color: _currentColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.black12),
            ),
          ),
          const SizedBox(height: 16),
          _LabeledSlider(
            label: 'Hue',
            value: _hue,
            min: 0,
            max: 360,
            onChanged: (v) => setState(() => _hue = v),
          ),
          _LabeledSlider(
            label: 'Saturation',
            value: _saturation,
            min: 0,
            max: 1,
            onChanged: (v) => setState(() => _saturation = v),
          ),
          _LabeledSlider(
            label: 'Lightness',
            value: _lightness,
            min: 0,
            max: 1,
            onChanged: (v) => setState(() => _lightness = v),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, _currentColor.value),
          child: const Text('Apply'),
        ),
      ],
    );
  }
}

class _LabeledSlider extends StatelessWidget {
  const _LabeledSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(label, style: Theme.of(context).textTheme.labelLarge),
        ),
        Slider(value: value, min: min, max: max, onChanged: onChanged),
      ],
    );
  }
}
