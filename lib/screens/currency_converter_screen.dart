import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/transaction_model.dart';
import '../services/currency_service.dart';
import '../utils/validators.dart';

/// Screen that converts an IDR amount into USD, EUR, and JPY using the
/// latest fetched exchange rates (Req 6).
///
/// The screen drives a small state machine:
///
/// 1. **Idle** — input field is editable, Convert button is enabled,
///    no results / errors are displayed.
/// 2. **Validation error** — input failed [validateIdr]. The message
///    "Enter a valid IDR amount" is rendered inline on the field
///    (Req 6.9) and the [CurrencyService] is **not** called
///    (Property 8).
/// 3. **Loading** — a request to [CurrencyService.getRates] is in
///    flight. The Convert button is disabled and replaced by a
///    [CircularProgressIndicator] (Req 6.10).
/// 4. **Success** — converted values for every currency in
///    [kSupportedConversionCurrencies] are rendered, computed as
///    `idr * conversion_rates[C]` (Req 6.3).
/// 5. **Network error** — [NoInternetException] caught, message
///    "No internet connection" rendered, no values displayed
///    (Req 6.6).
/// 6. **API failure** — [ApiFailureException] caught, message
///    "Failed to fetch exchange rates" rendered, no values displayed
///    (Req 6.7, 6.8).
///
/// ### Service injection
///
/// The [CurrencyService] is resolved through the [currencyService]
/// constructor argument when supplied, otherwise via
/// `context.read<CurrencyService>()`. This lets widget tests provide
/// a fake service directly without standing up a `Provider`, while
/// production wiring in `main.dart` continues to use a `Provider`.
///
/// ### Display precision (Property 6)
///
/// The result text for each currency is produced by `value.toString()`
/// (canonical Dart double representation) so the displayed value is
/// exactly parseable by `double.parse`. The full-precision currency
/// formatter is intentionally **not** used here: `formatCurrency`
/// inserts thousands separators which would make the displayed value
/// non-parseable and break the conversion-arithmetic property.
class CurrencyConverterScreen extends StatefulWidget {
  /// Optional service injection point.
  ///
  /// When `null`, the screen resolves the service from the surrounding
  /// `Provider<CurrencyService>` — the pattern used in production.
  /// Tests should pass a fake service directly to avoid having to
  /// wrap the widget in a `Provider`.
  final CurrencyService? currencyService;

  const CurrencyConverterScreen({super.key, this.currencyService});

  @override
  State<CurrencyConverterScreen> createState() =>
      _CurrencyConverterScreenState();
}

class _CurrencyConverterScreenState extends State<CurrencyConverterScreen> {
  final TextEditingController _idrController = TextEditingController();

  /// True while a [CurrencyService.getRates] request is in flight.
  /// Drives the loading indicator and disables the Convert button
  /// (Req 6.10).
  bool _loading = false;

  /// The latest set of converted values keyed by currency code.
  /// `null` outside of the success state so the result rows are not
  /// rendered (Req 6.6, 6.7, 6.8).
  Map<String, double>? _converted;

  /// User-facing error message produced by a network or API failure.
  /// Rendered as a plain text line below the Convert button.
  String? _errorMessage;

  /// User-facing validation message produced by [validateIdr]. Wired
  /// into the IDR field's `errorText` so it appears inline under the
  /// input (Req 6.9).
  String? _validationMessage;

  /// Resolves the [CurrencyService] from the constructor argument or
  /// the surrounding `Provider`. `read` (rather than `watch`) is used
  /// because the service is a stable dependency — the screen does not
  /// need to rebuild when it changes.
  CurrencyService get _service =>
      widget.currencyService ?? context.read<CurrencyService>();

  @override
  void dispose() {
    _idrController.dispose();
    super.dispose();
  }

  Future<void> _convert() async {
    final raw = _idrController.text;
    final validationError = validateIdr(raw);
    if (validationError != null) {
      // Property 8 / Req 6.9: invalid input must NOT trigger a
      // service call. We update local state and return immediately.
      setState(() {
        _validationMessage = validationError;
        _errorMessage = null;
        _converted = null;
      });
      return;
    }

    setState(() {
      _validationMessage = null;
      _errorMessage = null;
      _converted = null;
      _loading = true;
    });

    try {
      final body = await _service.getRates();

      // The service returns the full decoded body. We only need
      // `conversion_rates`, and we tolerate missing entries by
      // skipping the currency rather than crashing — the test will
      // assert on the currencies that are present.
      final rates = body['conversion_rates'];
      final ratesMap = rates is Map<String, dynamic> ? rates : const {};

      final idr = double.parse(raw.trim());
      final results = <String, double>{};
      for (final c in kSupportedConversionCurrencies) {
        final r = ratesMap[c];
        if (r is num) {
          results[c] = idr * r.toDouble();
        }
      }

      if (!mounted) return;
      setState(() {
        _converted = results;
        _loading = false;
      });
    } on NoInternetException {
      // Req 6.6: distinguish offline from API failure.
      if (!mounted) return;
      setState(() {
        _errorMessage = 'No internet connection';
        _converted = null;
        _loading = false;
      });
    } on ApiFailureException {
      // Req 6.7 + 6.8: HTTP / parse / non-success result share the
      // same user-facing message.
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Failed to fetch exchange rates';
        _converted = null;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final converted = _converted;

    return Scaffold(
      appBar: AppBar(title: const Text('Currency Converter')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const Key('field-idr'),
              controller: _idrController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'IDR amount',
                border: const OutlineInputBorder(),
                errorText: _validationMessage,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('btn-convert'),
              // Req 6.10: while loading, the trigger is disabled.
              onPressed: _loading ? null : _convert,
              child: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Convert'),
            ),
            const SizedBox(height: 16),
            if (_errorMessage != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  _errorMessage!,
                  key: const Key('error-message'),
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            if (converted != null)
              // Render one row per supported currency, in declared
              // order, so widget tests can rely on a stable layout.
              ...kSupportedConversionCurrencies.map((c) {
                final value = converted[c];
                if (value == null) {
                  // Service returned a body without this currency.
                  // Render nothing rather than a placeholder so the
                  // arithmetic property is not violated by a stub.
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(c),
                      Text(
                        // `toString()` produces the canonical Dart
                        // representation that `double.parse` reads
                        // back exactly — required by Property 6's
                        // tolerance check. Do NOT use
                        // `formatCurrency` here: the thousands
                        // separator would break parsing.
                        value.toString(),
                        key: Key('result-$c'),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
