import 'package:hive_flutter/hive_flutter.dart';

import '../models/transaction_model.dart';

/// Name of the Hive box used by [HiveStorageService] to persist
/// transactions on disk.
const String kTransactionsBoxName = 'transactions';

/// Abstraction over the local persistence layer for [TransactionModel]s.
///
/// Implementations are expected to provide a Persistent store that
/// survives app close, app kill, and device restart (Req 3.6).
///
/// All read and write operations MUST surface failures to the caller as
/// a [StorageException] rather than silently dropping data (Req 3.7).
abstract class StorageService {
  /// Initializes the underlying storage (open boxes, register adapters,
  /// etc.). MUST be called before any other method.
  Future<void> init();

  /// Returns every persisted [TransactionModel].
  ///
  /// Order is unspecified; callers that need ordering must sort.
  Future<List<TransactionModel>> loadAll();

  /// Creates a new record or overwrites the existing one with the same
  /// [TransactionModel.id] (upsert).
  Future<void> write(TransactionModel t);

  /// Removes the record with the given [id]. Deleting a missing id is a
  /// no-op (Hive's `box.delete` does not throw for unknown keys).
  Future<void> delete(String id);

  /// Releases any resources held by the underlying store.
  Future<void> close();
}

/// Error type raised by [StorageService] implementations when an
/// underlying read/write operation fails.
///
/// Carries a human-readable [message] and optionally the original
/// [cause] for debugging.
class StorageException implements Exception {
  final String message;
  final Object? cause;

  StorageException(this.message, [this.cause]);

  @override
  String toString() => message;
}

/// Hive-backed implementation of [StorageService].
///
/// Persists [TransactionModel]s in a `Box<TransactionModel>` keyed by
/// each transaction's `id`. The generated `TransactionModelAdapter`
/// (typeId 0) is registered exactly once during [init].
///
/// For testing, callers may bypass [init] and inject a pre-opened box
/// via [HiveStorageService.withBox].
class HiveStorageService implements StorageService {
  Box<TransactionModel>? _box;

  /// Production constructor. Call [init] before using the service.
  HiveStorageService();

  /// Test-only constructor that accepts a pre-opened [box]. The
  /// resulting service skips Hive initialization and adapter
  /// registration in [init].
  HiveStorageService.withBox(Box<TransactionModel> box) : _box = box;

  /// Returns the underlying box, or throws a [StorageException] if the
  /// service has not been initialized yet.
  Box<TransactionModel> _requireBox() {
    final box = _box;
    if (box == null) {
      throw StorageException(
        'StorageService has not been initialized; call init() first.',
      );
    }
    return box;
  }

  @override
  Future<void> init() async {
    if (_box != null) {
      // Already initialized (e.g. via withBox or a prior init call).
      return;
    }
    try {
      await Hive.initFlutter();
      if (!Hive.isAdapterRegistered(0)) {
        Hive.registerAdapter(TransactionModelAdapter());
      }
      _box = await Hive.openBox<TransactionModel>(kTransactionsBoxName);
    } catch (e) {
      throw StorageException('Failed to initialize storage: $e', e);
    }
  }

  @override
  Future<List<TransactionModel>> loadAll() async {
    final box = _requireBox();
    try {
      return box.values.toList(growable: false);
    } catch (e) {
      throw StorageException('Failed to load transactions: $e', e);
    }
  }

  @override
  Future<void> write(TransactionModel t) async {
    final box = _requireBox();
    try {
      await box.put(t.id, t);
    } catch (e) {
      throw StorageException(
        'Failed to write transaction ${t.id}: $e',
        e,
      );
    }
  }

  @override
  Future<void> delete(String id) async {
    final box = _requireBox();
    try {
      await box.delete(id);
    } catch (e) {
      throw StorageException('Failed to delete transaction $id: $e', e);
    }
  }

  @override
  Future<void> close() async {
    final box = _box;
    if (box == null) return;
    try {
      await box.close();
    } catch (e) {
      throw StorageException('Failed to close storage: $e', e);
    } finally {
      _box = null;
    }
  }
}
