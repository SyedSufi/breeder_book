import 'package:flutter/material.dart';

import 'helpers.dart';

/// Outlined text / form field — shared chrome for all forms.
class AppTextField extends StatelessWidget {
  final TextEditingController? controller;
  final String label;
  final int maxLines;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final String? Function(String?)? validator;
  final bool enabled;
  final ValueChanged<String>? onChanged;

  const AppTextField({
    super.key,
    this.controller,
    required this.label,
    this.maxLines = 1,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.validator,
    this.enabled = true,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final decoration = InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
    );
    if (validator != null) {
      return TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        textCapitalization: textCapitalization,
        enabled: enabled,
        onChanged: onChanged,
        decoration: decoration,
        validator: validator,
      );
    }
    return TextField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      enabled: enabled,
      onChanged: onChanged,
      decoration: decoration,
    );
  }
}

/// Short list of choices (status, etc.). Looks like a dropdown but opens a bottom sheet.
class AppSelectField<T> extends StatelessWidget {
  final T? value;
  final String label;
  final List<SheetOption<T>> options;
  final ValueChanged<T>? onChanged;

  const AppSelectField({
    super.key,
    required this.value,
    required this.label,
    required this.options,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    String? current;
    for (final o in options) {
      if (o.value == value) current = o.label;
    }
    return InkWell(
      borderRadius: BorderRadius.circular(4),
      onTap: onChanged == null
          ? null
          : () async {
              final picked = await showOptionSheet<T>(
                context,
                title: label,
                options: options,
                selected: value,
              );
              if (picked != null) onChanged!(picked);
            },
      child: InputDecorator(
        isEmpty: false,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          floatingLabelBehavior: FloatingLabelBehavior.always,
          suffixIcon: const Icon(Icons.arrow_drop_down),
        ),
        child: Text(
          current ?? '',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ),
    );
  }
}

/// Read-only form field that opens a picker screen on tap.
class PickerFormField extends StatelessWidget {
  final String label;
  final String? valueText;
  final String hint;
  final VoidCallback? onTap;
  final String? Function(String?)? validator;

  const PickerFormField({
    super.key,
    required this.label,
    required this.valueText,
    this.hint = 'Select…',
    this.onTap,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasValue = valueText != null && valueText!.isNotEmpty;

    return FormField<String>(
      key: ValueKey<String?>(valueText),
      initialValue: valueText,
      validator: validator,
      builder: (state) {
        return InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(4),
          child: InputDecorator(
            // Keep label on the outline border so it never stacks on the hint.
            isEmpty: false,
            decoration: InputDecoration(
              labelText: label,
              border: const OutlineInputBorder(),
              floatingLabelBehavior: FloatingLabelBehavior.always,
              errorText: state.errorText,
              suffixIcon: const Icon(Icons.chevron_right),
            ),
            child: Text(
              hasValue ? valueText! : hint,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color:
                        hasValue ? scheme.onSurface : scheme.onSurfaceVariant,
                  ),
            ),
          ),
        );
      },
    );
  }
}
