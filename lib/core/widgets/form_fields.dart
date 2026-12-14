import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/lucide_icons.dart';
import 'helpers.dart';

// Form building blocks from the Figma "Add Bird" screens: a card per section,
// the label sits ABOVE a 52 px white field, errors turn the border red.

/// White bordered card with a 16 px bold title and its fields.
class FormSection extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const FormSection({super.key, required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    // Plain section: a quiet label over the fields, no card around them.
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context)
              .textTheme
              .labelLarge
              ?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          children[i],
        ],
      ],
    );
  }
}

/// 12 px semibold label above a field ("Ring number *").
class FieldLabel extends StatelessWidget {
  final String text;

  const FieldLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          text,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(height: 1.5),
        ),
      );
}

/// Muted helper line under a field or section.
class FieldHint extends StatelessWidget {
  final String text;

  const FieldHint(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
      );
}

/// Text input with the label above it.
class AppTextField extends StatelessWidget {
  final TextEditingController? controller;
  final String label;
  final String? hint;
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
    this.hint,
    this.maxLines = 1,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.validator,
    this.enabled = true,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final notes = maxLines > 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label.isNotEmpty) FieldLabel(label),
        TextFormField(
          controller: controller,
          minLines: notes ? maxLines : 1,
          maxLines: maxLines,
          keyboardType: keyboardType,
          textCapitalization: textCapitalization,
          enabled: enabled,
          onChanged: onChanged,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            constraints: BoxConstraints(minHeight: notes ? 96 : 52),
          ),
        ),
      ],
    );
  }
}

/// The look shared by dropdown-style fields: value (or hint) + trailing icon.
class _FieldBox extends StatelessWidget {
  final String? valueText;
  final String hint;
  final bool hasError;
  final IconData trailing;
  final VoidCallback? onTap;
  final VoidCallback? onTrailingTap;

  const _FieldBox({
    required this.valueText,
    required this.hint,
    required this.trailing,
    this.hasError = false,
    this.onTap,
    this.onTrailingTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final has = valueText != null && valueText!.isNotEmpty;
    final text = Theme.of(context).textTheme.bodyMedium;
    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(AppRadii.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.md),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.md),
            border: Border.all(
              color: hasError ? scheme.error : Theme.of(context).dividerColor,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  has ? valueText! : hint,
                  style: text?.copyWith(
                    color: has ? scheme.onSurface : scheme.onSurfaceVariant,
                  ),
                ),
              ),
              InkResponse(
                onTap: onTrailingTap ?? onTap,
                radius: 20,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(trailing, size: 20, color: scheme.primary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Short list of choices (status, filters...). Looks like a dropdown but
/// opens a bottom sheet.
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label),
        _FieldBox(
          valueText: current,
          hint: '',
          trailing: LucideIcons.chevronDown,
          onTap: onChanged == null
              ? null
              : () async {
                  final picked = await showOptionSheet<T>(
                    context,
                    title: label.replaceAll(' *', ''),
                    options: options,
                    selected: value,
                  );
                  if (picked != null) onChanged!(picked);
                },
        ),
      ],
    );
  }
}

/// Read-only field that opens a picker on tap. With [onClear] and a value the
/// chevron becomes an x.
class PickerFormField extends StatelessWidget {
  final String label;
  final String? valueText;
  final String hint;
  final VoidCallback? onTap;
  final VoidCallback? onClear;
  final String? Function(String?)? validator;

  const PickerFormField({
    super.key,
    required this.label,
    required this.valueText,
    this.hint = 'Select',
    this.onTap,
    this.onClear,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final has = valueText != null && valueText!.isNotEmpty;
    return FormField<String>(
      key: ValueKey<String?>(valueText),
      initialValue: valueText,
      validator: validator,
      builder: (state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (label.isNotEmpty) FieldLabel(label),
            _FieldBox(
              valueText: valueText,
              hint: hint,
              hasError: state.hasError,
              trailing: has && onClear != null
                  ? LucideIcons.x
                  : LucideIcons.chevronDown,
              onTap: onTap,
              onTrailingTap: has && onClear != null ? onClear : onTap,
            ),
            if (state.hasError)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  state.errorText!,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: scheme.error),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Pale pill choices (gender). The chosen one shows a check mark.
class AppChoiceChips<T> extends StatelessWidget {
  final List<SheetOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;

  const AppChoiceChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final o in options)
          InkWell(
            borderRadius: BorderRadius.circular(AppRadii.pill),
            onTap: () => onChanged(o.value),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (o.value == selected) ...[
                    Icon(LucideIcons.check,
                        size: 14, color: scheme.onPrimaryContainer),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    o.label,
                    style: Theme.of(context)
                        .textTheme
                        .labelMedium
                        ?.copyWith(color: scheme.onPrimaryContainer),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
