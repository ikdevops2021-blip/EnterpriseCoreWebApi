using System;
using System.Data;
using System.Linq;
using System.Net;
using System.Threading.Tasks;
using AntiGravity.Enterprise.Shared.Core.Models;
using AntiGravity.Enterprise.Shared.Core.Models.DQMS;
using Dapper;
using DNAQMSAPI.Application.Interfaces;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Logging;

namespace DNAQMSAPI.Infrastructure.Services
{
    public class FeedbackService : IFeedbackService
    {
        private readonly IDapperDBFactory _dbFactory;
        private readonly ILogger<FeedbackService> _logger;
        private readonly string _defaultSurveyBaseUrl;

        public FeedbackService(
            IDapperDBFactory dbFactory,
            ILogger<FeedbackService> logger,
            IConfiguration? configuration = null)
        {
            _dbFactory = dbFactory;
            _logger = logger;
            _defaultSurveyBaseUrl = configuration?["App:FrontendBaseUrl"]?.TrimEnd('/') ?? string.Empty;
        }

        public async Task<ApiResponse<RequestFeedbackResultDto>> RequestSurveyForCompletedTokenAsync(
            int tokenId,
            int userId,
            string channel = "Email",
            string surveyBaseUrl = "")
        {
            if (tokenId <= 0)
            {
                return ApiResponse<RequestFeedbackResultDto>.Fail("Invalid tokenId.");
            }

            try
            {
                var baseUrl = string.IsNullOrWhiteSpace(surveyBaseUrl) ? _defaultSurveyBaseUrl : surveyBaseUrl.TrimEnd('/');
                var parameters = new DynamicParameters();
                parameters.Add("p_TokenId", tokenId);
                parameters.Add("p_Channel", string.IsNullOrWhiteSpace(channel) ? "Email" : channel.Trim());
                parameters.Add("p_SurveyBaseUrl", baseUrl);
                parameters.Add("p_UserId", userId > 0 ? userId : 1);

                var result = await _dbFactory.QuerySingleAsync<RequestFeedbackResultDto>(
                    "PR_IU_RequestFeedbackSurvey",
                    parameters,
                    commandType: CommandType.StoredProcedure);

                if (result == null)
                {
                    return ApiResponse<RequestFeedbackResultDto>.Fail("No result returned from PR_IU_RequestFeedbackSurvey.");
                }

                if (result.ErrNo != 0)
                {
                    return ApiResponse<RequestFeedbackResultDto>.Fail(result.ErrMsg ?? "Failed to request feedback survey.");
                }

                return ApiResponse<RequestFeedbackResultDto>.Ok(result, result.ErrMsg ?? "Survey processed.");
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error requesting feedback survey for TokenId {TokenId}", tokenId);
                return ApiResponse<RequestFeedbackResultDto>.Fail($"Failed to request feedback survey: {ex.Message}");
            }
        }

        public async Task<ApiResponse<PublicFeedbackSurveyDto>> GetPublicSurveyAsync(string surveyGuid)
        {
            if (string.IsNullOrWhiteSpace(surveyGuid) || !Guid.TryParse(surveyGuid, out _))
            {
                return ApiResponse<PublicFeedbackSurveyDto>.Fail("Survey link not found.");
            }

            try
            {
                var parameters = new DynamicParameters();
                parameters.Add("p_SurveyGuid", surveyGuid.Trim());

                var survey = await _dbFactory.QuerySingleAsync<PublicFeedbackSurveyDto>(
                    "PR_S_PublicFeedbackSurvey",
                    parameters,
                    commandType: CommandType.StoredProcedure);

                if (survey == null || string.IsNullOrWhiteSpace(survey.SurveyGuid))
                {
                    return ApiResponse<PublicFeedbackSurveyDto>.Fail("Survey link not found.");
                }

                return ApiResponse<PublicFeedbackSurveyDto>.Ok(survey);
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error loading public feedback survey {SurveyGuid}", surveyGuid);
                return ApiResponse<PublicFeedbackSurveyDto>.Fail($"Failed to load survey: {ex.Message}");
            }
        }

        public async Task<ApiResponse<SubmitFeedbackResultDto>> SubmitPublicSurveyAsync(
            string surveyGuid,
            SubmitFeedbackRequestDto request)
        {
            if (request == null || request.Rating < 1 || request.Rating > 5)
            {
                return ApiResponse<SubmitFeedbackResultDto>.Fail("Rating must be between 1 and 5.");
            }

            if (string.IsNullOrWhiteSpace(surveyGuid) || !Guid.TryParse(surveyGuid, out _))
            {
                return ApiResponse<SubmitFeedbackResultDto>.Fail("Survey link not found.");
            }

            try
            {
                var sanitizedComment = string.IsNullOrWhiteSpace(request.Comment)
                    ? null
                    : WebUtility.HtmlEncode(request.Comment.Trim());

                if (sanitizedComment != null && sanitizedComment.Length > 1000)
                {
                    sanitizedComment = sanitizedComment.Substring(0, 1000);
                }

                var parameters = new DynamicParameters();
                parameters.Add("p_SurveyGuid", surveyGuid.Trim());
                parameters.Add("p_Rating", request.Rating);
                parameters.Add("p_Comment", sanitizedComment);

                var result = await _dbFactory.QuerySingleAsync<SubmitFeedbackResultDto>(
                    "PR_IU_SubmitFeedbackSurvey",
                    parameters,
                    commandType: CommandType.StoredProcedure);

                if (result == null)
                {
                    return ApiResponse<SubmitFeedbackResultDto>.Fail("Unable to submit feedback.");
                }

                if (result.StatusCode == 200)
                {
                    return ApiResponse<SubmitFeedbackResultDto>.Ok(result, result.Message);
                }

                var failResp = ApiResponse<SubmitFeedbackResultDto>.Fail(result.Message);
                failResp.Data = result;
                return failResp;
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error submitting public feedback survey {SurveyGuid}", surveyGuid);
                return ApiResponse<SubmitFeedbackResultDto>.Fail($"Failed to submit feedback: {ex.Message}");
            }
        }

        public async Task<ApiResponse<FeedbackSurveyListResponseDto>> GetFeedbackSurveysAsync(
            FeedbackSurveyFilterRequestDto filter)
        {
            filter ??= new FeedbackSurveyFilterRequestDto();

            try
            {
                var parameters = new DynamicParameters();
                parameters.Add("p_OrganizationId", filter.OrganizationId > 0 ? filter.OrganizationId : 1);
                parameters.Add("p_Status", filter.Status);
                parameters.Add("p_MinRating", filter.MinRating);
                parameters.Add("p_MaxRating", filter.MaxRating);
                parameters.Add("p_ProcessId", filter.ProcessId);
                parameters.Add("p_CounterId", filter.CounterId);
                parameters.Add("p_OperatorUserId", filter.OperatorUserId);
                parameters.Add("p_Channel", filter.Channel);
                parameters.Add("p_FromDate", filter.FromDate);
                parameters.Add("p_ToDate", filter.ToDate);
                parameters.Add("p_PageNumber", filter.PageNumber < 1 ? 1 : filter.PageNumber);
                parameters.Add("p_PageSize", Math.Clamp(filter.PageSize, 1, 100));

                using var multi = await _dbFactory.QueryMultipleAsync(
                    "PR_S_FeedbackSurveys",
                    parameters);

                var items = (await multi.ReadAsync<FeedbackSurveyItemDto>()).ToList();
                var summary = await multi.ReadFirstOrDefaultAsync<FeedbackSummaryDto>() ?? new FeedbackSummaryDto();

                return ApiResponse<FeedbackSurveyListResponseDto>.Ok(new FeedbackSurveyListResponseDto
                {
                    Items = items,
                    Summary = summary,
                    PageNumber = filter.PageNumber < 1 ? 1 : filter.PageNumber,
                    PageSize = Math.Clamp(filter.PageSize, 1, 100)
                });
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error querying feedback surveys for Org {OrgId}", filter.OrganizationId);
                return ApiResponse<FeedbackSurveyListResponseDto>.Fail($"Failed to retrieve feedback surveys: {ex.Message}");
            }
        }
    }
}
