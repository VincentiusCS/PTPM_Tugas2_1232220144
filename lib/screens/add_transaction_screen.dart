import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/transaction_model.dart';
import '../providers/transaction_provider.dart';
import '../utils/formatter.dart';
import '../utils/validators.dart';
import '../widgets/custom_text_field.dart';

/// Screen for creating a new [TransactionModel] (Req 2).
///
/// Presents input controls for amount, category, date, transaction
/// type, and an optional note (Req 2.1). Each control is wired to its
/// corresponding validator from `lib/utils/validators.dart` so the
/// exact validation messages required by Req 2.6–2.10 are surfaced
/// inline. The field order — amount, category, date, type, note —
/// matches the validation order so when multiple fields are missing
/// the user sees the first failing field's message at the top of the
/// form (Property 9).
///
/// On a successful submit, the screen builds a [TransactionModel] with
/// a unique `id` (microsecond-resolution timestamp), persists it
/// through [TransactionProvider.add], and pops back to the Dashboard
/// (Req 2.5, 2.12).
///
/// ### Testability hooks
///
/// Each form control and the save button carry a stable [Key] so widget
/// tests can locate them without relying on z-order or label strings:
/// `field-amount`, `field-category`, `field-date`, `field-type`,
/// `field-note`, and `btn-save`.
///
/// The optional [datePicker] parameter lets tests bypass the real
/// `showDatePicker` modal dialog. When supplied, tapping the date
/// field invokes `datePicker(context, currentDate)` instead of
/// `showDatePicker`. Production callers should leave it `null`.
class AddTransactionScreen extends StatefulWidget {
  /// Optional injection point for the date-selection flow.
  ///
  /// When `null` (the default), tapping the date field shows the
  /// standard Material `showDatePicker` dialog. Tests can pass a
  /// function that returns a [DateTime] (or `null` to simulate the
  /// user dismissing the picker) without having to drive the dialog.
  final Future<DateTime?> Function(BuildContext context, DateTime? initial)?
      datePicker;

  const AddTransactionScreen({super.key, this.datePicker});

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  String? _category;
  String? _type;
  DateTime? _date;
  // Date is not a `TextFormField`, so we track its validation message
  // manually and feed it through an `InputDecorator.errorText` so the
  // exact Req 2.9 message ("Date is required") is rendered inside the
  // form like every other field.
  String? _dateError;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final injected = widget.datePicker;
    final picked = injected != null
        ? await injected(context, _date)
        : await showDatePicker(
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
    // Validate the date separately so its message participates in the
    // same submission cycle as the form-managed validators.
    final dateMessage = validateDate(_date);
    setState(() => _dateError = dateMessage);

    final formValid = _formKey.currentState?.validate() ?? false;
    if (!formValid || dateMessage != null) return;

    final amount = double.parse(_amountCtrl.text.trim());
    final noteRaw = _noteCtrl.text.trim();
    final note = noteRaw.isEmpty ? null : noteRaw;

    final t = TransactionModel(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      amount: amount,
      category: _category!,
      date: _date!,
      type: _type!,
      note: note,
    );

    await context.read<TransactionProvider>().add(t);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Transaction')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CustomTextField(
                key: const Key('field-amount'),
                label: 'Amount',
                controller: _amountCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: validateAmount,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                key: const Key('field-category'),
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
                key: const Key('field-date'),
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
                key: const Key('field-type'),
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
                key: const Key('field-note'),
                label: 'Note (optional)',
                controller: _noteCtrl,
              ),
              const SizedBox(height: 24),
              FilledButton(
                key: const Key('btn-save'),
                onPressed: _submit,
                child: const Text('Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
