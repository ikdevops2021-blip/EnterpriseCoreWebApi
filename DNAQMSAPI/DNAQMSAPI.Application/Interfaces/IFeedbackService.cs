using System.Threading.Tasks;
using AntiGravity.Enterprise.Shared.Core.Models;
using AntiGravity.Enterprise.Shared.Core.Models.DQMS;

namespace DNAQMSAPI.Application.Interfaces
{
    public interface IFeedbackService
    {
        Task<ApiResponse<RequestFeedbackResultDto>> RequestSurveyForCompletedTokenAsync(
            int tokenId,
            int userId,
            string channel = "Email",
            string surveyBaseUrl = "");

        Task<ApiResponse<PublicFeedbackSurveyDto>> GetPublicSurveyAsync(string surveyGuid);

        Task<ApiResponse<SubmitFeedbackResultDto>> SubmitPublicSurveyAsync(
            string surveyGuid,
            SubmitFeedbackRequestDto request);

        Task<ApiResponse<FeedbackSurveyListResponseDto>> GetFeedbackSurveysAsync(
            FeedbackSurveyFilterRequestDto filter);
    }
}
