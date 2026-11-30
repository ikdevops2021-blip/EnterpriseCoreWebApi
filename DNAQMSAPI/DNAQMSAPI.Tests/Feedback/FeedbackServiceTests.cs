using System;
using System.Collections.Generic;
using System.Data;
using System.Threading;
using System.Threading.Tasks;
using AntiGravity.Enterprise.Shared.Core.Models.DQMS;
using Dapper;
using DNAQMSAPI.Application.Email.DTOs;
using DNAQMSAPI.Application.Email.Interfaces;
using DNAQMSAPI.Application.Interfaces;
using DNAQMSAPI.Infrastructure.Email;
using DNAQMSAPI.Infrastructure.Services;
using Microsoft.Extensions.Logging.Abstractions;
using Xunit;

namespace DNAQMSAPI.Tests.Feedback;

internal sealed class FakeDapperDbFactory : IDapperDBFactory
{
    public string? LastSql { get; private set; }
    public List<string> ExecutedSqls { get; } = new();
    public object? LastParameters { get; private set; }
    public Func<string, object?, object?>? OnQuerySingle { get; set; }
    public Func<string, object?, IEnumerable<object>>? OnQueryAsync { get; set; }

    public IDbConnection GetConnection(string? connectionName = null) => throw new NotSupportedException();
    public IDbConnection GetConnectionForRegion(string dataRegion) => throw new NotSupportedException();
    public IDbConnection GetConnectionForOrganization(int organizationId) => throw new NotSupportedException();
    public void RegisterOrganizationRegion(int organizationId, string dataRegion) { }
    public string? ResolveRegionForOrganization(int organizationId) => null;
    public void BeginTransaction(string? databaseName = null) { }
    public void CommitTransaction() { }
    public void RollbackTransaction() { }

    public Task<IEnumerable<T?>> QueryAsync<T>(string sql, object? parameters = null, string? connectionName = null, CommandType commandType = CommandType.Text)
    {
        LastSql = sql;
        ExecutedSqls.Add(sql);
        LastParameters = parameters;
        if (OnQueryAsync != null)
        {
            var items = OnQueryAsync(sql, parameters);
            var typed = new List<T?>();
            foreach (var item in items)
            {
                if (item is T t) typed.Add(t);
            }
            return Task.FromResult<IEnumerable<T?>>(typed);
        }
        return Task.FromResult<IEnumerable<T?>>(Array.Empty<T?>());
    }

    public Task<T?> QuerySingleAsync<T>(string sql, object? parameters = null, string? connectionName = null, CommandType commandType = CommandType.Text)
    {
        LastSql = sql;
        ExecutedSqls.Add(sql);
        LastParameters = parameters;
        if (OnQuerySingle != null)
        {
            var res = OnQuerySingle(sql, parameters);
            return Task.FromResult(res is T t ? t : default);
        }
        return Task.FromResult(default(T));
    }

    public Task<int> ExecuteAsync(string sql, object? parameters = null, string? connectionName = null, CommandType commandType = CommandType.Text)
    {
        LastSql = sql;
        ExecutedSqls.Add(sql);
        LastParameters = parameters;
        return Task.FromResult(1);
    }

    public Task<IEnumerable<dynamic>> QueryStoredProcedureAsync(string procedureName, object? parameters = null, string? connectionName = null) =>
        Task.FromResult<IEnumerable<dynamic>>(Array.Empty<dynamic>());

    public Task<SqlMapper.GridReader> QueryMultipleAsync(string storedProcedure, object? parameters = null, string? connectionName = null) =>
        throw new NotSupportedException();

    public Task<IEnumerable<IEnumerable<dynamic?>>> QueryMultipleStoredProcedureAsync(string procedureName, object? parameters = null, IDbTransaction? transaction = null, string? connectionName = null) =>
        throw new NotSupportedException();

    public string GetDefaultConnectionName() => "DefaultConnection";
    public List<string> GetAvailableConnectionNames() => new() { "DefaultConnection" };
}

internal sealed class FakeEmailGateway : IGenericEmailGateway
{
    public List<EmailRequest> SentRequests { get; } = new();

    public Task<(bool Success, string Error)> SendEmailAsync(EmailRequest request, MailServerConfig config)
    {
        SentRequests.Add(request);
        return Task.FromResult<(bool, string)>((true, string.Empty));
    }
}

public class FeedbackServiceTests
{
    [Fact]
    public async Task RequestSurvey_InvalidTokenId_ReturnsFailWithoutDbCall()
    {
        var db = new FakeDapperDbFactory();
        var svc = new FeedbackService(db, NullLogger<FeedbackService>.Instance);

        var res = await svc.RequestSurveyForCompletedTokenAsync(0, 1);

        Assert.False(res.Success);
        Assert.Null(db.LastSql);
    }

    [Fact]
    public async Task RequestSurvey_DisabledFlag_ReturnsOkWithEnqueuedFalse()
    {
        var db = new FakeDapperDbFactory
        {
            OnQuerySingle = (_, _) => new RequestFeedbackResultDto
            {
                SurveyId = 0,
                Enqueued = false,
                ErrNo = 0,
                ErrMsg = "Feedback disabled for process."
            }
        };
        var svc = new FeedbackService(db, NullLogger<FeedbackService>.Instance);

        var res = await svc.RequestSurveyForCompletedTokenAsync(42, 7);

        Assert.True(res.Success);
        Assert.NotNull(res.Data);
        Assert.False(res.Data!.Enqueued);
        Assert.Equal("PR_IU_RequestFeedbackSurvey", db.LastSql);
    }

    [Theory]
    [InlineData(0)]
    [InlineData(6)]
    public async Task SubmitPublicSurvey_OutOfRangeRating_RejectsBeforeDb(byte rating)
    {
        var db = new FakeDapperDbFactory();
        var svc = new FeedbackService(db, NullLogger<FeedbackService>.Instance);

        var res = await svc.SubmitPublicSurveyAsync(Guid.NewGuid().ToString(), new SubmitFeedbackRequestDto { Rating = rating });

        Assert.False(res.Success);
        Assert.Null(db.LastSql);
    }

    [Fact]
    public async Task SubmitPublicSurvey_DuplicateOrExpired_Returns409Or410()
    {
        var db = new FakeDapperDbFactory
        {
            OnQuerySingle = (_, _) => new SubmitFeedbackResultDto
            {
                StatusCode = 409,
                Message = "Feedback has already been submitted for this visit."
            }
        };
        var svc = new FeedbackService(db, NullLogger<FeedbackService>.Instance);

        var res = await svc.SubmitPublicSurveyAsync(Guid.NewGuid().ToString(), new SubmitFeedbackRequestDto
        {
            Rating = 5,
            Comment = "<script>alert(1)</script> Great!"
        });

        Assert.False(res.Success);
        Assert.Equal(409, res.Data?.StatusCode);
        var dynParams = Assert.IsType<DynamicParameters>(db.LastParameters);
        var encodedComment = dynParams.Get<string>("p_Comment");
        Assert.DoesNotContain("<script>", encodedComment);
        Assert.Contains("&lt;script&gt;", encodedComment);
    }

    [Fact]
    public async Task EmailQueueProcessor_UsesOrganizationIdInsteadOfCenterId()
    {
        dynamic row = new System.Dynamic.ExpandoObject();
        row.QueueId = Guid.NewGuid();
        row.OrganizationId = 3;
        row.RecipientTo = "customer@example.com";
        row.RecipientCc = null;
        row.RecipientBcc = null;
        row.Subject = "Rate your visit";
        row.Body = "<p>Click here</p>";
        row.IsHtml = true;
        row.RetryCount = 0;

        var db = new FakeDapperDbFactory
        {
            OnQueryAsync = (_, _) => new object[] { row },
            OnQuerySingle = (_, _) => new MailServerConfig
            {
                SmtpHost = "smtp.example.com",
                SmtpPort = 587,
                SmtpUser = "noreply@example.com",
                SmtpPass = "secret"
            }
        };
        var gateway = new FakeEmailGateway();
        var processor = new EmailQueueProcessor(db, gateway, NullLogger<EmailQueueProcessor>.Instance);

        await processor.ProcessQueueAsync(CancellationToken.None);

        Assert.Contains(db.ExecutedSqls, s => s.Contains("OrganizationId") && !s.Contains("CenterId"));
        Assert.Single(gateway.SentRequests);
        Assert.Equal("customer@example.com", gateway.SentRequests[0].To[0]);
    }
}
