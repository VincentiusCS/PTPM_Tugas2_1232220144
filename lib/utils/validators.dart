import '../models/transaction_model.dart';

/// Form validators for the Add_Transaction_Screen and
/// Currency_Converter_Screen.
///
/// Each validator follows the standard `FormFieldValidator` contract:
/// returning `null` for valid input, otherwise the user-facing error
/// message specified by the requirements (Req 2.6–2.10, 6.9).

/// Validates the amount input for a Transaction.
///
/// - Empty / whitespace-only ⇒ `"Amount is required"` (Req 2.6).
/// - Not parseable as a finite number greater than `0` ⇒
///   `"Amount must be greater than 0"` (Req 2.7).
String? validateAmount(String? raw) {
  if (raw == null || raw.trim().isEmpty) {
    return 'Amount is required';
  }
  final value = double.tryParse(raw.trim());
  if (value == null || !value.isFinite || value <= 0) {
    return 'Amount must be greater than 0';
  }
  return null;
}

/// Validates the selected category for a Transaction.
///
/// - Not a member of [kCategorySet] (including `null`) ⇒
///   `"Category is required"` (Req 2.8).
String? validateCategory(String? cat) {
  if (cat == null || !kCategorySet.contains(cat)) {
    return 'Category is required';
  }
  return null;
}

/// Validates the selected date for a Transaction.
///
/// - `null` ⇒ `"Date is required"` (Req 2.9).
String? validateDate(DateTime? date) {
  if (date == null) {
    return 'Date is required';
  }
  return null;
}

/// Validates the selected transaction type.
///
/// - Not a member of [kTransactionTypes] (including `null`) ⇒
///   `"Transaction type is required"` (Req 2.10).
String? validateType(String? type) {
  if (type == null || !kTransactionTypes.contains(type)) {
    return 'Transaction type is required';
  }
  return null;
}

/// Validates the IDR input on the Currency_Converter_Screen.
///
/// Returns `null` if and only if [raw] parses (after trimming) to a
/// finite, non-negative double; otherwise returns
/// `"Enter a valid IDR amount"` (Req 6.9).
String? validateIdr(String? raw) {
  if (raw == null || raw.trim().isEmpty) {
    return 'Enter a valid IDR amount';
  }
  final value = double.tryParse(raw.trim());
  if (value == null || !value.isFinite || value < 0) {
    return 'Enter a valid IDR amount';
  }
  return null;
}
