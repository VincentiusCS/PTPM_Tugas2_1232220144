import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// Abstraction over the exchange-rate provider.
///
/// Implementations fetch the latest IDR-based exchange rates and return
/// the parsed JSON body. The service intentionally returns the entire
/// decoded map (rather than only `conversion_rates`) so callers can
/// inspect provider metadata such as `result` or `time_last_update_*`.
///
/// Failures are surfaced as one of the dedicated exception types
/// declared in this file:
///
/// * [NoInternetException] — no usable network at request time.
/// * [ApiFailureException] — HTTP/transport/parse error or a body that
///   does not report `"result": "success"`.
abstract class CurrencyService {
  /// Fetches the latest IDR-based exchange rates and returns the parsed
  /// JSON body. See [CurrencyService] for the failure contract.
  Future<Map<String, dynamic>> getRates();
}

/// Raised when the request cannot reach the exchange-rate provider
/// because the device has no usable network connection.
///
/// The UI layer maps this exception to the user-facing message
/// "No internet connection" (Req 6.6).
class NoInternetException implements Exception {
  final String message;

  NoInternetException(this.message);

  @override
  String toString() => message;
}

/// Raised when the request reaches the provider but the response is
/// not a usable success payload.
///
/// Covers three failure modes:
///
/// 1. Non-2xx HTTP status (Req 6.7).
/// 2. A body that cannot be parsed as JSON (Req 6.7).
/// 3. A body whose `result` field is not equal to `"success"` (Req 6.8).
///
/// The UI layer maps this exception to the user-facing message
/// "Failed to fetch exchange rates".
class ApiFailureException implements Exception {
  final String message;

  ApiFailureException(this.message);

  @override
  String toString() => message;
}

/// HTTP-backed implementation of [CurrencyService] that calls the
/// ExchangeRate-API IDR endpoint.
///
/// The [http.Client] is injected so tests can substitute a
/// [http.testing.MockClient] without touching the network.
class HttpCurrencyService implements CurrencyService {
  /// ExchangeRate-API endpoint for IDR-based conversion rates.
  ///
  /// Exposed as a public constant so tests can match against it when
  /// driving a mocked [http.Client].
  static const String endpoint =
      'https://v6.exchangerate-api.com/v6/1b48f22e684e2efedbcad672/latest/IDR';

  final http.Client _client;

  HttpCurrencyService(this._client);

  @override
  Future<Map<String, dynamic>> getRates() async {
    final http.Response resp;
    try {
      resp = await _client.get(Uri.parse(endpoint));
    } on SocketException catch (e) {
      // No usable network — Req 6.6.
      throw NoInternetException(
        e.message.isEmpty ? 'No internet connection' : e.message,
      );
    } on http.ClientException catch (e) {
      // The `http` package occasionally wraps low-level socket errors
      // in a generic ClientException. Treat the well-known network
      // signatures as no-internet and fall back to an API failure for
      // anything else, so a transport problem is never silently
      // misreported as a successful response.
      if (_looksLikeNetworkError(e.message)) {
        throw NoInternetException(e.message);
      }
      throw ApiFailureException('transport error: ${e.message}');
    }

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      // Non-2xx — Req 6.7.
      throw ApiFailureException('HTTP ${resp.statusCode}');
    }

    final Map<String, dynamic> body;
    try {
      final decoded = jsonDecode(resp.body);
      if (decoded is! Map<String, dynamic>) {
        throw ApiFailureException('parse error: body is not a JSON object');
      }
      body = decoded;
    } on FormatException catch (e) {
      // Unparseable body — Req 6.7.
      throw ApiFailureException('parse error: ${e.message}');
    }

    if (body['result'] != 'success') {
      // Provider reported a non-success result — Req 6.8.
      throw ApiFailureException('result=${body['result']}');
    }

    return body;
  }

  /// Heuristic for detecting socket-level errors that the `http`
  /// package may surface as a [http.ClientException]. Matching is
  /// case-insensitive and intentionally conservative: when in doubt,
  /// the caller will fall through to [ApiFailureException].
  static bool _looksLikeNetworkError(String message) {
    final lower = message.toLowerCase();
    return lower.contains('socket') ||
        lower.contains('failed host lookup') ||
        lower.contains('network is unreachable') ||
        lower.contains('connection refused') ||
        lower.contains('connection closed') ||
        lower.contains('connection reset');
  }
}
