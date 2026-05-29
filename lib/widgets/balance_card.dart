import 'package:flutter/material.dart';

import '../utils/formatter.dart';

/// Stateless summary card displayed at the top of the Dashboard.
///
/// Renders the Current Balance plus the Total Income and Total Expense
/// breakdown, each formatted by the single currency formatter from
/// `lib/utils/formatter.dart` (Req 8.1).
///
/// The widget is intentionally "dumb" — it accepts the three doubles via
/// its constructor and performs no provider lookups, which keeps it pure
/// and trivially testable (Req 1.2). When all three values are zero it
/// still renders the same layout with `0.00` values, satisfying the
/// empty-state requirement (Req 1.5).
///
/// Large amounts are wrapped in `FittedBox(fit: BoxFit.scaleDown)` so the
/// card never overflows horizontally on viewport widths down to 320 dp,
/// upholding Property 12 (no horizontal overflow at 320–480 dp).
class BalanceCard extends StatelessWidget {
  final double balance;
  final double totalIncome;
  final double totalExpense;

  const BalanceCard({
    super.key,
    required this.balance,
    required this.totalIncome,
    required this.totalExpense,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Current Balance',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                formatCurrency(balance),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Expanded(
                  child: _Stat(
                    label: 'Income',
                    value: totalIncome,
                    color: Colors.green,
                  ),
                ),
                Expanded(
                  child: _Stat(
                    label: 'Expense',
                    value: totalExpense,
                    color: Colors.red,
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

/// Private helper that renders one labelled total (Income or Expense).
class _Stat extends StatelessWidget {
  final String label;
  final double value;
  final Color color;

  const _Stat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: const TextStyle(fontSize: 12)),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            formatCurrency(value),
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
