import 'package:flutter/material.dart';
import '../providers/feedback_provider.dart';

/// Public, login-free 1–5 star CSAT survey screen reached via email link (/feedback/:surveyGuid).
class PublicFeedbackScreen extends StatefulWidget {
  final String surveyGuid;
  final PublicFeedbackApiClient? apiClient;

  const PublicFeedbackScreen({
    super.key,
    required this.surveyGuid,
    this.apiClient,
  });

  @override
  State<PublicFeedbackScreen> createState() => _PublicFeedbackScreenState();
}

class _PublicFeedbackScreenState extends State<PublicFeedbackScreen> {
  late final PublicFeedbackApiClient _client;
  final TextEditingController _commentController = TextEditingController();

  PublicFeedbackSurveyModel? _survey;
  bool _isLoading = true;
  bool _isSubmitting = false;
  int _selectedRating = 0;
  String? _terminalState; // 'submitted' | 'already_submitted' | 'expired' | 'not_found'
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _client = widget.apiClient ?? PublicFeedbackApiClient();
    _loadSurvey();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadSurvey() async {
    setState(() {
      _isLoading = true;
      _terminalState = null;
    });

    try {
      final survey = await _client.fetchSurvey(widget.surveyGuid);
      if (!mounted) return;

      if (survey == null || survey.status == 'NotFound') {
        setState(() {
          _isLoading = false;
          _terminalState = 'not_found';
          _statusMessage = 'This survey link is invalid or could not be found.';
        });
        return;
      }

      if (survey.status == 'Received') {
        setState(() {
          _survey = survey;
          _selectedRating = survey.rating ?? 0;
          _isLoading = false;
          _terminalState = 'already_submitted';
          _statusMessage = 'Feedback has already been submitted for this visit.';
        });
        return;
      }

      if (survey.status == 'Expired') {
        setState(() {
          _survey = survey;
          _isLoading = false;
          _terminalState = 'expired';
          _statusMessage = 'This survey link has expired.';
        });
        return;
      }

      setState(() {
        _survey = survey;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _terminalState = 'not_found';
        _statusMessage = 'Unable to load survey right now. Please try again later.';
      });
    }
  }

  Future<void> _submit() async {
    if (_isSubmitting || _selectedRating < 1 || _selectedRating > 5) return;

    setState(() => _isSubmitting = true);
    final res = await _client.submitSurvey(
      widget.surveyGuid,
      _selectedRating,
      _commentController.text,
    );
    if (!mounted) return;

    setState(() {
      _isSubmitting = false;
      if (res.statusCode == 200) {
        _terminalState = 'submitted';
        _statusMessage = res.message;
      } else if (res.statusCode == 409) {
        _terminalState = 'already_submitted';
        _statusMessage = res.message;
      } else if (res.statusCode == 410) {
        _terminalState = 'expired';
        _statusMessage = res.message;
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res.message), backgroundColor: Colors.redAccent),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Card(
              color: const Color(0xFF1E293B),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: _isLoading
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    : _terminalState != null
                        ? _buildTerminalView(theme)
                        : _buildFormView(theme),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTerminalView(ThemeData theme) {
    final isSuccess = _terminalState == 'submitted' || _terminalState == 'already_submitted';
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          isSuccess ? Icons.check_circle_rounded : Icons.info_outline_rounded,
          size: 64,
          color: isSuccess ? const Color(0xFF22C55E) : const Color(0xFFF59E0B),
        ),
        const SizedBox(height: 16),
        Text(
          _terminalState == 'submitted'
              ? 'Thank You!'
              : _terminalState == 'already_submitted'
                  ? 'Already Submitted'
                  : _terminalState == 'expired'
                      ? 'Link Expired'
                      : 'Survey Not Found',
          style: theme.textTheme.headlineSmall?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _statusMessage ?? '',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white70),
        ),
      ],
    );
  }

  Widget _buildFormView(ThemeData theme) {
    final survey = _survey!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(Icons.rate_review_rounded, size: 44, color: Color(0xFF38BDF8)),
        const SizedBox(height: 12),
        Text(
          'Rate Your Service Experience',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Token ${survey.tokenNumber} · ${survey.processName}'
          '${survey.counterName != null && survey.counterName!.isNotEmpty ? ' · ${survey.counterName}' : ''}',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white70),
        ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(5, (index) {
            final star = index + 1;
            final active = star <= _selectedRating;
            return IconButton(
              key: Key('csat_star_$star'),
              onPressed: _isSubmitting ? null : () => setState(() => _selectedRating = star),
              iconSize: 40,
              icon: Icon(
                active ? Icons.star_rounded : Icons.star_outline_rounded,
                color: active ? const Color(0xFFFBBF24) : Colors.white38,
              ),
            );
          }),
        ),
        const SizedBox(height: 16),
        TextField(
          key: const Key('csat_comment_field'),
          controller: _commentController,
          maxLines: 3,
          maxLength: 1000,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Share optional comments to help us improve...',
            hintStyle: const TextStyle(color: Colors.white38),
            filled: true,
            fillColor: const Color(0xFF0F172A),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
            ),
          ),
        ),
        const SizedBox(height: 16),
        ElevatedButton(
          key: const Key('csat_submit_button'),
          onPressed: (_selectedRating < 1 || _isSubmitting) ? null : _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF2563EB),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: _isSubmitting
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Text('Submit Feedback', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
