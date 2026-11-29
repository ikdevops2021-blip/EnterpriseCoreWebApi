import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_decorations.dart';
import 'sparkline_mini_graph.dart';

/// ============================================================================
/// DQMS ENTERPRISE NEON-RIM TELEMETRY KPI CARD
/// Modern dark obsidian metric card inspired by precision telemetry dashboards:
/// - Top centered glowing neon accent bar
/// - Squircle tinted icon container with ambient halo
/// - Uppercase tracked header label
/// - High-contrast tabular hero metric with optional unit suffix
/// - Footer row with mini sparkline, tinted status/delta pill, & context caption
/// ============================================================================
class DqmsKpiCard extends StatefulWidget {
  final String title;
  final String value;
  final IconData icon;
  final String? subtitle;
  final String? unit;
  final String? badgeLabel;
  final IconData? badgeIcon;
  final List<double>? sparklineValues;
  final Color accentColor;
  final bool isCompact;
  final VoidCallback? onTap;

  const DqmsKpiCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    this.subtitle,
    this.unit,
    this.badgeLabel,
    this.badgeIcon,
    this.sparklineValues,
    this.accentColor = AppColors.brandPrimary,
    this.isCompact = true,
    this.onTap,
  });

  @override
  State<DqmsKpiCard> createState() => _DqmsKpiCardState();
}

class _DqmsKpiCardState extends State<DqmsKpiCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final accent = widget.accentColor;
    final compact = widget.isCompact;
    final cardPadding = compact ? 14.0 : 18.0;
    final iconBoxSize = compact ? 34.0 : 38.0;

    return MouseRegion(
      cursor: widget.onTap != null ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: AppMotion.fast,
          curve: AppMotion.curveStandard,
          transform: _isHovered
              ? Matrix4.translationValues(0.0, -2.0, 0.0)
              : Matrix4.identity(),
          decoration: BoxDecoration(
            color: const Color(0xFF0C111B),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _isHovered
                  ? accent.withValues(alpha: 0.45)
                  : AppColors.borderSubtle.withValues(alpha: 0.85),
              width: 1.0,
            ),
            boxShadow: [
              const BoxShadow(
                color: Color(0x55000000),
                blurRadius: 16,
                offset: Offset(0, 6),
              ),
              if (_isHovered)
                BoxShadow(
                  color: accent.withValues(alpha: 0.14),
                  blurRadius: 20,
                  spreadRadius: 1,
                ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: Stack(
              children: [
                // Subtle Bottom-Right Radial Ambient Glow
                Positioned(
                  right: -28,
                  bottom: -28,
                  child: IgnorePointer(
                    child: Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            accent.withValues(alpha: _isHovered ? 0.16 : 0.09),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // Top Centered Glowing Neon Rim Bar
                Positioned(
                  top: 0,
                  left: 24,
                  right: 24,
                  child: Container(
                    height: 2.0,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.transparent,
                          accent.withValues(alpha: _isHovered ? 1.0 : 0.85),
                          Colors.transparent,
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.45),
                          blurRadius: 8,
                          spreadRadius: 0.5,
                        ),
                      ],
                    ),
                  ),
                ),

                // Card Content
                Padding(
                  padding: EdgeInsets.all(cardPadding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // 1. Header Row: Squircle Icon + Uppercase Tracked Label
                      Row(
                        children: [
                          Container(
                            width: iconBoxSize,
                            height: iconBoxSize,
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: accent.withValues(alpha: 0.32),
                                width: 1.0,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: accent.withValues(alpha: 0.18),
                                  blurRadius: 10,
                                  spreadRadius: 0,
                                ),
                              ],
                            ),
                            child: Icon(
                              widget.icon,
                              color: accent,
                              size: compact ? 17 : 19,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              widget.title.toUpperCase(),
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontSize: compact ? 10.5 : 11.5,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.0,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),

                      SizedBox(height: compact ? 12 : 14),

                      // 2. Hero Numerical Value + Optional Unit Suffix
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Flexible(
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 280),
                              transitionBuilder: (child, animation) {
                                return SlideTransition(
                                  position: Tween<Offset>(
                                    begin: const Offset(0.0, 0.2),
                                    end: Offset.zero,
                                  ).animate(animation),
                                  child: FadeTransition(opacity: animation, child: child),
                                );
                              },
                              child: Text(
                                widget.value,
                                key: ValueKey<String>(widget.value),
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: compact ? 24 : 28,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.8,
                                  height: 1.1,
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          if (widget.unit != null) ...[
                            const SizedBox(width: 3),
                            Text(
                              widget.unit!,
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontSize: compact ? 13 : 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),

                      // 3. Footer Row: Sparkline + Tinted Pill Badge + Context Subtitle
                      if (widget.sparklineValues != null ||
                          widget.badgeLabel != null ||
                          widget.subtitle != null) ...[
                        SizedBox(height: compact ? 10 : 12),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (widget.sparklineValues != null &&
                                widget.sparklineValues!.isNotEmpty)
                              SparklineMiniGraph(
                                values: widget.sparklineValues!,
                                width: 32,
                                height: 14,
                                lineColor: accent,
                                lineWidth: 1.6,
                              ),
                            if (widget.badgeLabel != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2.5,
                                ),
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: accent.withValues(alpha: 0.35),
                                    width: 1.0,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (widget.badgeIcon != null) ...[
                                      Icon(
                                        widget.badgeIcon,
                                        size: 10,
                                        color: accent,
                                      ),
                                      const SizedBox(width: 3),
                                    ] else ...[
                                      Container(
                                        width: 4,
                                        height: 4,
                                        decoration: BoxDecoration(
                                          color: accent,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                    ],
                                    Flexible(
                                      child: Text(
                                        widget.badgeLabel!,
                                        style: TextStyle(
                                          color: accent,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.2,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            if (widget.subtitle != null)
                              Text(
                                widget.subtitle!,
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        ),
                      ],
                    ],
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
