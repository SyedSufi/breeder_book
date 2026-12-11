import 'package:flutter/material.dart';

import '../../core/theme/app_motion.dart';
import '../../core/widgets/pill_chrome.dart';

/// Floating capsule nav: themed bar (dark or light) + brand-green active chip.
class FloatingPillNav extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<FloatingPillDestination> destinations;

  const FloatingPillNav({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.destinations,
  });

  @override
  Widget build(BuildContext context) {
    final c = PillPalette.of(context);
    final reduce = AppMotion.reduceMotionOf(context);
    final duration = reduce ? Duration.zero : AppMotion.micro;

    return Semantics(
      container: true,
      label: 'Main navigation',
      child: Container(
        height: 70,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(40),
          border: Border.all(color: c.navBorder, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: c.shadow,
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            for (var i = 0; i < destinations.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              if (i == selectedIndex)
                Expanded(
                  child: _ActivePill(
                    destination: destinations[i],
                    duration: duration,
                    onTap: () => onDestinationSelected(i),
                  ),
                )
              else
                _InactiveCircle(
                  destination: destinations[i],
                  duration: duration,
                  onTap: () => onDestinationSelected(i),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class FloatingPillDestination {
  final IconData icon;
  final IconData? selectedIcon;
  final String label;

  const FloatingPillDestination({
    required this.icon,
    required this.label,
    this.selectedIcon,
  });
}

class _ActivePill extends StatelessWidget {
  final FloatingPillDestination destination;
  final Duration duration;
  final VoidCallback onTap;

  const _ActivePill({
    required this.destination,
    required this.duration,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = PillPalette.of(context);
    final icon = destination.selectedIcon ?? destination.icon;

    return Semantics(
      button: true,
      selected: true,
      label: destination.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(27),
          splashColor: c.activeFill.withValues(alpha: 0.3),
          child: AnimatedContainer(
            duration: duration,
            curve: Curves.easeOutCubic,
            height: 54,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: c.activeFill,
              borderRadius: BorderRadius.circular(27),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 22, color: c.activeInk),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    destination.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: c.activeInk,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      height: 1.1,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InactiveCircle extends StatelessWidget {
  final FloatingPillDestination destination;
  final Duration duration;
  final VoidCallback onTap;

  const _InactiveCircle({
    required this.destination,
    required this.duration,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = PillPalette.of(context);
    return Semantics(
      button: true,
      selected: false,
      label: destination.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          splashColor: c.inactiveInk.withValues(alpha: 0.12),
          child: AnimatedContainer(
            duration: duration,
            curve: Curves.easeOutCubic,
            width: 54,
            height: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.inactiveWell,
              shape: BoxShape.circle,
            ),
            child: Icon(
              destination.icon,
              size: 22,
              color: c.inactiveInk,
            ),
          ),
        ),
      ),
    );
  }
}
