import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/transaction_model.dart';
import '../providers/transaction_provider.dart';
import '../utils/formatter.dart';

/// Monthly report screen that aggregates income, expense, and balance
/// totals per month and renders them as a scrollable summary list.
/// This is a bonus feature from the source spec.
class MonthlyReportScreen extends StatelessWidget {
  const MonthlyReportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransactionProvider>();
    final items = provider.items;
    final monthlySummaries = _buildMonthlySummaries(items);

    return Scaffold(
      appBar: AppBar(title: const Text('Monthly Report')),
      body: monthlySummaries.isEmpty
          ? const Center(
              child: Text(
                'No transactions yet.\nAdd some to see monthly reports.',
                textAlign: TextAlign.center,
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: monthlySummaries.length,
              itemBuilder: (context, index) {
                final summary = monthlySummaries[index];
                return _MonthCard(summary: summary);
              },
            ),
    );
  }

  /// Groups transactions by year-month and computes totals, sorted
  /// newest month first.
  List<_MonthlySummary> _buildMonthlySummaries(
    List<TransactionModel> items,
  ) {
    final map = <String, _MonthlySummary>{};

    for (final t in items) {
      final key = '${t.date.year}-${t.date.month.toString().padLeft(2, '0')}';
      final existing = map[key];
      if (existing == null) {
        map[key] = _MonthlySummary(
          year: t.date.year,
          month: t.date.month,
          income: t.type == 'Income' ? t.amount : 0,
          expense: t.type == 'Expense' ? t.amount : 0,
          transactionCount: 1,
        );
      } else {
        map[key] = _MonthlySummary(
          year: existing.year,
          month: existing.month,
          income:
              existing.income + (t.type == 'Income' ? t.amount : 0),
          expense:
              existing.expense + (t.type == 'Expense' ? t.amount : 0),
          transactionCount: existing.transactionCount + 1,
        );
      }
    }

    final summaries = map.values.toList()
      ..sort((a, b) {
        final yearCmp = b.year.compareTo(a.year);
        if (yearCmp != 0) return yearCmp;
        return b.month.compareTo(a.month);
      });

    return summaries;
  }
}

/// Data holder for a single month's aggregated totals.
class _MonthlySummary {
  final int year;
  final int month;
  final double income;
  final double expense;
  final int transactionCount;

  const _MonthlySummary({
    required this.year,
    required this.month,
    required this.income,
    required this.expense,
    required this.transactionCount,
  });

  double get balance => income - expense;

  String get label => DateFormat.yMMM('en_US').format(DateTime(year, month));
}

/// Card widget displaying a single month's summary.
class _MonthCard extends StatelessWidget {
  const _MonthCard({required this.summary});

  final _MonthlySummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  summary.label,
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                Text(
                  '${summary.transactionCount} transaction${summary.transactionCount == 1 ? '' : 's'}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _TotalItem(
                    label: 'Income',
                    value: formatCurrency(summary.income),
                    color: Colors.green,
                  ),
                ),
                Expanded(
                  child: _TotalItem(
                    label: 'Expense',
                    value: formatCurrency(summary.expense),
                    color: Colors.redAccent,
                  ),
                ),
                Expanded(
                  child: _TotalItem(
                    label: 'Balance',
                    value: formatCurrency(summary.balance),
                    color: summary.balance >= 0 ? Colors.blue : Colors.orange,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TotalItem extends StatelessWidget {
  const _TotalItem({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context)
              .textTheme
              .titleSmall
              ?.copyWith(color: color, fontWeight: FontWeight.bold),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
