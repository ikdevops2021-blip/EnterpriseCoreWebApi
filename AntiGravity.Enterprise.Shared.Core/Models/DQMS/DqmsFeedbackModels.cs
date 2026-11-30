using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;

namespace AntiGravity.Enterprise.Shared.Core.Models.DQMS
{
    public class RequestFeedbackResultDto
    {
        public int SurveyId { get; set; }
        public string? SurveyGuid { get; set; }
        public bool Enqueued { get; set; }
        public int ErrNo { get; set; }
        public string? ErrMsg { get; set; }
    }

    public class PublicFeedbackSurveyDto
    {
        public string? SurveyGuid { get; set; }
        public int TokenId { get; set; }
        public string TokenNumber { get; set; } = string.Empty;
        public string ProcessName { get; set; } = string.Empty;
        public string? CounterName { get; set; }
        public string Status { get; set; } = "Requested";
        public byte? Rating { get; set; }
        public string? Comment { get; set; }
        public DateTime RequestedAt { get; set; }
        public DateTime? SubmittedAt { get; set; }
        public DateTime ExpiresAt { get; set; }
    }

    public class SubmitFeedbackRequestDto
    {
        [Range(1, 5, ErrorMessage = "Rating must be between 1 and 5.")]
        public byte Rating { get; set; }

        [MaxLength(1000)]
        public string? Comment { get; set; }
    }

    public class SubmitFeedbackResultDto
    {
        public int StatusCode { get; set; }
        public string Message { get; set; } = string.Empty;
    }

    public class FeedbackSurveyFilterRequestDto
    {
        public int OrganizationId { get; set; } = 1;
        public string? Status { get; set; }
        public byte? MinRating { get; set; }
        public byte? MaxRating { get; set; }
        public int? ProcessId { get; set; }
        public int? CounterId { get; set; }
        public int? OperatorUserId { get; set; }
        public string? Channel { get; set; }
        public DateTime? FromDate { get; set; }
        public DateTime? ToDate { get; set; }
        public int PageNumber { get; set; } = 1;
        public int PageSize { get; set; } = 25;
    }

    public class FeedbackSurveyItemDto
    {
        public int Id { get; set; }
        public string SurveyGuid { get; set; } = string.Empty;
        public int TokenId { get; set; }
        public string TokenNumber { get; set; } = string.Empty;
        public int OrganizationId { get; set; }
        public int LocationId { get; set; }
        public int ProcessId { get; set; }
        public string ProcessName { get; set; } = string.Empty;
        public int? CounterId { get; set; }
        public string? CounterName { get; set; }
        public int? OperatorUserId { get; set; }
        public string OperatorName { get; set; } = string.Empty;
        public string Channel { get; set; } = "Email";
        public string Status { get; set; } = "Requested";
        public byte? Rating { get; set; }
        public string? Comment { get; set; }
        public DateTime RequestedAt { get; set; }
        public DateTime? SubmittedAt { get; set; }
        public DateTime ExpiresAt { get; set; }
    }

    public class FeedbackSummaryDto
    {
        public int TotalSurveys { get; set; }
        public int TotalRequested { get; set; }
        public int TotalReceived { get; set; }
        public decimal AverageRating { get; set; }
        public decimal ResponseRatePct { get; set; }
    }

    public class FeedbackSurveyListResponseDto
    {
        public List<FeedbackSurveyItemDto> Items { get; set; } = new();
        public FeedbackSummaryDto Summary { get; set; } = new();
        public int PageNumber { get; set; } = 1;
        public int PageSize { get; set; } = 25;
    }
}
