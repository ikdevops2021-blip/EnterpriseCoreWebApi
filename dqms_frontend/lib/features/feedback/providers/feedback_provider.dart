import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/network/dio_provider.dart';

class PublicFeedbackSurveyModel {
  final String surveyGuid;
  final int tokenId;
  final String tokenNumber;
  final String processName;
  final String? counterName;
  final String status; // Requested | Received | Expired | NotFound
  final int? rating;
  final String? comment;
  final DateTime? requestedAt;
  final DateTime? submittedAt;
  final DateTime? expiresAt;

  const PublicFeedbackSurveyModel({
    required this.surveyGuid,
    required this.tokenId,
    required this.tokenNumber,
    required this.processName,
    this.counterName,
    required this.status,
    this.rating,
    this.comment,
    this.requestedAt,
    this.submittedAt,
    this.expiresAt,
  });

  factory PublicFeedbackSurveyModel.fromJson(Map<String, dynamic> json) {
    return PublicFeedbackSurveyModel(
      surveyGuid: json['surveyGuid']?.toString() ?? '',
      tokenId: json['tokenId'] ?? 0,
      tokenNumber: json['tokenNumber']?.toString() ?? '',
      processName: json['processName']?.toString() ?? 'Service',
      counterName: json['counterName']?.toString(),
      status: json['status']?.toString() ?? 'Requested',
      rating: json['rating'] != null ? int.tryParse(json['rating'].toString()) : null,
      comment: json['comment']?.toString(),
      requestedAt: json['requestedAt'] != null ? DateTime.tryParse(json['requestedAt'].toString()) : null,
      submittedAt: json['submittedAt'] != null ? DateTime.tryParse(json['submittedAt'].toString()) : null,
      expiresAt: json['expiresAt'] != null ? DateTime.tryParse(json['expiresAt'].toString()) : null,
    );
  }
}

class FeedbackSurveyItemModel {
  final int id;
  final String surveyGuid;
  final int tokenId;
  final String tokenNumber;
  final int processId;
  final String processName;
  final int? counterId;
  final String? counterName;
  final int? operatorUserId;
  final String operatorName;
  final String channel;
  final String status;
  final int? rating;
  final String? comment;
  final DateTime? requestedAt;
  final DateTime? submittedAt;

  const FeedbackSurveyItemModel({
    required this.id,
    required this.surveyGuid,
    required this.tokenId,
    required this.tokenNumber,
    required this.processId,
    required this.processName,
    this.counterId,
    this.counterName,
    this.operatorUserId,
    required this.operatorName,
    required this.channel,
    required this.status,
    this.rating,
    this.comment,
    this.requestedAt,
    this.submittedAt,
  });

  factory FeedbackSurveyItemModel.fromJson(Map<String, dynamic> json) {
    return FeedbackSurveyItemModel(
      id: json['id'] ?? 0,
      surveyGuid: json['surveyGuid']?.toString() ?? '',
      tokenId: json['tokenId'] ?? 0,
      tokenNumber: json['tokenNumber']?.toString() ?? '',
      processId: json['processId'] ?? 0,
      processName: json['processName']?.toString() ?? '',
      counterId: json['counterId'],
      counterName: json['counterName']?.toString(),
      operatorUserId: json['operatorUserId'],
      operatorName: json['operatorName']?.toString() ?? '',
      channel: json['channel']?.toString() ?? 'Email',
      status: json['status']?.toString() ?? 'Requested',
      rating: json['rating'] != null ? int.tryParse(json['rating'].toString()) : null,
      comment: json['comment']?.toString(),
      requestedAt: json['requestedAt'] != null ? DateTime.tryParse(json['requestedAt'].toString()) : null,
      submittedAt: json['submittedAt'] != null ? DateTime.tryParse(json['submittedAt'].toString()) : null,
    );
  }
}

class FeedbackSummaryModel {
  final int totalSurveys;
  final int totalRequested;
  final int totalReceived;
  final double averageRating;
  final double responseRatePct;

  const FeedbackSummaryModel({
    this.totalSurveys = 0,
    this.totalRequested = 0,
    this.totalReceived = 0,
    this.averageRating = 0,
    this.responseRatePct = 0,
  });

  factory FeedbackSummaryModel.fromJson(Map<String, dynamic> json) {
    return FeedbackSummaryModel(
      totalSurveys: json['totalSurveys'] ?? 0,
      totalRequested: json['totalRequested'] ?? 0,
      totalReceived: json['totalReceived'] ?? 0,
      averageRating: (json['averageRating'] as num?)?.toDouble() ?? 0.0,
      responseRatePct: (json['responseRatePct'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class FeedbackSurveyListResponse {
  final List<FeedbackSurveyItemModel> items;
  final FeedbackSummaryModel summary;
  final int pageNumber;
  final int pageSize;

  const FeedbackSurveyListResponse({
    required this.items,
    required this.summary,
    this.pageNumber = 1,
    this.pageSize = 25,
  });

  factory FeedbackSurveyListResponse.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['items'] as List?) ?? [];
    final rawSummary = json['summary'] is Map
        ? Map<String, dynamic>.from(json['summary'])
        : <String, dynamic>{};
    return FeedbackSurveyListResponse(
      items: rawItems
          .map((e) => FeedbackSurveyItemModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      summary: FeedbackSummaryModel.fromJson(rawSummary),
      pageNumber: json['pageNumber'] ?? 1,
      pageSize: json['pageSize'] ?? 25,
    );
  }
}

class FeedbackFilterState {
  final String? status; // null | Requested | Received | Expired
  final int? minRating;
  final int? maxRating;
  final int? processId;
  final int? counterId;
  final int pageNumber;

  const FeedbackFilterState({
    this.status,
    this.minRating,
    this.maxRating,
    this.processId,
    this.counterId,
    this.pageNumber = 1,
  });

  FeedbackFilterState copyWith({
    String? status,
    bool clearStatus = false,
    int? minRating,
    bool clearMinRating = false,
    int? maxRating,
    bool clearMaxRating = false,
    int? processId,
    bool clearProcessId = false,
    int? counterId,
    bool clearCounterId = false,
    int? pageNumber,
  }) {
    return FeedbackFilterState(
      status: clearStatus ? null : (status ?? this.status),
      minRating: clearMinRating ? null : (minRating ?? this.minRating),
      maxRating: clearMaxRating ? null : (maxRating ?? this.maxRating),
      processId: clearProcessId ? null : (processId ?? this.processId),
      counterId: clearCounterId ? null : (counterId ?? this.counterId),
      pageNumber: pageNumber ?? this.pageNumber,
    );
  }

  Map<String, dynamic> toQueryParams() {
    final map = <String, dynamic>{
      'organizationId': 1,
      'pageNumber': pageNumber,
      'pageSize': 25,
    };
    if (status != null && status!.isNotEmpty) map['status'] = status;
    if (minRating != null) map['minRating'] = minRating;
    if (maxRating != null) map['maxRating'] = maxRating;
    if (processId != null) map['processId'] = processId;
    if (counterId != null) map['counterId'] = counterId;
    return map;
  }
}

final feedbackFilterProvider =
    StateProvider<FeedbackFilterState>((ref) => const FeedbackFilterState());

final feedbackListProvider =
    FutureProvider.autoDispose<FeedbackSurveyListResponse>((ref) async {
  final filter = ref.watch(feedbackFilterProvider);
  final dio = ref.read(dioProvider);
  final response = await dio.get(
    '/api/v1/dqms/feedback',
    queryParameters: filter.toQueryParams(),
  );

  final body = response.data;
  if (body is Map && (body['success'] == true || body['Success'] == true)) {
    final data = body['data'] ?? body['Data'];
    if (data is Map) {
      return FeedbackSurveyListResponse.fromJson(Map<String, dynamic>.from(data));
    }
  }
  return const FeedbackSurveyListResponse(items: [], summary: FeedbackSummaryModel());
});

class PublicFeedbackApiClient {
  final Dio _dio;

  PublicFeedbackApiClient({Dio? dio})
      : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: AppConfig.apiBaseUrl,
              connectTimeout: const Duration(seconds: 8),
              receiveTimeout: const Duration(seconds: 8),
            ));

  Future<PublicFeedbackSurveyModel?> fetchSurvey(String surveyGuid) async {
    final resp = await _dio.get('/api/v1/public/feedback/$surveyGuid');
    final body = resp.data;
    if (body is Map && (body['success'] == true || body['Success'] == true)) {
      final data = body['data'] ?? body['Data'];
      if (data is Map) {
        return PublicFeedbackSurveyModel.fromJson(Map<String, dynamic>.from(data));
      }
    }
    return null;
  }

  Future<({int statusCode, String message})> submitSurvey(
    String surveyGuid,
    int rating,
    String? comment,
  ) async {
    try {
      final resp = await _dio.post(
        '/api/v1/public/feedback/$surveyGuid',
        data: {
          'rating': rating,
          if (comment != null && comment.trim().isNotEmpty) 'comment': comment.trim(),
        },
      );
      final body = resp.data;
      final msg = (body is Map ? (body['message'] ?? body['Message']) : null)?.toString() ??
          'Thank you for your feedback!';
      return (statusCode: resp.statusCode ?? 200, message: msg);
    } on DioException catch (e) {
      final code = e.response?.statusCode ?? 500;
      final body = e.response?.data;
      final msg = (body is Map ? (body['message'] ?? body['Message']) : null)?.toString() ??
          'Unable to submit feedback.';
      return (statusCode: code, message: msg);
    }
  }
}
