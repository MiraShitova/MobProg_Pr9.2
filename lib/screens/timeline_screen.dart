import 'package:flutter/material.dart';
import '../helpers/database_helper.dart';
import '../models/journal_entry.dart';
import 'entry_form_screen.dart';
import '../widgets/journal_entry_card.dart';

class TimelineScreen extends StatefulWidget {
  const TimelineScreen({super.key});

  @override
  State<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends State<TimelineScreen> {
  late Future<List<JournalEntry>> _entriesFuture;
  final dbHelper = DatabaseHelper();
  final _searchController = TextEditingController();
  String? _searchQuery;

  @override
  void initState() {
    super.initState();
    // Listen to changes in the search field
    _searchController.addListener(_onSearchChanged);
    _loadEntries();
  }

  void _onSearchChanged() {
    // When the user types, update the search query and reload the entries
    if (_searchController.text != _searchQuery) {
      setState(() {
        _searchQuery = _searchController.text;
        _loadEntries();
      });
    }
  }

  void _loadEntries() {
    // Pass the search query to the database helper
    _entriesFuture = dbHelper.getEntries(query: _searchQuery);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _navigateToEntryForm({JournalEntry? entry}) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EntryFormScreen(entry: entry),
      ),
    );
    // Reload entries after returning from the form
    setState(() {
      _loadEntries();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Journal'),
      ),
      body: Column(
        children: [
          // --- This is the Search Field ---
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                labelText: 'Search entries...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8.0),
                ),
                // Add a clear button to the search field
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                        },
                      )
                    : null,
              ),
            ),
          ),
          // --- End of Search Field ---
          Expanded(
            child: FutureBuilder<List<JournalEntry>>(
              future: _entriesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                } else if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(child: Text('No entries found.'));
                } else {
                  final entries = snapshot.data!;
                  return ListView.builder(
                    itemCount: entries.length,
                    itemBuilder: (context, index) {
                      final entry = entries[index];
                      return JournalEntryCard(
                          entry: entry, onTap: () => _navigateToEntryForm(entry: entry));
                    },
                  );
                }
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _navigateToEntryForm(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
