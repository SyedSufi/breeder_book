import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/lucide_icons.dart';

// Shared building blocks taken from the Figma "Bird Mvp" frames: page header,
// sticky action bar, bottom navigation, search field, notice, chips, skeleton.

/// Small label above the page title ("R0 / R1" in the design).
const String kReleaseTag = 'R0 / R1';

/// Page identity: tiny primary kicker + 22 px title, optional trailing icon.
/// With [onBack] it shows a back arrow first (detail screens).
class AppPageHeader extends StatelessWidget {
  final String? kicker;
  final String title;
  final Widget? trailing;
  final VoidCallback? onBack;

  const AppPageHeader({
    super.key,
    required this.title,
    this.kicker = kReleaseTag,
    this.trailing,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 72),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            if (onBack != null) ...[
              IconButton(
                tooltip: 'Back',
                onPressed: onBack,
                icon: Icon(LucideIcons.arrowLeft, color: scheme.primary),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
              ),
              const SizedBox(width: 4),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (kicker != null && kicker!.isNotEmpty) ...[
                    Text(
                      kicker!,
                      style: text.labelSmall?.copyWith(color: scheme.primary),
                    ),
                    const SizedBox(height: 3),
                  ],
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleLarge,
                  ),
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 12), trailing!],
          ],
        ),
      ),
    );
  }
}

/// The bird mark shown at the right of tab headers.
class AppBrandMark extends StatelessWidget {
  const AppBrandMark({super.key});

  @override
  Widget build(BuildContext context) => Icon(
        LucideIcons.bird,
        size: 28,
        color: Theme.of(context).colorScheme.primary,
      );
}

/// White bar with a top border that holds the screen's primary action(s).
class AppStickyActions extends StatelessWidget {
  final List<Widget> children;

  const AppStickyActions({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) const SizedBox(height: 8),
                children[i],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class AppNavDestination {
  final IconData icon;
  final String label;

  const AppNavDestination({required this.icon, required this.label});
}

/// 80 px bottom navigation: pale pill behind the active icon, bold label.
class AppBottomNav extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<AppNavDestination> destinations;

  const AppBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.destinations,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      label: 'Main navigation',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surface,
          border:
              Border(top: BorderSide(color: Theme.of(context).dividerColor)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 80,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  for (var i = 0; i < destinations.length; i++)
                    Expanded(
                      child: _NavTab(
                        destination: destinations[i],
                        selected: i == selectedIndex,
                        onTap: () => onSelected(i),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  final AppNavDestination destination;
  final bool selected;
  final VoidCallback onTap;

  const _NavTab({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final activeInk = scheme.onPrimaryContainer;
    return Semantics(
      button: true,
      selected: selected,
      label: destination.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.md),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            Container(
              height: 32,
              width: 64,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? scheme.primaryContainer : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
              child: Icon(
                destination.icon,
                size: 22,
                color: selected ? scheme.primary : scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              destination.label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                color: selected ? activeInk : scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 52 px search field: white, 1 px border, 12 px radius, teal search icon.
class AppSearchField extends StatelessWidget {
  final String hintText;
  final ValueChanged<String>? onChanged;
  final TextEditingController? controller;

  const AppSearchField({
    super.key,
    this.hintText = 'Search ring, species or mutation',
    this.onChanged,
    this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.search, size: 20, color: scheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              cursorColor: scheme.primary,
              style: Theme.of(context).textTheme.bodyMedium,
              decoration: InputDecoration(
                isDense: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                constraints: const BoxConstraints(),
                contentPadding: EdgeInsets.zero,
                hintText: hintText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pale rounded note with an info icon ("Local records work without...").
class AppNotice extends StatelessWidget {
  final String message;
  final IconData icon;

  /// Warm variant for warnings (amber), pale teal otherwise.
  final bool warning;

  /// Red variant for errors ("Check 2 required fields").
  final bool error;

  const AppNotice({
    super.key,
    required this.message,
    this.icon = LucideIcons.info,
    this.warning = false,
    this.error = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = error
        ? scheme.errorContainer
        : warning
            ? scheme.tertiaryContainer
            : scheme.primaryContainer;
    final ink = error
        ? scheme.onErrorContainer
        : warning
            ? scheme.onTertiaryContainer
            : scheme.onPrimaryContainer;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: ink),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: ink, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pale pill chip (status, counts, applied filters). With [onTap] it shows ×.
class AppTagChip extends StatelessWidget {
  final String label;
  final VoidCallback? onRemove;

  const AppTagChip({super.key, required this.label, this.onRemove});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Text(
        onRemove == null ? label : '$label ×',
        style: Theme.of(context)
            .textTheme
            .labelMedium
            ?.copyWith(color: scheme.onPrimaryContainer),
      ),
    );
    if (onRemove == null) return chip;
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadii.pill),
      onTap: onRemove,
      child: chip,
    );
  }
}

/// Grey placeholder rows shown while local records load (never "0 birds").
class AppSkeletonList extends StatelessWidget {
  final int count;

  const AppSkeletonList({super.key, this.count = 4});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final block = scheme.outline.withValues(alpha: 0.55);
    Widget bar(double w, [double h = 12]) => Container(
          width: w,
          height: h,
          decoration: BoxDecoration(
            color: block,
            borderRadius: BorderRadius.circular(6),
          ),
        );
    return Column(
      children: [
        for (var i = 0; i < count; i++)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Theme.of(context).dividerColor),
            ),
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: block,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      bar(120),
                      const SizedBox(height: 10),
                      bar(180),
                      const SizedBox(height: 10),
                      bar(80),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
