import 'package:hive/hive.dart';

part 'transaction_model.g.dart';

/// The fixed Category Set defined in the requirements glossary.
///
/// A Transaction's `category` field MUST be a member of this list.
const List<String> kCategorySet = <String>[
  'Food',
  'Transportation',
  'Entertainment',
  'Shopping',
  'Bills',
  'Other',
];

/// Allowed values for a Transaction's `type` field.
const List<String> kTransactionTypes = <String>[
  'Income',
  'Expense',
];

/// The Supported Conversion Currencies the converter screen offers.
const List<String> kSupportedConversionCurrencies = <String>[
  'USD',
  'EUR',
  'JPY',
];

/// Sentinel used by [TransactionModel.copyWith] to distinguish
/// "leave the existing value" from "explicitly set to null" for the
/// nullable `note` field.
const Object _kUnset = Object();

/// Immutable Transaction record persisted by the Storage_Service via Hive.
///
/// Equality is by-value across all six fields so that the persistence
/// round-trip property (Req 3.5) can be checked directly with `==`.
@HiveType(typeId: 0)
class TransactionModel {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final double amount;

  /// One of [kCategorySet].
  @HiveField(2)
  final String category;

  @HiveField(3)
  final DateTime date;

  /// One of [kTransactionTypes] ("Income" or "Expense").
  @HiveField(4)
  final String type;

  @HiveField(5)
  final String? note;

  const TransactionModel({
    required this.id,
    required this.amount,
    required this.category,
    required this.date,
    required this.type,
    this.note,
  });

  /// Returns a copy of this transaction with the given fields replaced.
  ///
  /// Pass `note: null` to explicitly clear the note; omit the parameter
  /// to leave the existing note unchanged.
  TransactionModel copyWith({
    String? id,
    double? amount,
    String? category,
    DateTime? date,
    String? type,
    Object? note = _kUnset,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      date: date ?? this.date,
      type: type ?? this.type,
      note: identical(note, _kUnset) ? this.note : note as String?,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TransactionModel &&
        other.id == id &&
        other.amount == amount &&
        other.category == category &&
        other.date == date &&
        other.type == type &&
        other.note == note;
  }

  @override
  int get hashCode => Object.hash(id, amount, category, date, type, note);

  @override
  String toString() {
    return 'TransactionModel(id: $id, amount: $amount, category: $category, '
        'date: $date, type: $type, note: $note)';
  }
}
