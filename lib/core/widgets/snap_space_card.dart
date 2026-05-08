import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Reduced glassmorphism Flutter card with matte surfaces and soft shadows.
/// Layers (bottom → top):
///  1. Yellow bg + dark clipped inner shape
///  2. Subtle spinning gradient orb (reduced blur)
///  3. Matte info panels with minimal glass
class SnapSpaceCard extends StatefulWidget {
  const SnapSpaceCard({
    super.key,
    required this.title,
    required this.subtitle,
    this.tag,
    this.year = '2025',
    this.onTap,
    this.width = 200,
    this.height = 300,
    this.isSelected = false,
    this.accentColor,
    this.orbColor1,
    this.orbColor2,
  });

  final String title;
  final String subtitle;
  final String? tag;
  final String year;
  final VoidCallback? onTap;
  final double width;
  final double height;
  final bool isSelected;

  /// Override the yellow accent colour if needed.
  final Color? accentColor;

  /// Gradient orb start colour (default: yellow).
  final Color? orbColor1;

  /// Gradient orb end colour (default: teal).
  final Color? orbColor2;

  @override
  State<SnapSpaceCard> createState() => _SnapSpaceCardState();
}

class _SnapSpaceCardState extends State<SnapSpaceCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin;

  @override
  void initState() {
    super.initState();
    _spin = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.accentColor ?? AppColors.primary; // yellow
    final orb1 = widget.orbColor1 ?? AppColors.primary;    // yellow
    final orb2 = widget.orbColor2 ?? AppColors.secondary;  // teal

    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          border: Border.all(
            color: widget.isSelected
                ? Colors.white.withOpacity(0.6)
                : Colors.white.withOpacity(0.3),
            width: widget.isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: Stack(
            children: [
              // ── Layer 1: Yellow bg + dark clipped inner shape ─────────────
              _BackgroundLayer(accent: accent),

              // ── Layer 2: Reduced blur spinning gradient orb ────────────────────
              _OrbLayer(spin: _spin, orb1: orb1, orb2: orb2),

              // ── Layer 3: Matte info panels with minimal glass ────────────────────────────────
              _InfoLayer(
                title: widget.title,
                subtitle: widget.subtitle,
                tag: widget.tag,
                year: widget.year,
                onTap: widget.onTap,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Layer 1 — yellow background with dark clipped inner rectangle.
class _BackgroundLayer extends StatelessWidget {
  const _BackgroundLayer({required this.accent});
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: accent,
      padding: const EdgeInsets.all(4),
      child: ClipRRect(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(12),
          bottomLeft: Radius.circular(12),
          topRight: Radius.circular(100),   // rounded-tr-[100px]
          bottomRight: Radius.circular(40), // rounded-br-[40px]
        ),
        child: Container(color: AppColors.darkCard),
      ),
    );
  }
}

/// Layer 2 — spinning gradient orb with reduced backdrop blur.
class _OrbLayer extends StatelessWidget {
  const _OrbLayer({
    required this.spin,
    required this.orb1,
    required this.orb2,
  });

  final Animation<double> spin;
  final Color orb1;
  final Color orb2;

  @override
  Widget build(BuildContext context) {
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4), // reduced from 14
      child: Center(
        child: RotationTransition(
          turns: spin,
          child: Container(
            width: 96, // reduced size
            height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.bottomLeft,
                end: Alignment.topRight,
                colors: [orb1, orb2],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Layer 3 — left matte panel + right tag/arrow column.
class _InfoLayer extends StatelessWidget {
  const _InfoLayer({
    required this.title,
    required this.subtitle,
    this.tag,
    required this.year,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final String? tag;
  final String year;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Left matte panel with subtle glass ─────────────────────────────────────────────
          Expanded(
            flex: 3,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.darkCard.withOpacity(0.9), // more opaque
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.glassBorder, // reduced opacity
                  width: 0.5,
                ),
              ),
              padding: const EdgeInsets.fromLTRB(10, 12, 10, 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w500,
                      color: AppColors.darkText,
                      fontFamily: 'monospace',
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.darkSubtext,
                      fontFamily: 'monospace',
                    ),
                  ),
                  const Spacer(),
                  Center(
                    child: Text(
                      year,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.darkSubtext,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(width: 6),

          // ── Right column: tag labels + arrow button ───────────────────────
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const SizedBox(height: 8),
              if (tag != null) ...[
                Text(
                  tag!,
                  style: TextStyle(
                    fontSize: 10,
                    height: 1.2,
                    color: Colors.white.withOpacity(0.5),
                    fontFamily: 'monospace',
                  ),
                ),
              ] else ...[
                Text(
                  'Snap',
                  style: TextStyle(
                    fontSize: 10,
                    height: 1.2,
                    color: Colors.white.withOpacity(0.5),
                    fontFamily: 'monospace',
                  ),
                ),
                Text(
                  'Space',
                  style: TextStyle(
                    fontSize: 10,
                    height: 1.3,
                    color: Colors.white.withOpacity(0.5),
                    fontFamily: 'monospace',
                  ),
                ),
              ],
              const Spacer(),
              _ArrowButton(onTap: onTap),
            ],
          ),
        ],
      ),
    );
  }
}

/// The circular arrow button with reduced glass.
class _ArrowButton extends StatefulWidget {
  const _ArrowButton({this.onTap});
  final VoidCallback? onTap;

  @override
  State<_ArrowButton> createState() => _ArrowButtonState();
}

class _ArrowButtonState extends State<_ArrowButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _hovered
                ? AppColors.darkCard.withOpacity(0.8)
                : AppColors.darkCard.withOpacity(0.6),
          ),
          child: Center(
            child: Icon(
              Icons.chevron_right,
              size: 16,
              color: Colors.white.withOpacity(0.8),
            ),
          ),
        ),
      ),
    );
  }
}
