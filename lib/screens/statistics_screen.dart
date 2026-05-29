import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/transaction_model.dart';
import '../providers/transaction_provider.dart';
import '../utils/formatter.dart';

/// Screen showing income/expense breakdown by category as horizontal
/// bar charts. This is a bonus feature from the source spec.
class StatisticsScreen extends StatelessWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransactionProvider>();
    final items = provider.items;

    final incomeByCategory = _groupByCategory(items, 'Income');
    final expenseByCategory = _groupByCategory(items, 'Expense');

    return Scaffold(
      appBar: AppBar(title: const Text('Statistics')),
      body: items.isEmpty
          ? const Center(
              child: Text(
                'No transactions yet.\nAdd some to see statistics.',
                textAlign: TextAlign.center,
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SummaryCard(
                    totalIncome: provider.totalIncome,
                    totalExpense: provider.totalExpense,
                    balance: provider.balance,
                  ),
                  const SizedBox(height: 24),
                  if (expenseByCategory.isNotEmpty) ...[
                    Text(
                      'Expenses by Category',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    _CategoryBarChart(
                      data: expenseByCategory,
                      color: Colors.redAccent,
                    ),
                    const SizedBox(height: 24),
                  ],
                  if (incomeByCategory.isNotEmpty) ...[
                    Text(
                      'Income by Category',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    _CategoryBarChart(
                      data: incomeByCategory,
                      color: Colors.green,
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  /// Groups transactions by category for a given type and returns a
  /// sorted map (highest amount first).
  Map<String, double> _groupByCategory(
    List<TransactionModel> items,
    String type,
  ) {
    final map = <String, double>{};
    for (final t in items) {
      if (t.type == type) {
        map[t.category] = (map[t.category] ?? 0) + t.amount;
      }
    }
    // Sort descending by amount.
    final sorted = map.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Map.fromEntries(sorted);
  }
}

/// Compact summary card at the top of the statistics screen.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.totalIncome,
    required this.totalExpense,
    required this.balance,
  });

  final double totalIncome;
  final double totalExpense;
  final double balance;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _StatItem(
              label: 'Income',
              value: formatCurrency(totalIncome),
              color: Colors.green,
            ),
            _StatItem(
              label: 'Expense',
              value: formatCurrency(totalExpense),
              color: Colors.redAccent,
            ),
            _StatItem(
              label: 'Balance',
              value: formatCurrency(balance),
              color: balance >= 0 ? Colors.blue : Colors.orange,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({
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
        ),
      ],
    );
  }
}

/// Horizontal bar chart showing category amounts with percentage labels.
class _CategoryBarChart extends StatelessWidget {
  const _CategoryBarChart({
    required this.data,
    required this.color,
  });

  final Map<String, double> data;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return const SizedBox.shrink();

    final maxValue = data.values.first; // already sorted descending
    final total = data.values.fold<double>(0, (a, b) => a + b);

    return Column(
      children: data.entries.map((entry) {
        final fraction = maxValue > 0 ? entry.value / maxValue : 0.0;
        final percentage =
            total > 0 ? (entry.value / total * 100).toStringAsFixed(1) : '0.0';

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(entry.key),
                  Text(
                    '${formatCurrency(entry.value)} ($percentage%)',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: fraction,
                  minHeight: 12,
                  backgroundColor: color.withValues(alpha: 0.1),
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
