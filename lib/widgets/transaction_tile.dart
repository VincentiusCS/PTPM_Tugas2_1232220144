import 'package:flutter/material.dart';

import '../models/transaction_model.dart';
import '../utils/formatter.dart';

/// Stateless `ListTile` representation of a single Transaction row used
/// by the History_Screen (Req 4.3).
///
/// Displays the transaction's category as the title, the formatted date as
/// the subtitle, and the formatted amount along with a small Income/Expense
/// type badge in the trailing slot. Amount and date use the single
/// formatters defined in `lib/utils/formatter.dart` (Req 8.1, Req 8.2).
///
/// An optional [onTap] callback lets the History_Screen open the
/// Transaction_Detail_Screen for the tapped transaction (Req 4.4).
class TransactionTile extends StatelessWidget {
  final TransactionModel transaction;
  final VoidCallback? onTap;

  const TransactionTile({
    super.key,
    required this.transaction,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isIncome = transaction.type == 'Income';
    final tintColor = isIncome ? Colors.green : Colors.red;

    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor:
            isIncome ? Colors.green.shade100 : Colors.red.shade100,
        child: Icon(
          isIncome ? Icons.arrow_upward : Icons.arrow_downward,
          color: tintColor,
        ),
      ),
      title: Text(
        transaction.category,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(formatDate(transaction.date)),
      trailing: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            formatCurrency(transaction.amount),
            style: TextStyle(
              color: tintColor,
              fontWeight: FontWeight.w600,
            ),
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            transaction.type,
            style: const TextStyle(fontSize: 10),
          ),
        ],
      ),
    );
  }
}
