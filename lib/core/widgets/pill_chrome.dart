import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';

/// Colors for the floating nav, search and filter pills. Follows the app theme:
/// dark biophilic surfaces in dark mode, white/mint surfaces in light mode.
/// Both map to [AppColors], so the brand stays one green family.
class PillPalette {
  final Color surface; // nav bar
  final Color surfaceDeep; // search field
  final Color border;
  final Color navBorder;
  final Color activeFill;
  final Color activeInk;
  final Color inactiveFill;
  final Color inactiveInk;
  final Color inactiveWell; // circle behind inactive nav icons
  final Color hint;
  final Color icon;
  final Color shadow;

  const PillPalette({
    required this.surface,
    required this.surfaceDeep,
    required this.border,
    required this.navBorder,
    required this.activeFill,
    required this.activeInk,
    required this.inactiveFill,
    required this.inactiveInk,
    required this.inactiveWell,
    required this.hint,
    required this.icon,
    required this.shadow,
  });

  static const PillPalette dark = PillPalette(
    surface: AppColors.darkCard,
    surfaceDeep: AppColors.darkMuted,
    border: AppColors.darkBorder,
    navBorder: AppColors.darkSecondary,
    activeFill: AppColors.darkPrimary,
    activeInk: AppColors.darkOnPrimary,
    inactiveFill: Color(0xFF243D2E),
    inactiveInk: AppColors.darkForeground,
    inactiveWell: Color(0x33FFFFFF),
    hint: AppColors.darkMutedForeground,
    icon: AppColors.darkForeground,
    shadow: Color(0x38000000),
  );

  static const PillPalette light = PillPalette(
    surface: AppColors.card,
    surfaceDeep: AppColors.muted,
    border: Color(0xFFC5DDD0),
    navBorder: Color(0xFFC5DDD0),
    activeFill: AppColors.primary,
    activeInk: AppColors.onPrimary,
    inactiveFill: Color(0xFFDCFCE7),
    inactiveInk: AppColors.foreground,
    inactiveWell: Color(0xFFDCFCE7),
    hint: AppColors.mutedForeground,
    icon: AppColors.foreground,
    shadow: Color(0x1F000000),
  );

  static PillPalette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

/// Pill-shaped search field matching the floating-nav chrome language.
class PillSearchField extends StatelessWidget {
  final String hintText;
  final ValueChanged<String>? onChanged;
  final TextEditingController? controller;

  const PillSearchField({
    super.key,
    this.hintText = 'Search ...',
    this.onChanged,
    this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final c = PillPalette.of(context);
    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: c.surfaceDeep.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: c.border, width: 1.2),
      ),
      alignment: Alignment.center,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: TextStyle(
          color: c.inactiveInk,
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
        cursorColor: c.activeFill,
        decoration: InputDecoration(
          isDense: true,
          filled: false,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          prefixIcon: Icon(
            Icons.search,
            color: c.icon,
            size: 22,
          ),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 48,
            minHeight: 48,
          ),
          hintText: hintText,
          hintStyle: TextStyle(
            color: c.hint,
            fontSize: 16,
            fontWeight: FontWeight.w400,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 14,
          ),
        ),
      ),
    );
  }
}

/// Horizontal row of capsule filter pills (brand-green active / muted inactive).
class PillFilterBar extends StatelessWidget {
  final List<PillFilterOption> options;
  final String? selectedId;
  final ValueChanged<String?> onSelected;

  const PillFilterBar({
    super.key,
    required this.options,
    required this.selectedId,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: options.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final opt = options[i];
          final selected = opt.id == selectedId;
          return PillFilterChip(
            label: opt.label,
            selected: selected,
            onTap: () => onSelected(opt.id),
          );
        },
      ),
    );
  }
}

class PillFilterOption {
  final String? id;
  final String label;

  const PillFilterOption({required this.id, required this.label});
}

class PillFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const PillFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = PillPalette.of(context);
    final reduce = AppMotion.reduceMotionOf(context);
    final duration = reduce ? Duration.zero : AppMotion.micro;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: AnimatedContainer(
            duration: duration,
            curve: Curves.easeOutCubic,
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? c.activeFill : c.inactiveFill,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: selected ? c.activeInk : c.inactiveInk,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                height: 1.1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
