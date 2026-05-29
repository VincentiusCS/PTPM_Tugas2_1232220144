import 'package:intl/intl.dart';

/// Single currency formatter for the entire app (Req 8.1).
///
/// Uses `en_US` locale so the decimal separator is always `.` and the digits
/// after the decimal separator are exactly two. This satisfies Req 8.3
/// ("at most two fractional digits") and keeps Property 11 (currency
/// formatting precision) deterministic across host locales.
final NumberFormat _currencyFormat = NumberFormat('#,##0.00', 'en_US');

/// Single date formatter for the entire app (Req 8.2).
///
/// `yMMMd` renders dates like "Jan 15, 2025". The locale is fixed to `en_US`
/// because the symbol set for that locale is bundled with `package:intl` and
/// does not require `initializeDateFormatting`.
final DateFormat _dateFormat = DateFormat.yMMMd('en_US');

/// Formats [amount] for display.
///
/// The returned string contains at most two digits after the decimal
/// separator (Req 8.3). Negative amounts are prefixed with `-`.
String formatCurrency(double amount) => _currencyFormat.format(amount);

/// Formats [d] for display using the app-wide date format (Req 8.2).
String formatDate(DateTime d) => _dateFormat.format(d);
