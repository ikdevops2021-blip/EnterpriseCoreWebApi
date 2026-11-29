import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:dqms_frontend/core/theme/app_colors.dart';
import 'package:dqms_frontend/core/widgets/dqms_kpi_card.dart';
import 'package:dqms_frontend/features/dashboard/providers/dashboard_provider.dart';

/// ============================================================================
/// DASHBOARD KPI STRIP — ASYMMETRIC COMMAND CENTER METRIC BAR
/// High-density operational metric cards built with Obsidian Neon-Rim Telemetry aesthetics
/// ============================================================================
class DashboardKpiStrip extends StatelessWidget {
  final DashboardState state;

  const DashboardKpiStrip({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    if (state.isLoading) {
      return _buildSkeletonKpiStrip();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        // Adapt card layout based on container width
        final isWide = constraints.maxWidth >= 900;
        final isMedium =
            constraints.maxWidth >= 600 && constraints.maxWidth < 900;

        if (isWide) {
          return Row(
            children: [
              Expanded(
                flex: 3,
                child: _buildPrimaryCard(
                  'WAITING CUSTOMERS',
                  '${state.waitingCustomers}',
                  state.waitingTrend,
                  Icons.people_alt_rounded,
                  AppColors.statusWarning,
                  'Live Queue Load',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 3,
                child: _buildPrimaryCard(
                  'CURRENTLY SERVING',
                  '${state.currentlyServing}',
                  '${state.activeCounters}/${state.totalCounters} Counters',
                  Icons.record_voice_over_rounded,
                  AppColors.brandPrimary,
                  'Active Dispatch',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 3,
                child: _buildAlertCard(
                  'SLA BREACHES TODAY',
                  '${state.slaBreachesToday}',
                  'Attention Needed',
                  Icons.warning_amber_rounded,
                  AppColors.statusDeactive,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 4,
                child: _buildDualMetricCard(
                  'AVG WAIT TIME',
                  '${state.avgWaitTimeMins}m',
                  'AVG SERVICE',
                  '${state.avgServiceTimeMins}m',
                  Icons.timer_outlined,
                  AppColors.brandAccent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 3,
                child: _buildPrimaryCard(
                  'COMPLETED TODAY',
                  '${state.completedToday}',
                  '99.2% Succeeded',
                  Icons.check_circle_rounded,
                  AppColors.statusActive,
                  'Daily Volume',
                ),
              ),
            ],
          );
        } else if (isMedium) {
          return Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _buildPrimaryCard(
                      'WAITING CUSTOMERS',
                      '${state.waitingCustomers}',
                      state.waitingTrend,
                      Icons.people_alt_rounded,
                      AppColors.statusWarning,
                      'Live Queue Load',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildPrimaryCard(
                      'CURRENTLY SERVING',
                      '${state.currentlyServing}',
                      '${state.activeCounters}/${state.totalCounters} Counters',
                      Icons.record_voice_over_rounded,
                      AppColors.brandPrimary,
                      'Active Dispatch',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildAlertCard(
                      'SLA BREACHES TODAY',
                      '${state.slaBreachesToday}',
                      'Attention Needed',
                      Icons.warning_amber_rounded,
                      AppColors.statusDeactive,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildDualMetricCard(
                      'AVG WAIT TIME',
                      '${state.avgWaitTimeMins}m',
                      'AVG SERVICE',
                      '${state.avgServiceTimeMins}m',
                      Icons.timer_outlined,
                      AppColors.brandAccent,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildPrimaryCard(
                      'COMPLETED TODAY',
                      '${state.completedToday}',
                      '99.2% Succeeded',
                      Icons.check_circle_rounded,
                      AppColors.statusActive,
                      'Daily Volume',
                    ),
                  ),
                ],
              ),
            ],
          );
        } else {
          // Mobile layout
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                SizedBox(
                  width: 240,
                  child: _buildPrimaryCard(
                    'WAITING CUSTOMERS',
                    '${state.waitingCustomers}',
                    state.waitingTrend,
                    Icons.people_alt_rounded,
                    AppColors.statusWarning,
                    'Live Queue Load',
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 240,
                  child: _buildPrimaryCard(
                    'CURRENTLY SERVING',
                    '${state.currentlyServing}',
                    '${state.activeCounters}/${state.totalCounters} Counters',
                    Icons.record_voice_over_rounded,
                    AppColors.brandPrimary,
                    'Active Dispatch',
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 240,
                  child: _buildAlertCard(
                    'SLA BREACHES TODAY',
                    '${state.slaBreachesToday}',
                    'Attention Needed',
                    Icons.warning_amber_rounded,
                    AppColors.statusDeactive,
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 270,
                  child: _buildDualMetricCard(
                    'AVG WAIT TIME',
                    '${state.avgWaitTimeMins}m',
                    'AVG SERVICE',
                    '${state.avgServiceTimeMins}m',
                    Icons.timer_outlined,
                    AppColors.brandAccent,
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 240,
                  child: _buildPrimaryCard(
                    'COMPLETED TODAY',
                    '${state.completedToday}',
                    '99.2% Succeeded',
                    Icons.check_circle_rounded,
                    AppColors.statusActive,
                    'Daily Volume',
                  ),
                ),
              ],
            ),
          );
        }
      },
    );
  }

  /// Single Primary Operational Card (Obsidian Neon-Rim Telemetry Card)
  Widget _buildPrimaryCard(
    String label,
    String value,
    String subtext,
    IconData icon,
    Color color,
    String subtitle,
  ) {
    return DqmsKpiCard(
      title: label,
      value: value,
      icon: icon,
      accentColor: color,
      badgeLabel: subtext,
      subtitle: subtitle,
      sparklineValues: const [12, 16, 14, 19, 17, 22, 24],
      isCompact: true,
    );
  }

  /// Alert / Incident Card (Obsidian Neon-Rim Telemetry Card)
  Widget _buildAlertCard(
    String label,
    String value,
    String subtext,
    IconData icon,
    Color color,
  ) {
    return DqmsKpiCard(
      title: label,
      value: value,
      icon: icon,
      accentColor: color,
      badgeLabel: subtext,
      badgeIcon: Icons.warning_amber_rounded,
      subtitle: 'Target SLA: 0 Breaches',
      sparklineValues: const [2, 1, 3, 2, 4, 3, 5],
      isCompact: true,
    );
  }

  /// Dual Metric Card (Wait + Service Time side-by-side in Obsidian Neon-Rim Frame)
  Widget _buildDualMetricCard(
    String label1,
    String val1,
    String label2,
    String val2,
    IconData icon,
    Color color,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0C111B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.borderSubtle.withValues(alpha: 0.85),
          width: 1.0,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55000000),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Stack(
          children: [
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
                        color.withValues(alpha: 0.09),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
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
                      color.withValues(alpha: 0.85),
                      Colors.transparent,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.45),
                      blurRadius: 8,
                      spreadRadius: 0.5,
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: color.withValues(alpha: 0.32),
                            width: 1.0,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: color.withValues(alpha: 0.18),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: Icon(icon, color: color, size: 17),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'HANDLING TAT PERFORMANCE',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.0,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 280),
                              child: Text(
                                val1,
                                key: ValueKey<String>(val1),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.6,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                            Text(
                              label1,
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        height: 28,
                        width: 1,
                        color: AppColors.borderSubtle,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 280),
                              child: Text(
                                val2,
                                key: ValueKey<String>(val2),
                                style: const TextStyle(
                                  color: AppColors.statusActive,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.6,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                            Text(
                              label2,
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Skeleton Shimmer Loading Strip
  Widget _buildSkeletonKpiStrip() {
    return Shimmer.fromColors(
      baseColor: AppColors.bgSurface,
      highlightColor: AppColors.bgCard,
      child: Row(
        children: List.generate(
          5,
          (i) => Expanded(
            child: Container(
              height: 118,
              margin: EdgeInsets.only(left: i == 0 ? 0 : 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
