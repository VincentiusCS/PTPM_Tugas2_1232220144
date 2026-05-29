import 'package:flutter/foundation.dart';

import '../models/transaction_model.dart';
import '../services/storage_service.dart';

/// Single source of truth for the in-memory list of [TransactionModel]s
/// shared by the Dashboard, History, and Transaction Detail screens
/// (Req 7.1).
///
/// Mutations are persisted via the injected [StorageService]; on
/// success the in-memory list is updated and `notifyListeners` fires
/// exactly once (Property 3). On a [StorageException] the in-memory
/// list is left unchanged, [lastError] is populated, and
/// `notifyListeners` is called so the UI can surface the error
/// (Req 3.7, Property 10).
class TransactionProvider extends ChangeNotifier {
  final StorageService _storage;
  final List<TransactionModel> _items = <TransactionModel>[];
  String? _lastError;

  TransactionProvider(this._storage);

  /// Read-only view of the currently held transactions.
  ///
  /// The returned list is unmodifiable; callers must mutate state
  /// through [add], [update], or [delete].
  List<TransactionModel> get items => List.unmodifiable(_items);

  /// The most recent storage error message, or `null` when the last
  /// mutation succeeded. Cleared via [clearError].
  String? get lastError => _lastError;

  /// Sum of `amount` for all held transactions whose `type == "Income"`
  /// (Req 7.3).
  double get totalIncome => _items
      .where((t) => t.type == 'Income')
      .fold<double>(0.0, (a, t) => a + t.amount);

  /// Sum of `amount` for all held transactions whose `type == "Expense"`
  /// (Req 7.4).
  double get totalExpense => _items
      .where((t) => t.type == 'Expense')
      .fold<double>(0.0, (a, t) => a + t.amount);

  /// `totalIncome - totalExpense` (Req 1.3, 7.5).
  double get balance => totalIncome - totalExpense;

  /// Loads every persisted transaction from the [StorageService] and
  /// replaces the in-memory list (Req 1.1, 3.4).
  Future<void> load() async {
    try {
      final loaded = await _storage.loadAll();
      _items
        ..clear()
        ..addAll(loaded);
      _lastError = null;
    } on StorageException catch (e) {
      _lastError = e.message;
    }
    notifyListeners();
  }

  /// Persists [t] and appends it to the in-memory list (Req 3.1).
  ///
  /// On a [StorageException] the in-memory list is left unchanged and
  /// [lastError] is set; the exception is not rethrown.
  Future<void> add(TransactionModel t) async {
    try {
      await _storage.write(t);
      _items.add(t);
      _lastError = null;
    } on StorageException catch (e) {
      _lastError = e.message;
    }
    notifyListeners();
  }

  /// Persists [t] (upsert by `id`) and replaces the matching in-memory
  /// entry, or appends if no entry with the same `id` exists
  /// (Req 3.2). On failure, [lastError] is set and `_items` is
  /// unchanged.
  Future<void> update(TransactionModel t) async {
    try {
      await _storage.write(t);
      final index = _items.indexWhere((e) => e.id == t.id);
      if (index >= 0) {
        _items[index] = t;
      } else {
        _items.add(t);
      }
      _lastError = null;
    } on StorageException catch (e) {
      _lastError = e.message;
    }
    notifyListeners();
  }

  /// Removes the transaction identified by [id] from storage and from
  /// the in-memory list (Req 3.3). On failure, [lastError] is set and
  /// `_items` is unchanged.
  Future<void> delete(String id) async {
    try {
      await _storage.delete(id);
      _items.removeWhere((t) => t.id == id);
      _lastError = null;
    } on StorageException catch (e) {
      _lastError = e.message;
    }
    notifyListeners();
  }

  /// Clears any pending error state. Notifies listeners only when the
  /// state actually changes so callers can safely invoke this from a
  /// `SnackBar` callback without triggering an extra rebuild.
  void clearError() {
    if (_lastError == null) return;
    _lastError = null;
    notifyListeners();
  }
}
