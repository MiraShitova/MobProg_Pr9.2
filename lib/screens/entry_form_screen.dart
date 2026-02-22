import 'dart:math';
import 'package:flutter/material.dart';
import '../helpers/database_helper.dart';
import '../models/journal_entry.dart';
import '../models/tag.dart';

class EntryFormScreen extends StatefulWidget {
  final JournalEntry? entry;

  const EntryFormScreen({super.key, this.entry});

  @override
  State<EntryFormScreen> createState() => _EntryFormScreenState();
}

class _EntryFormScreenState extends State<EntryFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _contentController;
  final _tagController = TextEditingController(); // Controller for tag input

  String _selectedMood = '😊';
  List<Tag> _selectedTags = [];
  int _wordCount = 0;

  final List<String> _moods = ['😊', '😢', '😠', '😮', '😐'];

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.entry?.title);
    _contentController = TextEditingController(text: widget.entry?.content);
    if (widget.entry != null) {
      _selectedMood = widget.entry!.mood;
      _selectedTags = List.from(widget.entry!.tags); // Create a mutable copy
      _wordCount = widget.entry!.wordCount;
    }
    _contentController.addListener(_updateWordCount);
  }

  void _updateWordCount() {
    setState(() {
      _wordCount = _contentController.text.trim().split(' ').where((s) => s.isNotEmpty).length;
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _tagController.dispose();
    super.dispose();
  }

  void _addTag(String tagName) {
    if (tagName.isNotEmpty && !_selectedTags.any((tag) => tag.name == tagName)) {
      setState(() {
        // Correctly generate a random color
        final randomColor = Colors.primaries[Random().nextInt(Colors.primaries.length)];
        final newTag = Tag(
          name: tagName,
          color: '#${randomColor.value.toRadixString(16).substring(2)}',
          createdAt: DateTime.now(),
        );
        _selectedTags.add(newTag);
      });
    }
    _tagController.clear();
  }

  void _removeTag(String tagName) {
    setState(() {
      _selectedTags.removeWhere((tag) => tag.name == tagName);
    });
  }

  void _saveEntry() async {
    if (_formKey.currentState!.validate()) {
      final now = DateTime.now();
      final entry = JournalEntry(
        id: widget.entry?.id,
        title: _titleController.text,
        content: _contentController.text,
        mood: _selectedMood,
        createdAt: widget.entry?.createdAt ?? now,
        updatedAt: now,
        wordCount: _wordCount,
        tags: _selectedTags, // Use the user-selected tags
      );

      if (widget.entry == null) {
        await DatabaseHelper().insertEntry(entry);
      } else {
        await DatabaseHelper().updateEntry(entry);
      }
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.entry == null ? 'New Entry' : 'Edit Entry'),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveEntry,
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(labelText: 'Title'),
                  validator: (value) => (value == null || value.isEmpty) ? 'Please enter a title' : null,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _selectedMood,
                  items: _moods.map((mood) => DropdownMenuItem(value: mood, child: Text(mood))).toList(),
                  onChanged: (value) => setState(() => _selectedMood = value!),
                  decoration: const InputDecoration(labelText: 'Mood'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _contentController,
                  decoration: const InputDecoration(labelText: 'Content'),
                  maxLines: 10,
                  validator: (value) => (value == null || value.isEmpty) ? 'Please enter some content' : null,
                ),
                const SizedBox(height: 16),
                Text('Word Count: $_wordCount'),
                const SizedBox(height: 16),
                Text('Tags', style: Theme.of(context).textTheme.titleMedium),
                Wrap(
                  spacing: 8.0,
                  children: _selectedTags.map((tag) => Chip(
                    label: Text(tag.name),
                    onDeleted: () => _removeTag(tag.name),
                  )).toList(),
                ),
                TextField(
                  controller: _tagController,
                  decoration: InputDecoration(
                    labelText: 'Add a tag',
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.add),
                      onPressed: () => _addTag(_tagController.text),
                    ),
                  ),
                  onSubmitted: _addTag, // Add tag when enter is pressed
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
