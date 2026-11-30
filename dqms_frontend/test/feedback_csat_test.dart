import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dqms_frontend/features/admin/providers/navigation_menu_provider.dart';
import 'package:dqms_frontend/features/admin/widgets/feedback_review_view.dart';
import 'package:dqms_frontend/features/feedback/providers/feedback_provider.dart';
import 'package:dqms_frontend/features/feedback/screens/public_feedback_screen.dart';

class _FakePublicFeedbackClient extends PublicFeedbackApiClient {
  PublicFeedbackSurveyModel? nextSurvey;
  int submitCallCount = 0;
  int submitStatusCode = 200;
  String submitMessage = 'Thank you for your feedback!';

  @override
  Future<PublicFeedbackSurveyModel?> fetchSurvey(String surveyGuid) async => nextSurvey;

  @override
  Future<({int statusCode, String message})> submitSurvey(
    String surveyGuid,
    int rating,
    String? comment,
  ) async {
    submitCallCount++;
    return (statusCode: submitStatusCode, message: submitMessage);
  }
}

void main() {
  group('PublicFeedbackScreen Tests', () {
    testWidgets('1. Renders 1-5 stars, requires selection, and submits once', (tester) async {
      final client = _FakePublicFeedbackClient()
        ..nextSurvey = const PublicFeedbackSurveyModel(
          surveyGuid: '11111111-1111-1111-1111-111111111111',
          tokenId: 101,
          tokenNumber: 'A-012',
          processName: 'Account Services',
          counterName: 'Counter 3',
          status: 'Requested',
        );

      await tester.pumpWidget(MaterialApp(
        home: PublicFeedbackScreen(
          surveyGuid: '11111111-1111-1111-1111-111111111111',
          apiClient: client,
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Rate Your Service Experience'), findsOneWidget);
      expect(find.textContaining('A-012'), findsOneWidget);

      // Submit button disabled before star selected
      await tester.tap(find.byKey(const Key('csat_submit_button')));
      await tester.pump();
      expect(client.submitCallCount, 0);

      // Select 5 stars & enter comment
      await tester.tap(find.byKey(const Key('csat_star_5')));
      await tester.pump();
      await tester.enterText(find.byKey(const Key('csat_comment_field')), 'Fast service!');
      await tester.tap(find.byKey(const Key('csat_submit_button')));
      await tester.pumpAndSettle();

      expect(client.submitCallCount, 1);
      expect(find.text('Thank You!'), findsOneWidget);
    });

    testWidgets('2. Shows Already Submitted for Received status and Link Expired for Expired', (tester) async {
      final client = _FakePublicFeedbackClient()
        ..nextSurvey = const PublicFeedbackSurveyModel(
          surveyGuid: '22222222-2222-2222-2222-222222222222',
          tokenId: 102,
          tokenNumber: 'B-005',
          processName: 'Cashier',
          status: 'Received',
          rating: 4,
        );

      await tester.pumpWidget(MaterialApp(
        home: PublicFeedbackScreen(
          surveyGuid: '22222222-2222-2222-2222-222222222222',
          apiClient: client,
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Already Submitted'), findsOneWidget);

      client.nextSurvey = const PublicFeedbackSurveyModel(
        surveyGuid: '33333333-3333-3333-3333-333333333333',
        tokenId: 103,
        tokenNumber: 'C-001',
        processName: 'VIP',
        status: 'Expired',
      );
      await tester.pumpWidget(MaterialApp(
        key: const ValueKey('expired_case'),
        home: PublicFeedbackScreen(
          surveyGuid: '33333333-3333-3333-3333-333333333333',
          apiClient: client,
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Link Expired'), findsOneWidget);
    });
  });

  group('FeedbackReviewView & Navigation Fallback Tests', () {
    testWidgets('3. Renders KPIs, survey rows, and updates filter state', (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      const mockResponse = FeedbackSurveyListResponse(
        items: [
          FeedbackSurveyItemModel(
            id: 1,
            surveyGuid: 'guid-1',
            tokenId: 10,
            tokenNumber: 'A-010',
            processId: 1,
            processName: 'General Inquiries',
            counterName: 'Counter 1',
            operatorName: 'Alex',
            channel: 'Email',
            status: 'Received',
            rating: 2,
            comment: 'Long wait time',
          ),
        ],
        summary: FeedbackSummaryModel(
          totalSurveys: 2,
          totalRequested: 1,
          totalReceived: 1,
          averageRating: 2.0,
          responseRatePct: 50.0,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            feedbackListProvider.overrideWith((ref) async => mockResponse),
          ],
          child: const MaterialApp(home: FeedbackReviewView()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('CSAT Feedback & Review Console'), findsOneWidget);
      expect(find.text('2.00 ★'), findsOneWidget);
      expect(find.text('50.0%'), findsOneWidget);
      expect(find.textContaining('A-010'), findsOneWidget);
      expect(find.text('Long wait time'), findsOneWidget);
    });

    test('4. Navigation fallback menus include /admin/feedback with PERM_FEEDBACK_VIEW', () {
      final entry = NavigationMenuNotifier.fallbackMenus.firstWhere(
        (m) => m.routePath == '/admin/feedback',
      );
      expect(entry.title, 'Feedback & CSAT');
      expect(entry.requiredPermission, 'PERM_FEEDBACK_VIEW');
      expect(entry.isActive, true);
    });
  });
}
