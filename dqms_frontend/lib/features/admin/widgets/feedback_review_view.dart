import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../feedback/providers/feedback_provider.dart';

/// RBAC-gated Staff/Admin CSAT Feedback Filter & Review Console (/admin/feedback).
class FeedbackReviewView extends ConsumerWidget {
  const FeedbackReviewView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(feedbackFilterProvider);
    final listAsync = ref.watch(feedbackListProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.feedback_rounded, color: Color(0xFF38BDF8), size: 28),
                const SizedBox(width: 12),
                Text(
                  'CSAT Feedback & Review Console',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: () => ref.invalidate(feedbackListProvider),
                  icon: const Icon(Icons.refresh_rounded, color: Colors.white70),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildFilterBar(context, ref, filter),
            const SizedBox(height: 16),
            Expanded(
              child: listAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Center(
                  child: Text('Failed to load feedback: $err',
                      style: const TextStyle(color: Colors.redAccent)),
                ),
                data: (data) => Column(
                  children: [
                    _buildSummaryRow(data.summary),
                    const SizedBox(height: 16),
                    Expanded(child: _buildTable(data.items)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterBar(BuildContext context, WidgetRef ref, FeedbackFilterState filter) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        DropdownButton<String?>(
          key: const Key('feedback_status_filter'),
          value: filter.status,
          dropdownColor: const Color(0xFF1E293B),
          hint: const Text('All Statuses', style: TextStyle(color: Colors.white70)),
          style: const TextStyle(color: Colors.white),
          items: const [
            DropdownMenuItem(value: null, child: Text('All Statuses')),
            DropdownMenuItem(value: 'Requested', child: Text('Requested')),
            DropdownMenuItem(value: 'Received', child: Text('Received')),
            DropdownMenuItem(value: 'Expired', child: Text('Expired')),
          ],
          onChanged: (val) => ref.read(feedbackFilterProvider.notifier).state =
              filter.copyWith(status: val, clearStatus: val == null, pageNumber: 1),
        ),
        DropdownButton<int?>(
          key: const Key('feedback_rating_filter'),
          value: filter.minRating == 1 && filter.maxRating == 2 ? -1 : filter.minRating,
          dropdownColor: const Color(0xFF1E293B),
          hint: const Text('All Ratings', style: TextStyle(color: Colors.white70)),
          style: const TextStyle(color: Colors.white),
          items: const [
            DropdownMenuItem(value: null, child: Text('All Ratings')),
            DropdownMenuItem(value: -1, child: Text('Low Score (1–2 ★)')),
            DropdownMenuItem(value: 5, child: Text('5 ★')),
            DropdownMenuItem(value: 4, child: Text('4+ ★')),
            DropdownMenuItem(value: 3, child: Text('3+ ★')),
          ],
          onChanged: (val) {
            if (val == null) {
              ref.read(feedbackFilterProvider.notifier).state =
                  filter.copyWith(clearMinRating: true, clearMaxRating: true, pageNumber: 1);
            } else if (val == -1) {
              ref.read(feedbackFilterProvider.notifier).state =
                  filter.copyWith(minRating: 1, maxRating: 2, pageNumber: 1);
            } else {
              ref.read(feedbackFilterProvider.notifier).state =
                  filter.copyWith(minRating: val, clearMaxRating: true, pageNumber: 1);
            }
          },
        ),
        TextButton.icon(
          onPressed: () => ref.read(feedbackFilterProvider.notifier).state =
              const FeedbackFilterState(),
          icon: const Icon(Icons.clear_all_rounded, color: Colors.white70),
          label: const Text('Reset', style: TextStyle(color: Colors.white70)),
        ),
      ],
    );
  }

  Widget _buildSummaryRow(FeedbackSummaryModel s) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _kpiCard('Requested', '${s.totalRequested}', Icons.mark_email_unread_rounded, const Color(0xFF38BDF8)),
        _kpiCard('Received', '${s.totalReceived}', Icons.mark_email_read_rounded, const Color(0xFF22C55E)),
        _kpiCard('Avg CSAT', '${s.averageRating.toStringAsFixed(2)} ★', Icons.star_rounded, const Color(0xFFFBBF24)),
        _kpiCard('Response Rate', '${s.responseRatePct.toStringAsFixed(1)}%', Icons.percent_rounded, const Color(0xFFA855F7)),
      ],
    );
  }

  Widget _kpiCard(String label, String value, IconData icon, Color accent) {
    return Container(
      width: 190,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: accent, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white60, fontSize: 12)),
                Text(value, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTable(List<FeedbackSurveyItemModel> items) {
    if (items.isEmpty) {
      return const Center(
        child: Text('No feedback surveys match the current filters.',
            style: TextStyle(color: Colors.white54)),
      );
    }

    return ListView.separated(
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final item = items[index];
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Row(
            children: [
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${item.tokenNumber} · ${item.processName}',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(
                      '${item.counterName ?? 'Counter -'} · ${item.operatorName.isNotEmpty ? item.operatorName : 'Operator -'} · ${item.channel}',
                      style: const TextStyle(color: Colors.white60, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  item.comment ?? '—',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70),
                ),
              ),
              const SizedBox(width: 12),
              _statusChip(item.status),
              const SizedBox(width: 12),
              SizedBox(
                width: 72,
                child: Text(
                  item.rating != null ? '${item.rating} ★' : '—',
                  textAlign: TextAlign.right,
                  style: const TextStyle(color: Color(0xFFFBBF24), fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _statusChip(String status) {
    final color = status == 'Received'
        ? const Color(0xFF22C55E)
        : status == 'Expired'
            ? const Color(0xFFF59E0B)
            : const Color(0xFF38BDF8);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(status, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}
