import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/transaction_model.dart';
import '../providers/transaction_provider.dart';
import '../utils/formatter.dart';
import '../utils/validators.dart';
import '../widgets/custom_text_field.dart';

/// Transaction_Detail_Screen: read-only view of a single
/// [TransactionModel] with edit and delete actions (Req 5).
///
/// The screen is opened from the History_Screen with the tapped
/// transaction passed via the [transaction] constructor parameter
/// (Req 4.4). It displays every field — amount, category, date, type,
/// and note — using the app-wide formatters (Req 5.1, Req 8.1, Req
/// 8.2). When the `note` is null or whitespace-only, a placeholder
/// "No note provided" is shown in its place (Req 5.2).
///
/// The screen subscribes to [TransactionProvider] via `context.watch`
/// so any in-place edit performed elsewhere is reflected immediately
/// (Req 7.2). The currently rendered transaction is always re-resolved
/// from the provider's `items` by `id`; if the entry has been removed
/// (for example, deleted on another screen), the screen falls back to
/// the original [transaction] passed to the constructor so the body
/// never disappears mid-build.
///
/// ### Actions
///
/// - **Edit** (Req 5.3, required): pushes [_EditTransactionScreen],
///   a form pre-populated with the current values. On valid submit
///   the screen calls [TransactionProvider.update] and pops back to
///   this screen, which then rebuilds with the updated values via
///   `context.watch`.
/// - **Delete** (Req 5.4, 5.5, required): shows an [AlertDialog]
///   confirmation. On confirm, the screen calls
///   [TransactionProvider.delete] and then pops back to the
///   History_Screen.
///
/// ### Testability hooks
///
/// Stable [Key]s expose the actionable surfaces for widget tests:
/// `btn-edit`, `btn-delete`, `btn-confirm-delete`, `btn-cancel-delete`,
/// and the read-only field labels are uniquely findable via their
/// label strings ("Amount", "Category", "Date", "Type", "Note").
class TransactionDetailScreen extends StatefulWidget {
  /// The transaction to display. The screen re-resolves the latest
  /// version from [TransactionProvider] on every build; this value is
  /// only used as the initial reference and as a fallback when the
  /// matching entry is no longer in the provider's list.
  final TransactionModel transaction;

  const TransactionDetailScreen({super.key, required this.transaction});

  @override
  State<TransactionDetailScreen> createState() =>
      _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends State<TransactionDetailScreen> {
  /// Re-resolves the currently displayed transaction from the
  /// provider's `items` so that an `update` performed via the edit
  /// flow is reflected here without an explicit refresh.
  ///
  /// If no entry with the matching `id` exists (e.g. deleted via a
  /// different surface), we fall back to the constructor-provided
  /// transaction so the screen stays renderable until the user pops.
  TransactionModel _resolveCurrent(BuildContext context) {
    final items = context.watch<TransactionProvider>().items;
    for (final t in items) {
      if (t.id == widget.transaction.id) return t;
    }
    return widget.transaction;
  }

  /// Pushes the edit screen for [t]. The edit screen handles its own
  /// `provider.update` call and pops itself; this screen rebuilds via
  /// `context.watch` afterwards.
  Future<void> _openEdit(BuildContext context, TransactionModel t) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => _EditTransactionScreen(transaction: t),
      ),
    );
  }

  /// Shows the delete-confirmation dialog. On confirm, calls
  /// [TransactionProvider.delete] and pops back to History_Screen
  /// (Req 5.4, Req 5.5). On cancel, the dialog is dismissed and
  /// nothing else happens.
  Future<void> _confirmDelete(
    BuildContext context,
    TransactionModel t,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete transaction?'),
        content: const Text(
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            key: const Key('btn-cancel-delete'),
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            key: const Key('btn-confirm-delete'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    if (!context.mounted) return;

    await context.read<TransactionProvider>().delete(t.id);
    if (!context.mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = _resolveCurrent(context);
    final hasNote = t.note != null && t.note!.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction Detail'),
        actions: [
          IconButton(
            key: const Key('btn-edit'),
            tooltip: 'Edit',
            icon: const Icon(Icons.edit),
            onPressed: () => _openEdit(context, t),
          ),
          IconButton(
            key: const Key('btn-delete'),
            tooltip: 'Delete',
            icon: const Icon(Icons.delete),
            onPressed: () => _confirmDelete(context, t),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _DetailRow(label: 'Amount', value: formatCurrency(t.amount)),
            _DetailRow(label: 'Category', value: t.category),
            _DetailRow(label: 'Date', value: formatDate(t.date)),
            _DetailRow(label: 'Type', value: t.type),
            _DetailRow(
              label: 'Note',
              value: hasNote ? t.note!.trim() : 'No note provided',
              isPlaceholder: !hasNote,
            ),
          ],
        ),
      ),
    );
  }
}

/// Single label/value row used by [TransactionDetailScreen]. Keeping
/// it private to this file avoids leaking presentational scaffolding
/// into the broader widget set.
class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isPlaceholder;

  const _DetailRow({
    required this.label,
    required this.value,
    this.isPlaceholder = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontStyle:
                  isPlaceholder ? FontStyle.italic : FontStyle.normal,
              color: isPlaceholder
                  ? theme.colorScheme.onSurfaceVariant
                  : theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

/// Edit form for an existing [TransactionModel].
///
/// Mirrors `AddTransactionScreen` field-for-field: same controls, same
/// validators, same submit-time validation order (amount → category →
/// date → type). The only differences are:
///
/// 1. The form is pre-populated from the [transaction] passed to the
///    constructor.
/// 2. On submit, a new [TransactionModel] is built that **preserves
///    the original `id`** and is forwarded to
///    [TransactionProvider.update] (Req 5.3, Req 3.2). This guarantees
///    the persistence layer overwrites the stored record by id rather
///    than appending a new entry.
/// 3. After a successful update, the screen pops itself; the parent
///    [TransactionDetailScreen] rebuilds via `context.watch` and
///    reflects the new values.
///
/// ### Testability hooks
///
/// Each control carries an `*-edit` suffixed [Key] to keep the keys
/// disjoint from `AddTransactionScreen`'s keys (so cross-screen
/// widget tests can disambiguate): `field-amount-edit`,
/// `field-category-edit`, `field-date-edit`, `field-type-edit`,
/// `field-note-edit`, `btn-update`.
class _EditTransactionScreen extends StatefulWidget {
  final TransactionModel transaction;

  const _EditTransactionScreen({
    required this.transaction,
  });

  @override
  State<_EditTransactionScreen> createState() =>
      _EditTransactionScreenState();
}

class _EditTransactionScreenState extends State<_EditTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountCtrl;
  late final TextEditingController _noteCtrl;

  late String? _category;
  late String? _type;
  late DateTime? _date;
  // Date validation message tracked manually for the same reason as on
  // AddTransactionScreen: the date control is not a `TextFormField`.
  String? _dateError;

  @override
  void initState() {
    super.initState();
    final t = widget.transaction;
    _amountCtrl = TextEditingController(text: _formatAmountForEditing(t.amount));
    _noteCtrl = TextEditingController(text: t.note ?? '');
    _category = t.category;
    _type = t.type;
    _date = t.date;
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  /// Formats [amount] for the editable field. We avoid the locale-aware
  /// currency formatter here because the user is editing a raw numeric
  /// value that must round-trip through `double.parse`. Trailing
  /// `.0` from integer-valued doubles is stripped so editing a
  /// transaction whose amount is `12.0` shows `12` rather than `12.0`.
  String _formatAmountForEditing(double amount) {
    if (amount == amount.truncateToDouble() && amount.isFinite) {
      return amount.toStringAsFixed(0);
    }
    return amount.toString();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (!mounted) return;
    if (picked != null) {
      setState(() {
        _date = picked;
        _dateError = null;
      });
    }
  }

  Future<void> _submit() async {
    final dateMessage = validateDate(_date);
    setState(() => _dateError = dateMessage);

    final formValid = _formKey.currentState?.validate() ?? false;
    if (!formValid || dateMessage != null) return;

    final amount = double.parse(_amountCtrl.text.trim());
    final noteRaw = _noteCtrl.text.trim();
    final note = noteRaw.isEmpty ? null : noteRaw;

    // Preserve the original `id` so StorageService.write() upserts the
    // existing record by id (Req 3.2).
    final updated = TransactionModel(
      id: widget.transaction.id,
      amount: amount,
      category: _category!,
      date: _date!,
      type: _type!,
      note: note,
    );

    await context.read<TransactionProvider>().update(updated);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Transaction')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CustomTextField(
                key: const Key('field-amount-edit'),
                label: 'Amount',
                controller: _amountCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: validateAmount,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                key: const Key('field-category-edit'),
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                ),
                items: kCategorySet
                    .map((c) =>
                        DropdownMenuItem<String>(value: c, child: Text(c)))
                    .toList(growable: false),
                onChanged: (v) => setState(() => _category = v),
                validator: validateCategory,
              ),
              const SizedBox(height: 16),
              InkWell(
                key: const Key('field-date-edit'),
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Date',
                    border: const OutlineInputBorder(),
                    errorText: _dateError,
                  ),
                  child: Text(
                    _date == null ? 'Select date' : formatDate(_date!),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                key: const Key('field-type-edit'),
                initialValue: _type,
                decoration: const InputDecoration(
                  labelText: 'Type',
                  border: OutlineInputBorder(),
                ),
                items: kTransactionTypes
                    .map((t) =>
                        DropdownMenuItem<String>(value: t, child: Text(t)))
                    .toList(growable: false),
                onChanged: (v) => setState(() => _type = v),
                validator: validateType,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                key: const Key('field-note-edit'),
                label: 'Note (optional)',
                controller: _noteCtrl,
              ),
              const SizedBox(height: 24),
              FilledButton(
                key: const Key('btn-update'),
                onPressed: _submit,
                child: const Text('Update'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
