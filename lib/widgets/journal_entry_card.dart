import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/journal_entry.dart';
import '../models/tag.dart';

class JournalEntryCard extends StatelessWidget {
  final JournalEntry entry;
  final VoidCallback onTap;

  const JournalEntryCard({super.key, required this.entry, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: ListTile(
        onTap: onTap,
        title: Text(entry.title),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              DateFormat.yMMMd().format(entry.createdAt),
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            if (entry.tags.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Wrap(
                  spacing: 6.0,
                  runSpacing: 4.0,
                  children: entry.tags.map((tag) => Chip(
                    label: Text(tag.name, style: const TextStyle(fontSize: 10)),
                    backgroundColor: Color(int.parse(tag.color.substring(1, 7), radix: 16) + 0xFF000000),
                    labelStyle: const TextStyle(color: Colors.white),
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 4.0),
                  )).toList(),
                ),
              ),
          ],
        ),
        leading: Text(
          entry.mood,
          style: const TextStyle(fontSize: 24),
        ),
        trailing: entry.isFavorite ? const Icon(Icons.star, color: Colors.amber) : null,
        isThreeLine: entry.tags.isNotEmpty, // Allow more space for tags
      ),
    );
  }
}
