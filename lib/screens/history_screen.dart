import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/transaction_provider.dart';
import '../models/transaction_model.dart';
import '../widgets/transaction_tile.dart';
import 'transaction_detail_screen.dart';

/// History_Screen: lists every Transaction held by the
/// [TransactionProvider], sorted from newest to oldest by `date`
/// (Req 4.1, 4.2).
///
/// Includes a search field that filters transactions by category or
/// note substring (bonus feature).
///
/// Watching the provider with `context.watch` ensures the list
/// re-renders within one rebuild cycle whenever transactions are
/// added, updated, or deleted (Req 4.6).
///
/// When the filtered list is empty, an empty-state widget is shown
/// (Req 4.5). Tapping a row opens the [TransactionDetailScreen] for
/// that transaction (Req 4.4).
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<TransactionModel> _filterAndSort(List<TransactionModel> items) {
    final q = _query.toLowerCase();
    final filtered = q.isEmpty
        ? [...items]
        : items.where((t) {
            final categoryMatch = t.category.toLowerCase().contains(q);
            final noteMatch =
                t.note != null && t.note!.toLowerCase().contains(q);
            return categoryMatch || noteMatch;
          }).toList();
    filtered.sort((a, b) => b.date.compareTo(a.date));
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final items = context.watch<TransactionProvider>().items;
    final sorted = _filterAndSort(items);

    return Scaffold(
      appBar: AppBar(title: const Text('History')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by category or note',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          Expanded(
            child: sorted.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        _query.isEmpty
                            ? 'No transactions yet'
                            : 'No transactions match "$_query"',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: sorted.length,
                    itemBuilder: (ctx, i) {
                      final t = sorted[i];
                      return TransactionTile(
                        transaction: t,
                        onTap: () => Navigator.push(
                          ctx,
                          MaterialPageRoute(
                            builder: (_) =>
                                TransactionDetailScreen(transaction: t),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
