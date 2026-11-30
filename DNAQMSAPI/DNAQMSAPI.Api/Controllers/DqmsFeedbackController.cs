using System;
using System.Threading.Tasks;
using AntiGravity.Enterprise.Shared.Core.Controllers;
using AntiGravity.Enterprise.Shared.Core.Models;
using AntiGravity.Enterprise.Shared.Core.Models.DQMS;
using DNAQMSAPI.Application.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace DNAQMSAPI.Api.Controllers
{
    [ApiController]
    public class DqmsFeedbackController : ApiControllerBase
    {
        private readonly IFeedbackService _feedbackService;

        public DqmsFeedbackController(IFeedbackService feedbackService)
        {
            _feedbackService = feedbackService;
        }

        /// <summary>
        /// Public endpoint to load customer feedback survey metadata by SurveyGuid (no login required).
        /// </summary>
        [AllowAnonymous]
        [HttpGet("/api/v1/public/feedback/{surveyGuid}")]
        public async Task<IActionResult> GetPublicSurvey(string surveyGuid)
        {
            var result = await _feedbackService.GetPublicSurveyAsync(surveyGuid);
            if (!result.Success)
            {
                return NotFound(result);
            }
            return Ok(result);
        }

        /// <summary>
        /// Public endpoint to submit a 1-5 star rating and optional comment (idempotent, 1-time).
        /// </summary>
        [AllowAnonymous]
        [HttpPost("/api/v1/public/feedback/{surveyGuid}")]
        public async Task<IActionResult> SubmitPublicSurvey(string surveyGuid, [FromBody] SubmitFeedbackRequestDto request)
        {
            if (request == null || request.Rating < 1 || request.Rating > 5)
            {
                return BadRequest(AntiGravity.Enterprise.Shared.Core.Models.ApiResponse<SubmitFeedbackResultDto>.Fail("Rating must be between 1 and 5."));
            }

            var result = await _feedbackService.SubmitPublicSurveyAsync(surveyGuid, request);
            if (result.Success)
            {
                return Ok(result);
            }

            return result.Data?.StatusCode switch
            {
                409 => Conflict(result),
                410 => StatusCode(410, result),
                404 => NotFound(result),
                _ => BadRequest(result)
            };
        }

        /// <summary>
        /// RBAC-gated Staff/Admin endpoint to filter Requested vs. Received CSAT surveys.
        /// </summary>
        [Authorize]
        [HttpGet("/api/v1/dqms/feedback")]
        public async Task<IActionResult> GetFeedbackSurveys(
            [FromQuery] int organizationId = 1,
            [FromQuery] string? status = null,
            [FromQuery] byte? minRating = null,
            [FromQuery] byte? maxRating = null,
            [FromQuery] int? processId = null,
            [FromQuery] int? counterId = null,
            [FromQuery] int? operatorUserId = null,
            [FromQuery] string? channel = null,
            [FromQuery] DateTime? fromDate = null,
            [FromQuery] DateTime? toDate = null,
            [FromQuery] int pageNumber = 1,
            [FromQuery] int pageSize = 25)
        {
            var filter = new FeedbackSurveyFilterRequestDto
            {
                OrganizationId = organizationId,
                Status = status,
                MinRating = minRating,
                MaxRating = maxRating,
                ProcessId = processId,
                CounterId = counterId,
                OperatorUserId = operatorUserId,
                Channel = channel,
                FromDate = fromDate,
                ToDate = toDate,
                PageNumber = pageNumber,
                PageSize = pageSize
            };

            var result = await _feedbackService.GetFeedbackSurveysAsync(filter);
            return ApiResponse(result);
        }
    }
}
