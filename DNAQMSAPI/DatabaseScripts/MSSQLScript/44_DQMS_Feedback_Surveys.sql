-- ============================================================================================
-- DQMS CSAT / NPS SURVEY FEEDBACK ENGINE (MSSQL)
-- Script Number: 44_DQMS_Feedback_Surveys.sql
-- Description:
--   1. Adds optional CustomerEmail column to TokenTransaction for Stage 1 email surveys.
--   2. Fixes PR_IU_EmailQueue to reference OrganizationId (matching EmailQueue schema).
--   3. Creates FeedbackSurvey table with covered & unique indexes.
--   4. Creates PR_IU_RequestFeedbackSurvey, PR_S_PublicFeedbackSurvey,
--      PR_IU_SubmitFeedbackSurvey, PR_S_FeedbackSurveys, and PR_IU_ScrubFeedbackPii.
--   5. Seeds PERM_FEEDBACK_VIEW permission and /admin/feedback navigation menu entry.
-- ============================================================================================

-- 1. Add CustomerEmail to TokenTransaction
IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N'[dbo].[TokenTransaction]') AND name = 'CustomerEmail')
BEGIN
    ALTER TABLE [dbo].[TokenTransaction] ADD [CustomerEmail] NVARCHAR(255) NULL;
END;
GO

-- 2. Fix PR_IU_EmailQueue to use OrganizationId (matches 002_EmailQueue.sql)
CREATE OR ALTER PROCEDURE dbo.PR_IU_EmailQueue
    @p_QueueId         NVARCHAR(36),
    @p_OrganizationId  INT,
    @p_RecipientTo     NVARCHAR(MAX),
    @p_RecipientCc     NVARCHAR(MAX) = NULL,
    @p_RecipientBcc    NVARCHAR(MAX) = NULL,
    @p_Subject         NVARCHAR(500),
    @p_Body            NVARCHAR(MAX),
    @p_IsHtml          BIT,
    @p_Priority        INT,
    @p_UID             INT
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO EmailQueue (
        QueueId, OrganizationId, RecipientTo, RecipientCc, RecipientBcc, Subject, Body, IsHtml,
        Status, Priority, RetryCount, MaxRetryCount, CreatedBy, CreateDate, ModifiedBy, ModifyDate, IsDeleted
    ) VALUES (
        @p_QueueId, @p_OrganizationId, @p_RecipientTo, @p_RecipientCc, @p_RecipientBcc, @p_Subject, @p_Body, @p_IsHtml,
        0, @p_Priority, 0, 3, @p_UID, GETDATE(), @p_UID, GETDATE(), 0
    );

    SELECT @p_QueueId AS ID, 0 AS ErrNo, @@ROWCOUNT AS RowsCount, '' AS ErrMsg, 0 AS ErrLine;
END;
GO

-- 3. Create FeedbackSurvey Table
IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'FeedbackSurvey')
BEGIN
    CREATE TABLE dbo.FeedbackSurvey (
        Id               INT IDENTITY(1,1) PRIMARY KEY,
        SurveyGuid       UNIQUEIDENTIFIER NOT NULL DEFAULT NEWID(),
        TokenId          INT NOT NULL,
        OrganizationId   INT NOT NULL,
        LocationId       INT NOT NULL,
        ProcessId        INT NOT NULL,
        CounterId        INT NULL,
        OperatorUserId   INT NULL,
        Channel          NVARCHAR(20) NOT NULL DEFAULT 'Email',
        RecipientAddress NVARCHAR(255) NULL,
        Status           NVARCHAR(20) NOT NULL DEFAULT 'Requested',
        Rating           TINYINT NULL CONSTRAINT CK_FeedbackSurvey_Rating CHECK (Rating IS NULL OR (Rating BETWEEN 1 AND 5)),
        Comment          NVARCHAR(1000) NULL,
        RequestedAt      DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
        SubmittedAt      DATETIME2 NULL,
        ExpiresAt        DATETIME2 NOT NULL,
        CreatedBy        INT NOT NULL DEFAULT 1,
        CreatedDate      DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
        ModifiedBy       INT NOT NULL DEFAULT 1,
        ModifiedDate     DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
        IsDeleted        BIT NOT NULL DEFAULT 0
    );
END;
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_FeedbackSurvey_SurveyGuid' AND object_id = OBJECT_ID('dbo.FeedbackSurvey'))
BEGIN
    CREATE UNIQUE INDEX UX_FeedbackSurvey_SurveyGuid ON dbo.FeedbackSurvey (SurveyGuid);
END;
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_FeedbackSurvey_TokenId_Channel' AND object_id = OBJECT_ID('dbo.FeedbackSurvey'))
BEGIN
    CREATE UNIQUE INDEX UX_FeedbackSurvey_TokenId_Channel ON dbo.FeedbackSurvey (TokenId, Channel) WHERE IsDeleted = 0;
END;
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_FeedbackSurvey_Org_Status_Rating_Date' AND object_id = OBJECT_ID('dbo.FeedbackSurvey'))
BEGIN
    CREATE INDEX IX_FeedbackSurvey_Org_Status_Rating_Date
        ON dbo.FeedbackSurvey (OrganizationId, Status, Rating, RequestedAt DESC)
        INCLUDE (ProcessId, CounterId, OperatorUserId, Channel, TokenId);
END;
GO

-- 4. PR_IU_RequestFeedbackSurvey
CREATE OR ALTER PROCEDURE dbo.PR_IU_RequestFeedbackSurvey
    @p_TokenId        INT,
    @p_Channel        NVARCHAR(20) = 'Email',
    @p_SurveyBaseUrl  NVARCHAR(500) = '',
    @p_UserId         INT = 1
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @v_OrgId INT, @v_LocId INT, @v_ProcId INT, @v_CounterId INT, @v_OpUserId INT;
    DECLARE @v_TokenNumber NVARCHAR(20), @v_CustName NVARCHAR(100), @v_CustEmail NVARCHAR(255);
    DECLARE @v_ProcName NVARCHAR(100), @v_IsFeedBack BIT, @v_IsEmail BIT;

    SELECT TOP 1
        @v_OrgId      = t.OrganizationId,
        @v_LocId      = t.LocationId,
        @v_ProcId     = t.ProcessId,
        @v_CounterId  = t.CounterId,
        @v_OpUserId   = t.UserId,
        @v_TokenNumber = t.TokenNumber,
        @v_CustName   = ISNULL(t.CustomerName, 'Valued Customer'),
        @v_CustEmail  = LTRIM(RTRIM(ISNULL(t.CustomerEmail, ''))),
        @v_ProcName   = ISNULL(p.ProcessName, 'Service'),
        @v_IsFeedBack = ISNULL(p.IsFeedBack, 0),
        @v_IsEmail    = ISNULL(p.IsEmail, 0)
    FROM dbo.TokenTransaction t
    INNER JOIN dbo.Process p ON p.Id = t.ProcessId
    WHERE t.Id = @p_TokenId AND ISNULL(t.IsDeleted, 0) = 0;

    IF @v_OrgId IS NULL
    BEGIN
        SELECT 0 AS SurveyId, CAST(NULL AS NVARCHAR(36)) AS SurveyGuid, CAST(0 AS BIT) AS Enqueued, 404 AS ErrNo, 'Token not found.' AS ErrMsg;
        RETURN;
    END

    IF @v_IsFeedBack = 0
    BEGIN
        SELECT 0 AS SurveyId, CAST(NULL AS NVARCHAR(36)) AS SurveyGuid, CAST(0 AS BIT) AS Enqueued, 0 AS ErrNo, 'Feedback disabled for process.' AS ErrMsg;
        RETURN;
    END

    IF @p_Channel = 'Email' AND (@v_IsEmail = 0 OR @v_CustEmail = '')
    BEGIN
        SELECT 0 AS SurveyId, CAST(NULL AS NVARCHAR(36)) AS SurveyGuid, CAST(0 AS BIT) AS Enqueued, 0 AS ErrNo, 'Email feedback skipped (IsEmail=0 or missing CustomerEmail).' AS ErrMsg;
        RETURN;
    END

    IF EXISTS (SELECT 1 FROM dbo.FeedbackSurvey WHERE TokenId = @p_TokenId AND Channel = @p_Channel AND IsDeleted = 0)
    BEGIN
        SELECT TOP 1
            Id AS SurveyId,
            CAST(SurveyGuid AS NVARCHAR(36)) AS SurveyGuid,
            CAST(0 AS BIT) AS Enqueued,
            0 AS ErrNo,
            'Survey already requested.' AS ErrMsg
        FROM dbo.FeedbackSurvey
        WHERE TokenId = @p_TokenId AND Channel = @p_Channel AND IsDeleted = 0;
        RETURN;
    END

    DECLARE @v_SurveyGuid UNIQUEIDENTIFIER = NEWID();
    DECLARE @v_SurveyId INT;
    DECLARE @v_Now DATETIME2 = SYSUTCDATETIME();

    INSERT INTO dbo.FeedbackSurvey (
        SurveyGuid, TokenId, OrganizationId, LocationId, ProcessId, CounterId, OperatorUserId,
        Channel, RecipientAddress, Status, RequestedAt, ExpiresAt, CreatedBy, CreatedDate, ModifiedBy, ModifiedDate, IsDeleted
    ) VALUES (
        @v_SurveyGuid, @p_TokenId, @v_OrgId, @v_LocId, @v_ProcId, @v_CounterId, @v_OpUserId,
        @p_Channel, @v_CustEmail, 'Requested', @v_Now, DATEADD(DAY, 7, @v_Now), @p_UserId, @v_Now, @p_UserId, @v_Now, 0
    );

    SET @v_SurveyId = SCOPE_IDENTITY();

    IF @p_Channel = 'Email'
    BEGIN
        DECLARE @v_QueueId UNIQUEIDENTIFIER = NEWID();
        DECLARE @v_Link NVARCHAR(600) = CONCAT(ISNULL(@p_SurveyBaseUrl, ''), '/feedback/', CAST(@v_SurveyGuid AS NVARCHAR(36)));
        DECLARE @v_Subject NVARCHAR(500) = CONCAT('How was your ', @v_ProcName, ' experience? (Token ', @v_TokenNumber, ')');
        DECLARE @v_Body NVARCHAR(MAX) = CONCAT(
            '<p>Hello ', @v_CustName, ',</p>',
            '<p>Thank you for visiting us for <strong>', @v_ProcName, '</strong> (Token <strong>', @v_TokenNumber, '</strong>).</p>',
            '<p>Please take 15 seconds to rate your service experience (1-5 stars):</p>',
            '<p><a href="', @v_Link, '" style="display:inline-block;padding:12px 24px;background:#2563EB;color:#FFFFFF;text-decoration:none;border-radius:8px;font-weight:bold;">Rate Your Visit</a></p>',
            '<p>Or copy this link: ', @v_Link, '</p>'
        );

        INSERT INTO dbo.EmailQueue (
            QueueId, OrganizationId, RecipientTo, Subject, Body, IsHtml, Status, Priority, RetryCount, MaxRetryCount,
            CreatedBy, CreateDate, ModifiedBy, ModifyDate, IsDeleted
        ) VALUES (
            @v_QueueId, @v_OrgId, @v_CustEmail, @v_Subject, @v_Body, 1, 0, 10, 0, 3,
            @p_UserId, GETDATE(), @p_UserId, GETDATE(), 0
        );
    END

    SELECT @v_SurveyId AS SurveyId, CAST(@v_SurveyGuid AS NVARCHAR(36)) AS SurveyGuid, CAST(1 AS BIT) AS Enqueued, 0 AS ErrNo, 'Survey requested.' AS ErrMsg;
END;
GO

-- 5. PR_S_PublicFeedbackSurvey
CREATE OR ALTER PROCEDURE dbo.PR_S_PublicFeedbackSurvey
    @p_SurveyGuid NVARCHAR(36)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @v_Guid UNIQUEIDENTIFIER = TRY_CAST(@p_SurveyGuid AS UNIQUEIDENTIFIER);
    IF @v_Guid IS NULL
    BEGIN
        SELECT CAST(NULL AS NVARCHAR(36)) AS SurveyGuid, 'NotFound' AS Status;
        RETURN;
    END

    SELECT TOP 1
        CAST(f.SurveyGuid AS NVARCHAR(36)) AS SurveyGuid,
        f.TokenId,
        t.TokenNumber,
        p.ProcessName,
        c.CounterName,
        CASE
            WHEN f.Status = 'Requested' AND f.ExpiresAt <= SYSUTCDATETIME() THEN 'Expired'
            ELSE f.Status
        END AS Status,
        f.Rating,
        f.Comment,
        f.RequestedAt,
        f.SubmittedAt,
        f.ExpiresAt
    FROM dbo.FeedbackSurvey f
    INNER JOIN dbo.TokenTransaction t ON t.Id = f.TokenId
    INNER JOIN dbo.Process p ON p.Id = f.ProcessId
    LEFT JOIN dbo.Counter c ON c.Id = f.CounterId
    WHERE f.SurveyGuid = @v_Guid AND f.IsDeleted = 0;
END;
GO

-- 6. PR_IU_SubmitFeedbackSurvey (Atomic 1-time submission)
CREATE OR ALTER PROCEDURE dbo.PR_IU_SubmitFeedbackSurvey
    @p_SurveyGuid NVARCHAR(36),
    @p_Rating     TINYINT,
    @p_Comment    NVARCHAR(1000) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @p_Rating < 1 OR @p_Rating > 5
    BEGIN
        SELECT 400 AS StatusCode, 'Rating must be between 1 and 5.' AS Message;
        RETURN;
    END

    DECLARE @v_Guid UNIQUEIDENTIFIER = TRY_CAST(@p_SurveyGuid AS UNIQUEIDENTIFIER);
    IF @v_Guid IS NULL
    BEGIN
        SELECT 404 AS StatusCode, 'Survey link not found.' AS Message;
        RETURN;
    END

    UPDATE dbo.FeedbackSurvey
    SET Rating       = @p_Rating,
        Comment      = NULLIF(LTRIM(RTRIM(@p_Comment)), ''),
        Status       = 'Received',
        SubmittedAt  = SYSUTCDATETIME(),
        ModifiedDate = SYSUTCDATETIME()
    WHERE SurveyGuid = @v_Guid
      AND Status = 'Requested'
      AND ExpiresAt > SYSUTCDATETIME()
      AND IsDeleted = 0;

    IF @@ROWCOUNT = 1
    BEGIN
        SELECT 200 AS StatusCode, 'Thank you for your feedback!' AS Message;
        RETURN;
    END

    DECLARE @v_Status NVARCHAR(20), @v_ExpiresAt DATETIME2;
    SELECT TOP 1 @v_Status = Status, @v_ExpiresAt = ExpiresAt
    FROM dbo.FeedbackSurvey
    WHERE SurveyGuid = @v_Guid AND IsDeleted = 0;

    IF @v_Status IS NULL
        SELECT 404 AS StatusCode, 'Survey link not found.' AS Message;
    ELSE IF @v_Status = 'Received'
        SELECT 409 AS StatusCode, 'Feedback has already been submitted for this visit.' AS Message;
    ELSE
        SELECT 410 AS StatusCode, 'This survey link has expired.' AS Message;
END;
GO

-- 7. PR_S_FeedbackSurveys (Paginated Filter + Summary)
CREATE OR ALTER PROCEDURE dbo.PR_S_FeedbackSurveys
    @p_OrganizationId INT,
    @p_Status         NVARCHAR(20) = NULL,
    @p_MinRating      TINYINT = NULL,
    @p_MaxRating      TINYINT = NULL,
    @p_ProcessId      INT = NULL,
    @p_CounterId      INT = NULL,
    @p_OperatorUserId INT = NULL,
    @p_Channel        NVARCHAR(20) = NULL,
    @p_FromDate       DATETIME2 = NULL,
    @p_ToDate         DATETIME2 = NULL,
    @p_PageNumber     INT = 1,
    @p_PageSize       INT = 25
AS
BEGIN
    SET NOCOUNT ON;

    IF @p_PageNumber < 1 SET @p_PageNumber = 1;
    IF @p_PageSize < 1 SET @p_PageSize = 25;
    IF @p_PageSize > 100 SET @p_PageSize = 100;

    DECLARE @v_Offset INT = (@p_PageNumber - 1) * @p_PageSize;

    SELECT
        f.Id,
        CAST(f.SurveyGuid AS NVARCHAR(36)) AS SurveyGuid,
        f.TokenId,
        t.TokenNumber,
        f.OrganizationId,
        f.LocationId,
        f.ProcessId,
        p.ProcessName,
        f.CounterId,
        c.CounterName,
        f.OperatorUserId,
        ISNULL(u.DisplayName, '') AS OperatorName,
        f.Channel,
        f.Status,
        f.Rating,
        f.Comment,
        f.RequestedAt,
        f.SubmittedAt,
        f.ExpiresAt
    FROM dbo.FeedbackSurvey f
    INNER JOIN dbo.TokenTransaction t ON t.Id = f.TokenId
    INNER JOIN dbo.Process p ON p.Id = f.ProcessId
    LEFT JOIN dbo.Counter c ON c.Id = f.CounterId
    LEFT JOIN dbo.[User] u ON u.Id = f.OperatorUserId
    WHERE f.OrganizationId = @p_OrganizationId
      AND f.IsDeleted = 0
      AND (@p_Status IS NULL OR @p_Status = '' OR f.Status = @p_Status)
      AND (@p_MinRating IS NULL OR f.Rating >= @p_MinRating)
      AND (@p_MaxRating IS NULL OR f.Rating <= @p_MaxRating)
      AND (@p_ProcessId IS NULL OR @p_ProcessId <= 0 OR f.ProcessId = @p_ProcessId)
      AND (@p_CounterId IS NULL OR @p_CounterId <= 0 OR f.CounterId = @p_CounterId)
      AND (@p_OperatorUserId IS NULL OR @p_OperatorUserId <= 0 OR f.OperatorUserId = @p_OperatorUserId)
      AND (@p_Channel IS NULL OR @p_Channel = '' OR f.Channel = @p_Channel)
      AND (@p_FromDate IS NULL OR f.RequestedAt >= @p_FromDate)
      AND (@p_ToDate IS NULL OR f.RequestedAt <= @p_ToDate)
    ORDER BY f.RequestedAt DESC
    OFFSET @v_Offset ROWS FETCH NEXT @p_PageSize ROWS ONLY;

    SELECT
        COUNT(*) AS TotalSurveys,
        SUM(CASE WHEN f.Status = 'Requested' THEN 1 ELSE 0 END) AS TotalRequested,
        SUM(CASE WHEN f.Status = 'Received' THEN 1 ELSE 0 END) AS TotalReceived,
        CAST(ISNULL(AVG(CAST(f.Rating AS DECIMAL(5,2))), 0) AS DECIMAL(5,2)) AS AverageRating,
        CAST(CASE WHEN COUNT(*) = 0 THEN 0 ELSE (SUM(CASE WHEN f.Status = 'Received' THEN 1.0 ELSE 0.0 END) / COUNT(*)) * 100.0 END AS DECIMAL(5,2)) AS ResponseRatePct
    FROM dbo.FeedbackSurvey f
    WHERE f.OrganizationId = @p_OrganizationId
      AND f.IsDeleted = 0
      AND (@p_ProcessId IS NULL OR @p_ProcessId <= 0 OR f.ProcessId = @p_ProcessId)
      AND (@p_CounterId IS NULL OR @p_CounterId <= 0 OR f.CounterId = @p_CounterId)
      AND (@p_OperatorUserId IS NULL OR @p_OperatorUserId <= 0 OR f.OperatorUserId = @p_OperatorUserId)
      AND (@p_FromDate IS NULL OR f.RequestedAt >= @p_FromDate)
      AND (@p_ToDate IS NULL OR f.RequestedAt <= @p_ToDate);
END;
GO

-- 8. GDPR Scrubbing Procedure for CustomerEmail & FeedbackSurvey RecipientAddress
CREATE OR ALTER PROCEDURE dbo.PR_IU_ScrubFeedbackPii
    @p_OrganizationId INT,
    @p_TokenId        INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE dbo.TokenTransaction
    SET CustomerEmail = NULL,
        ModifiedDate  = GETDATE()
    WHERE OrganizationId = @p_OrganizationId
      AND (@p_TokenId IS NULL OR Id = @p_TokenId)
      AND CustomerEmail IS NOT NULL;

    UPDATE dbo.FeedbackSurvey
    SET RecipientAddress = '[ANONYMIZED-GDPR-ART17]',
        ModifiedDate     = SYSUTCDATETIME()
    WHERE OrganizationId = @p_OrganizationId
      AND (@p_TokenId IS NULL OR TokenId = @p_TokenId)
      AND RecipientAddress IS NOT NULL;
END;
GO

-- 9. Seed Permission & Navigation Menu Entry (/admin/feedback)
IF EXISTS (SELECT 1 FROM sys.tables WHERE name = 'Permission')
BEGIN
    IF NOT EXISTS (SELECT 1 FROM dbo.Permission WHERE PermissionCode = 'PERM_FEEDBACK_VIEW')
    BEGIN
        INSERT INTO dbo.Permission (PermissionCode, PermissionName, ModuleName, Description, IsActive, CreatedBy, CreatedDate, ModifiedBy, ModifiedDate)
        VALUES ('PERM_FEEDBACK_VIEW', 'View CSAT Feedback Console', 'DQMS', 'Allows viewing and filtering CSAT / NPS customer feedback surveys', 1, 1, GETDATE(), 1, GETDATE());
    END
END;
GO

IF EXISTS (SELECT 1 FROM sys.tables WHERE name = 'NavigationMenu')
BEGIN
    IF NOT EXISTS (SELECT 1 FROM dbo.NavigationMenu WHERE RoutePath = '/admin/feedback' AND IsDeleted = 0)
    BEGIN
        INSERT INTO dbo.NavigationMenu (Title, IconName, RoutePath, SortOrder, ParentId, RequiredPermission, IsActive, CreatedBy, CreatedDate, ModifiedBy, ModifiedDate, IsDeleted)
        VALUES ('Feedback & CSAT', 'feedback_rounded', '/admin/feedback', 19, NULL, 'PERM_FEEDBACK_VIEW', 1, 1, GETDATE(), 1, GETDATE(), 0);
    END
END;
GO
