import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../models/social_platform.dart';

class GlassDock extends StatelessWidget {
  const GlassDock({
    super.key,
    required this.platform,
    required this.isLoading,
    required this.onHome,
    required this.onRefresh,
    required this.onProfile,
    required this.onSwitch,
  });

  final SocialPlatform platform;
  final ValueListenable<bool> isLoading;
  final VoidCallback onHome;
  final VoidCallback onRefresh;
  final VoidCallback onProfile;
  final VoidCallback onSwitch;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.4),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _DockButton(
                  icon: const Icon(Icons.home_rounded),
                  label: 'Home',
                  onTap: onHome,
                ),
                _DockButton(
                  icon: ValueListenableBuilder<bool>(
                    valueListenable: isLoading,
                    builder: (context, loading, child) {
                      if (!loading) {
                        return const Icon(Icons.refresh_rounded);
                      }
                      return const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white70,
                        ),
                      );
                    },
                  ),
                  label: 'Refresh',
                  onTap: onRefresh,
                ),
                _DockButton(
                  icon: const Icon(Icons.person_rounded),
                  label: 'Profile',
                  onTap: onProfile,
                ),
                _DockButton(
                  icon: FaIcon(
                    platform.icon,
                    size: 20,
                    color: platform.accent,
                    shadows: [
                      Shadow(
                        color: platform.accent.withValues(alpha: 0.8),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                  label: 'Switch platform',
                  onTap: onSwitch,
                  highlighted: true,
                  accent: platform.accent,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DockButton extends StatelessWidget {
  const _DockButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.highlighted = false,
    this.accent,
  });

  final Widget icon;
  final String label;
  final VoidCallback onTap;
  final bool highlighted;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final accentColor = accent ?? Colors.white;
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        label: label,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: 52,
            height: 52,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              color: highlighted
                  ? accentColor.withValues(alpha: 0.12)
                  : Colors.white.withValues(alpha: 0.001),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: highlighted
                    ? accentColor.withValues(alpha: 0.35)
                    : Colors.transparent,
              ),
            ),
            child: IconTheme(
              data: IconThemeData(
                color: Colors.white.withValues(alpha: 0.85),
                size: 22,
              ),
              child: Center(child: icon),
            ),
          ),
        ),
      ),
    );
  }
}
