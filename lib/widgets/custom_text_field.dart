import 'package:flutter/material.dart';

/// Reusable wrapper around `TextFormField` that gives every form across
/// the app a consistent label + outlined-border style (Req 2.1).
///
/// Exposes only the parameters the screens need: a [label] for the
/// floating label, an optional [controller], an optional [keyboardType]
/// (e.g. numeric for amount inputs), an optional [validator] for use
/// inside a `Form`, and an optional [onChanged] callback.
class CustomTextField extends StatelessWidget {
  final String label;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final void Function(String)? onChanged;

  const CustomTextField({
    super.key,
    required this.label,
    this.controller,
    this.keyboardType,
    this.validator,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    );
  }
}
