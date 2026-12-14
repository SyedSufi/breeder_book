import 'dart:io';

import 'package:flutter/material.dart';

import '../db/repository.dart';
import '../models/models.dart';
import '../services/photo_store.dart';
import '../theme/app_theme.dart';
import '../theme/lucide_icons.dart';
import '../utils.dart';

Color genderColor(String gender) {
  switch (gender) {
    case 'male':
      return Colors.blue;
    case 'female':
      return Colors.pink;
    default:
      return Colors.grey;
  }
}

IconData genderIcon(String gender) {
  switch (gender) {
    case 'male':
      return Icons.male;
    case 'female':
      return Icons.female;
    default:
      return Icons.help_outline;
  }
}

/// "Budgerigar · Opaline · Male · 2y 3m"
String birdSubtitle(Bird b) {
  final parts = <String>[
    if (b.speciesName != null) b.speciesName!,
    if (b.mutationName != null) b.mutationName!,
    if (b.gender != 'unknown') cap(b.gender),
    if (ageText(b.hatchDate).isNotEmpty) ageText(b.hatchDate),
  ];
  return parts.join(' · ');
}

void snack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Rounded-square bird photo (64 px in list rows); pale tile with the bird
/// mark when there is no photo.
class BirdPhoto extends StatelessWidget {
  final Bird bird;
  final double size;

  const BirdPhoto({super.key, required this.bird, this.size = 64});

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadii.md);
    if (PhotoStore.exists(bird.photoFile)) {
      return ClipRRect(
        borderRadius: radius,
        child: Image.file(
          File(PhotoStore.pathOf(bird.photoFile!)),
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      );
    }
    final accent = speciesAccent(context, bird.speciesName);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.16),
        borderRadius: radius,
      ),
      child: Icon(LucideIcons.bird, size: size * 0.5, color: accent),
    );
  }
}

class BirdAvatar extends StatelessWidget {
  final Bird bird;
  final double radius;

  const BirdAvatar({super.key, required this.bird, this.radius = 24});

  @override
  Widget build(BuildContext context) {
    final color = genderColor(bird.gender);
    if (PhotoStore.exists(bird.photoFile)) {
      return CircleAvatar(
        radius: radius,
        backgroundImage: FileImage(File(PhotoStore.pathOf(bird.photoFile!))),
      );
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: color.withValues(alpha: 0.15),
      child: Icon(Icons.flutter_dash, color: color, size: radius * 1.1),
    );
  }
}

/// Shared modal bottom sheet used for every popup in the app (no dialogs).
/// Lifts above the keyboard and scrolls if the content is tall.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: builder(ctx),
        ),
      ),
    ),
  );
}

/// One row in [showOptionSheet].
class SheetOption<T> {
  final T value;
  final String label;
  final IconData? icon;
  final bool destructive;

  const SheetOption({
    required this.value,
    required this.label,
    this.icon,
    this.destructive = false,
  });
}

/// Replaces popup / dropdown menus: a list of choices in a bottom sheet.
/// Returns the tapped value, or null if dismissed. [selected] gets a check mark.
Future<T?> showOptionSheet<T>(
  BuildContext context, {
  String? title,
  required List<SheetOption<T>> options,
  T? selected,
}) {
  return showAppSheet<T>(
    context,
    builder: (ctx) {
      final scheme = Theme.of(ctx).colorScheme;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            _SheetTitle(title),
            const SizedBox(height: 8),
          ],
          for (final o in options)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: o.icon == null
                  ? null
                  : Icon(o.icon, color: o.destructive ? scheme.error : null),
              title: Text(
                o.label,
                style: o.destructive ? TextStyle(color: scheme.error) : null,
              ),
              trailing: o.value == selected
                  ? Icon(Icons.check, color: scheme.primary)
                  : null,
              onTap: () => Navigator.pop(ctx, o.value),
            ),
        ],
      );
    },
  );
}

class _SheetTitle extends StatelessWidget {
  final String text;

  const _SheetTitle(this.text);

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: Theme.of(context)
            .textTheme
            .titleLarge
            ?.copyWith(fontWeight: FontWeight.w700),
      );
}

/// Cancel (outlined) + primary (filled) buttons side by side.
class _SheetButtons extends StatelessWidget {
  final String okText;
  final VoidCallback onOk;
  final VoidCallback? onCancel;

  const _SheetButtons({
    required this.okText,
    required this.onOk,
    this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (onCancel != null) ...[
          Expanded(
            child: OutlinedButton(
              onPressed: onCancel,
              child: const Text('Cancel'),
            ),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: FilledButton(onPressed: onOk, child: Text(okText)),
        ),
      ],
    );
  }
}

/// Date chosen in a bottom sheet calendar. Returns ISO `yyyy-MM-dd` or null.
Future<String?> pickDateIso(BuildContext context, {String? initial}) {
  final first = DateTime(1990);
  final last = DateTime.now().add(const Duration(days: 365));
  var init = parseIso(initial) ?? DateTime.now();
  if (init.isBefore(first)) init = first;
  if (init.isAfter(last)) init = last;
  return showAppSheet<String>(
    context,
    builder: (_) => _DateSheet(initial: init, first: first, last: last),
  );
}

class _DateSheet extends StatefulWidget {
  final DateTime initial;
  final DateTime first;
  final DateTime last;

  const _DateSheet({
    required this.initial,
    required this.first,
    required this.last,
  });

  @override
  State<_DateSheet> createState() => _DateSheetState();
}

class _DateSheetState extends State<_DateSheet> {
  late DateTime _picked = widget.initial;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SheetTitle('Select date'),
        const SizedBox(height: 4),
        CalendarDatePicker(
          initialDate: widget.initial,
          firstDate: widget.first,
          lastDate: widget.last,
          onDateChanged: (d) => _picked = d,
        ),
        const SizedBox(height: 8),
        _SheetButtons(
          okText: 'OK',
          onCancel: () => Navigator.pop(context),
          onOk: () => Navigator.pop(context, toIso(_picked)),
        ),
      ],
    );
  }
}

/// One text field in a bottom sheet. Returns the trimmed text (null if empty/cancelled).
Future<String?> promptText(
  BuildContext context, {
  required String title,
  String? label,
  String? initial,
}) async {
  final result = await showAppSheet<String>(
    context,
    builder: (_) => _PromptSheet(title: title, label: label, initial: initial),
  );
  if (result == null || result.isEmpty) return null;
  return result;
}

/// Owns its controller so it is not disposed while the sheet animates out.
class _PromptSheet extends StatefulWidget {
  final String title;
  final String? label;
  final String? initial;

  const _PromptSheet({required this.title, this.label, this.initial});

  @override
  State<_PromptSheet> createState() => _PromptSheetState();
}

class _PromptSheetState extends State<_PromptSheet> {
  late final TextEditingController _ctrl =
      TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() => Navigator.pop(context, _ctrl.text.trim());

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SheetTitle(widget.title),
        const SizedBox(height: 16),
        TextField(
          controller: _ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
          decoration: InputDecoration(labelText: widget.label),
        ),
        const SizedBox(height: 20),
        _SheetButtons(
          okText: 'OK',
          onCancel: () => Navigator.pop(context),
          onOk: _submit,
        ),
      ],
    );
  }
}

/// Yes/no question in a bottom sheet. Dismissing it counts as "no".
/// [destructive] stacks a red primary button above a pale "keep" button, as
/// in the design's Delete / Discard screens.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  String okText = 'OK',
  String cancelText = 'Cancel',
  bool destructive = false,
}) async {
  final result = await showAppSheet<bool>(
    context,
    builder: (ctx) {
      final scheme = Theme.of(ctx).colorScheme;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SheetTitle(title),
          const SizedBox(height: 10),
          Text(message, style: Theme.of(ctx).textTheme.bodyLarge),
          const SizedBox(height: 20),
          if (destructive) ...[
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: scheme.error,
                foregroundColor: scheme.onError,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(okText),
            ),
            const SizedBox(height: 8),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: scheme.primaryContainer,
                foregroundColor: scheme.onPrimaryContainer,
              ),
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(cancelText),
            ),
          ] else
            _SheetButtons(
              okText: okText,
              onCancel: () => Navigator.pop(ctx, false),
              onOk: () => Navigator.pop(ctx, true),
            ),
        ],
      );
    },
  );
  return result ?? false;
}

/// Message with a single OK button, in a bottom sheet.
Future<void> showInfoSheet(
  BuildContext context, {
  required String title,
  required String message,
  String okText = 'OK',
}) {
  return showAppSheet<void>(
    context,
    builder: (ctx) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SheetTitle(title),
        const SizedBox(height: 10),
        Text(message, style: Theme.of(ctx).textTheme.bodyLarge),
        const SizedBox(height: 20),
        _SheetButtons(okText: okText, onOk: () => Navigator.pop(ctx)),
      ],
    ),
  );
}

/// Asks for a species name + incubation days in a bottom sheet. Returns the
/// new species id (or null if cancelled).
Future<int?> addSpeciesSheet(BuildContext context, Repo repo) async {
  final result = await showAppSheet<({String name, int days})>(
    context,
    builder: (_) => const _NewSpeciesSheet(),
  );
  if (result == null || result.name.isEmpty) return null;
  return repo.addSpecies(result.name, result.days);
}

/// Owns text controllers so they are not disposed while the sheet animates out.
class _NewSpeciesSheet extends StatefulWidget {
  const _NewSpeciesSheet();

  @override
  State<_NewSpeciesSheet> createState() => _NewSpeciesSheetState();
}

class _NewSpeciesSheetState extends State<_NewSpeciesSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _daysCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController();
    _daysCtrl = TextEditingController(text: '18');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _daysCtrl.dispose();
    super.dispose();
  }

  String? _nameError;
  String? _daysError;

  void _submit() {
    final name = _nameCtrl.text.trim();
    final days = int.tryParse(_daysCtrl.text.trim());
    setState(() {
      _nameError = name.isEmpty ? 'Species name is required' : null;
      _daysError =
          days == null || days < 5 || days > 60 ? 'Enter 5 to 60 days' : null;
    });
    if (_nameError != null || _daysError != null) return;
    Navigator.pop(context, (name: name, days: days!));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SheetTitle('New species'),
        const SizedBox(height: 16),
        TextField(
          controller: _nameCtrl,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            errorText: _nameError,
            labelText: 'Species name *',
            border: const OutlineInputBorder(),
            floatingLabelBehavior: FloatingLabelBehavior.always,
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _daysCtrl,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
          decoration: InputDecoration(
            errorText: _daysError,
            labelText: 'Incubation days *',
            helperText: 'Used to show the expected hatch date',
            border: const OutlineInputBorder(),
            floatingLabelBehavior: FloatingLabelBehavior.always,
          ),
        ),
        const SizedBox(height: 20),
        _SheetButtons(
          okText: 'Save species',
          onCancel: () => Navigator.pop(context),
          onOk: _submit,
        ),
      ],
    );
  }
}

/// White surface card with a 1 px border (Figma "Bird row" / list cards).
class AppSurfaceCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? margin;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;

  const AppSurfaceCard({
    super.key,
    required this.child,
    this.margin,
    this.padding,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(16);
    final content =
        padding == null ? child : Padding(padding: padding!, child: child);

    return Container(
      margin: margin ?? EdgeInsets.zero,
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Material(
        color: scheme.surface,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: onTap == null
            ? content
            : InkWell(onTap: onTap, borderRadius: radius, child: content),
      ),
    );
  }
}

/// Empty state from the design: 96 px pale tile with an icon, bold title,
/// muted message and an optional text action.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String? title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.title,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(32),
            ),
            child: Icon(icon, size: 48, color: scheme.primary),
          ),
          const SizedBox(height: 16),
          if (title != null) ...[
            Text(title!,
                textAlign: TextAlign.center, style: text.headlineSmall),
            const SizedBox(height: 16),
          ],
          Text(
            message,
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 16),
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}

/// Friendly load-error body (Figma "Records unavailable"): never implies
/// data was lost; optional retry and "restore a backup" actions.
class ErrorState extends StatelessWidget {
  final VoidCallback? onRetry;
  final VoidCallback? onRestore;

  const ErrorState({super.key, this.onRetry, this.onRestore});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Icon(LucideIcons.database, size: 40, color: scheme.primary),
            ),
            const SizedBox(height: 16),
            Text(
              "Couldn't open your record book",
              textAlign: TextAlign.center,
              style: text.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Your data has not been deleted. Close and reopen the app, or try loading again.',
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
            if (onRestore != null) ...[
              const SizedBox(height: 16),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: scheme.primaryContainer,
                  foregroundColor: scheme.onPrimaryContainer,
                ),
                onPressed: onRestore,
                child: const Text('Choose a backup to restore'),
              ),
            ],
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              FilledButton(
                onPressed: onRetry,
                child: const Text('Try again'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Status label. Default is the Figma pale/dark chip; pass [color] only for a
/// tinted semantic chip (e.g. gender).
class StatusChip extends StatelessWidget {
  final String text;
  final Color? color;

  const StatusChip({super.key, required this.text, this.color});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = color == null
        ? scheme.primaryContainer
        : color!.withValues(alpha: 0.12);
    // Lighten the accent on dark surfaces so the label stays readable.
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = color == null
        ? scheme.onPrimaryContainer
        : (dark ? Color.lerp(color, Colors.white, 0.45)! : color!);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(color: ink),
      ),
    );
  }
}

/// Chip colour per bird status; null = the default brand teal (active).
Color? birdStatusColor(String status) {
  switch (status) {
    case 'breeding':
      return const Color(0xFFD97706); // amber: in season
    case 'sold':
      return const Color(0xFF2563EB);
    case 'dead':
      return const Color(0xFFB73D3A);
    default:
      return null;
  }
}

/// Soft accent per species so lists are easier to scan. Stable: derived from
/// the species name, never stored.
Color speciesAccent(BuildContext context, String? name) {
  if (name == null || name.isEmpty) return Theme.of(context).colorScheme.primary;
  const palette = <Color>[
    Color(0xFF16A34A),
    Color(0xFF2563EB),
    Color(0xFFD97706),
    Color(0xFF9333EA),
    Color(0xFFE11D48),
    Color(0xFF0891B2),
    Color(0xFF65A30D),
  ];
  var h = 0;
  for (final c in name.toLowerCase().codeUnits) {
    h = (h * 31 + c) & 0x7fffffff;
  }
  return palette[h % palette.length];
}
