-- ============================================================================================
-- DQMS CSAT / NPS SURVEY FEEDBACK ENGINE (MySQL 8.0)
-- Script Number: 44_DQMS_Feedback_Surveys.sql
-- Description:
--   1. Adds optional CustomerEmail column to TokenTransaction for Stage 1 email surveys.
--   2. Fixes PR_IU_EmailQueue to reference OrganizationId (matching EmailQueue schema).
--   3. Creates FeedbackSurvey table with covered & unique indexes.
--   4. Creates PR_IU_RequestFeedbackSurvey, PR_S_PublicFeedbackSurvey,
--      PR_IU_SubmitFeedbackSurvey, PR_S_FeedbackSurveys, and PR_IU_ScrubFeedbackPii.
--   5. Seeds PERM_FEEDBACK_VIEW permission and /admin/feedback navigation menu entry.
-- ============================================================================================

DELIMITER //

-- 1. Add CustomerEmail to TokenTransaction
DROP PROCEDURE IF EXISTS PR_Migrate_Feedback_Cols //
CREATE PROCEDURE PR_Migrate_Feedback_Cols()
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.COLUMNS
        WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'TokenTransaction' AND COLUMN_NAME = 'CustomerEmail'
    ) THEN
        ALTER TABLE `TokenTransaction` ADD COLUMN `CustomerEmail` VARCHAR(255) NULL;
    END IF;
END //
CALL PR_Migrate_Feedback_Cols() //
DROP PROCEDURE IF EXISTS PR_Migrate_Feedback_Cols //

-- 2. Fix PR_IU_EmailQueue to use OrganizationId
DROP PROCEDURE IF EXISTS PR_IU_EmailQueue //
CREATE PROCEDURE PR_IU_EmailQueue (
    IN p_QueueId         VARCHAR(36),
    IN p_OrganizationId  INT,
    IN p_RecipientTo     TEXT,
    IN p_RecipientCc     TEXT,
    IN p_RecipientBcc    TEXT,
    IN p_Subject         VARCHAR(500),
    IN p_Body            TEXT,
    IN p_IsHtml          TINYINT(1),
    IN p_Priority        INT,
    IN p_UID             INT
)
BEGIN
    INSERT INTO EmailQueue (
        QueueId, OrganizationId, RecipientTo, RecipientCc, RecipientBcc, Subject, Body, IsHtml,
        Status, Priority, RetryCount, MaxRetryCount, CreatedBy, CreateDate, ModifiedBy, ModifyDate, IsDeleted
    ) VALUES (
        p_QueueId, p_OrganizationId, p_RecipientTo, p_RecipientCc, p_RecipientBcc, p_Subject, p_Body, p_IsHtml,
        0, p_Priority, 0, 3, p_UID, CURRENT_TIMESTAMP, p_UID, CURRENT_TIMESTAMP, 0
    );

    SELECT p_QueueId AS ID, 0 AS ErrNo, ROW_COUNT() AS RowsCount, '' AS ErrMsg, 0 AS ErrLine;
END //

DELIMITER ;

-- 3. Create FeedbackSurvey Table
CREATE TABLE IF NOT EXISTS `FeedbackSurvey` (
    `Id`               INT AUTO_INCREMENT PRIMARY KEY,
    `SurveyGuid`       CHAR(36) NOT NULL,
    `TokenId`          INT NOT NULL,
    `OrganizationId`   INT NOT NULL,
    `LocationId`       INT NOT NULL,
    `ProcessId`        INT NOT NULL,
    `CounterId`        INT NULL,
    `OperatorUserId`   INT NULL,
    `Channel`          VARCHAR(20) NOT NULL DEFAULT 'Email',
    `RecipientAddress` VARCHAR(255) NULL,
    `Status`           VARCHAR(20) NOT NULL DEFAULT 'Requested',
    `Rating`           TINYINT NULL,
    `Comment`          VARCHAR(1000) NULL,
    `RequestedAt`      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `SubmittedAt`      DATETIME NULL,
    `ExpiresAt`        DATETIME NOT NULL,
    `CreatedBy`        INT NOT NULL DEFAULT 1,
    `CreatedDate`      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `ModifiedBy`       INT NOT NULL DEFAULT 1,
    `ModifiedDate`     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `IsDeleted`        TINYINT(1) NOT NULL DEFAULT 0,
    CONSTRAINT `CK_FeedbackSurvey_Rating` CHECK (`Rating` IS NULL OR (`Rating` BETWEEN 1 AND 5)),
    UNIQUE KEY `UX_FeedbackSurvey_SurveyGuid` (`SurveyGuid`),
    UNIQUE KEY `UX_FeedbackSurvey_TokenId_Channel` (`TokenId`, `Channel`),
    KEY `IX_FeedbackSurvey_Org_Status_Rating_Date` (`OrganizationId`, `Status`, `Rating`, `RequestedAt` DESC)
);

DELIMITER //

-- 4. PR_IU_RequestFeedbackSurvey
DROP PROCEDURE IF EXISTS PR_IU_RequestFeedbackSurvey //
CREATE PROCEDURE PR_IU_RequestFeedbackSurvey (
    IN p_TokenId        INT,
    IN p_Channel        VARCHAR(20),
    IN p_SurveyBaseUrl  VARCHAR(500),
    IN p_UserId         INT
)
proc_label: BEGIN
    DECLARE v_OrgId INT;
    DECLARE v_LocId INT;
    DECLARE v_ProcId INT;
    DECLARE v_CounterId INT;
    DECLARE v_OpUserId INT;
    DECLARE v_TokenNumber VARCHAR(20);
    DECLARE v_CustName VARCHAR(100);
    DECLARE v_CustEmail VARCHAR(255);
    DECLARE v_ProcName VARCHAR(100);
    DECLARE v_IsFeedBack TINYINT(1) DEFAULT 0;
    DECLARE v_IsEmail TINYINT(1) DEFAULT 0;
    DECLARE v_SurveyGuid CHAR(36);
    DECLARE v_SurveyId INT;
    DECLARE v_Now DATETIME;
    DECLARE v_QueueId CHAR(36);
    DECLARE v_Link VARCHAR(600);
    DECLARE v_Subject VARCHAR(500);
    DECLARE v_Body TEXT;

    SELECT
        t.OrganizationId, t.LocationId, t.ProcessId, t.CounterId, t.UserId,
        t.TokenNumber, COALESCE(t.CustomerName, 'Valued Customer'),
        TRIM(COALESCE(t.CustomerEmail, '')),
        COALESCE(p.ProcessName, 'Service'),
        COALESCE(p.IsFeedBack, 0),
        COALESCE(p.IsEmail, 0)
    INTO
        v_OrgId, v_LocId, v_ProcId, v_CounterId, v_OpUserId,
        v_TokenNumber, v_CustName, v_CustEmail, v_ProcName, v_IsFeedBack, v_IsEmail
    FROM `TokenTransaction` t
    INNER JOIN `Process` p ON p.Id = t.ProcessId
    WHERE t.Id = p_TokenId AND COALESCE(t.IsDeleted, 0) = 0
    LIMIT 1;

    IF v_OrgId IS NULL THEN
        SELECT 0 AS SurveyId, NULL AS SurveyGuid, 0 AS Enqueued, 404 AS ErrNo, 'Token not found.' AS ErrMsg;
        LEAVE proc_label;
    END IF;

    IF v_IsFeedBack = 0 THEN
        SELECT 0 AS SurveyId, NULL AS SurveyGuid, 0 AS Enqueued, 0 AS ErrNo, 'Feedback disabled for process.' AS ErrMsg;
        LEAVE proc_label;
    END IF;

    IF p_Channel = 'Email' AND (v_IsEmail = 0 OR v_CustEmail = '') THEN
        SELECT 0 AS SurveyId, NULL AS SurveyGuid, 0 AS Enqueued, 0 AS ErrNo, 'Email feedback skipped.' AS ErrMsg;
        LEAVE proc_label;
    END IF;

    IF EXISTS (SELECT 1 FROM `FeedbackSurvey` WHERE TokenId = p_TokenId AND Channel = p_Channel AND IsDeleted = 0) THEN
        SELECT Id AS SurveyId, SurveyGuid, 0 AS Enqueued, 0 AS ErrNo, 'Survey already requested.' AS ErrMsg
        FROM `FeedbackSurvey`
        WHERE TokenId = p_TokenId AND Channel = p_Channel AND IsDeleted = 0
        LIMIT 1;
        LEAVE proc_label;
    END IF;

    SET v_SurveyGuid = UUID();
    SET v_Now = UTC_TIMESTAMP();

    INSERT INTO `FeedbackSurvey` (
        SurveyGuid, TokenId, OrganizationId, LocationId, ProcessId, CounterId, OperatorUserId,
        Channel, RecipientAddress, Status, RequestedAt, ExpiresAt, CreatedBy, CreatedDate, ModifiedBy, ModifiedDate, IsDeleted
    ) VALUES (
        v_SurveyGuid, p_TokenId, v_OrgId, v_LocId, v_ProcId, v_CounterId, v_OpUserId,
        p_Channel, v_CustEmail, 'Requested', v_Now, DATE_ADD(v_Now, INTERVAL 7 DAY), p_UserId, v_Now, p_UserId, v_Now, 0
    );

    SET v_SurveyId = LAST_INSERT_ID();

    IF p_Channel = 'Email' THEN
        SET v_QueueId = UUID();
        SET v_Link = CONCAT(COALESCE(p_SurveyBaseUrl, ''), '/feedback/', v_SurveyGuid);
        SET v_Subject = CONCAT('How was your ', v_ProcName, ' experience? (Token ', v_TokenNumber, ')');
        SET v_Body = CONCAT(
            '<p>Hello ', v_CustName, ',</p>',
            '<p>Thank you for visiting us for <strong>', v_ProcName, '</strong> (Token <strong>', v_TokenNumber, '</strong>).</p>',
            '<p>Please take 15 seconds to rate your service experience (1-5 stars):</p>',
            '<p><a href="', v_Link, '" style="display:inline-block;padding:12px 24px;background:#2563EB;color:#FFFFFF;text-decoration:none;border-radius:8px;font-weight:bold;">Rate Your Visit</a></p>',
            '<p>Or copy this link: ', v_Link, '</p>'
        );

        INSERT INTO `EmailQueue` (
            QueueId, OrganizationId, RecipientTo, Subject, Body, IsHtml, Status, Priority, RetryCount, MaxRetryCount,
            CreatedBy, CreateDate, ModifiedBy, ModifyDate, IsDeleted
        ) VALUES (
            v_QueueId, v_OrgId, v_CustEmail, v_Subject, v_Body, 1, 0, 10, 0, 3,
            p_UserId, CURRENT_TIMESTAMP, p_UserId, CURRENT_TIMESTAMP, 0
        );
    END IF;

    SELECT v_SurveyId AS SurveyId, v_SurveyGuid AS SurveyGuid, 1 AS Enqueued, 0 AS ErrNo, 'Survey requested.' AS ErrMsg;
END //

-- 5. PR_S_PublicFeedbackSurvey
DROP PROCEDURE IF EXISTS PR_S_PublicFeedbackSurvey //
CREATE PROCEDURE PR_S_PublicFeedbackSurvey (
    IN p_SurveyGuid VARCHAR(36)
)
BEGIN
    SELECT
        f.SurveyGuid,
        f.TokenId,
        t.TokenNumber,
        p.ProcessName,
        c.CounterName,
        CASE
            WHEN f.Status = 'Requested' AND f.ExpiresAt <= UTC_TIMESTAMP() THEN 'Expired'
            ELSE f.Status
        END AS Status,
        f.Rating,
        f.Comment,
        f.RequestedAt,
        f.SubmittedAt,
        f.ExpiresAt
    FROM `FeedbackSurvey` f
    INNER JOIN `TokenTransaction` t ON t.Id = f.TokenId
    INNER JOIN `Process` p ON p.Id = f.ProcessId
    LEFT JOIN `Counter` c ON c.Id = f.CounterId
    WHERE f.SurveyGuid = p_SurveyGuid AND f.IsDeleted = 0
    LIMIT 1;
END //

-- 6. PR_IU_SubmitFeedbackSurvey
DROP PROCEDURE IF EXISTS PR_IU_SubmitFeedbackSurvey //
CREATE PROCEDURE PR_IU_SubmitFeedbackSurvey (
    IN p_SurveyGuid VARCHAR(36),
    IN p_Rating     TINYINT,
    IN p_Comment    VARCHAR(1000)
)
proc_label: BEGIN
    DECLARE v_Status VARCHAR(20);

    IF p_Rating < 1 OR p_Rating > 5 THEN
        SELECT 400 AS StatusCode, 'Rating must be between 1 and 5.' AS Message;
        LEAVE proc_label;
    END IF;

    UPDATE `FeedbackSurvey`
    SET Rating       = p_Rating,
        Comment      = NULLIF(TRIM(p_Comment), ''),
        Status       = 'Received',
        SubmittedAt  = UTC_TIMESTAMP(),
        ModifiedDate = UTC_TIMESTAMP()
    WHERE SurveyGuid = p_SurveyGuid
      AND Status = 'Requested'
      AND ExpiresAt > UTC_TIMESTAMP()
      AND IsDeleted = 0;

    IF ROW_COUNT() = 1 THEN
        SELECT 200 AS StatusCode, 'Thank you for your feedback!' AS Message;
        LEAVE proc_label;
    END IF;

    SELECT Status INTO v_Status FROM `FeedbackSurvey` WHERE SurveyGuid = p_SurveyGuid AND IsDeleted = 0 LIMIT 1;

    IF v_Status IS NULL THEN
        SELECT 404 AS StatusCode, 'Survey link not found.' AS Message;
    ELSEIF v_Status = 'Received' THEN
        SELECT 409 AS StatusCode, 'Feedback has already been submitted for this visit.' AS Message;
    ELSE
        SELECT 410 AS StatusCode, 'This survey link has expired.' AS Message;
    END IF;
END //

-- 7. PR_S_FeedbackSurveys
DROP PROCEDURE IF EXISTS PR_S_FeedbackSurveys //
CREATE PROCEDURE PR_S_FeedbackSurveys (
    IN p_OrganizationId INT,
    IN p_Status         VARCHAR(20),
    IN p_MinRating      TINYINT,
    IN p_MaxRating      TINYINT,
    IN p_ProcessId      INT,
    IN p_CounterId      INT,
    IN p_OperatorUserId INT,
    IN p_Channel        VARCHAR(20),
    IN p_FromDate       DATETIME,
    IN p_ToDate         DATETIME,
    IN p_PageNumber     INT,
    IN p_PageSize       INT
)
BEGIN
    DECLARE v_Offset INT;
    IF p_PageNumber < 1 THEN SET p_PageNumber = 1; END IF;
    IF p_PageSize < 1 THEN SET p_PageSize = 25; END IF;
    IF p_PageSize > 100 THEN SET p_PageSize = 100; END IF;
    SET v_Offset = (p_PageNumber - 1) * p_PageSize;

    SELECT
        f.Id, f.SurveyGuid, f.TokenId, t.TokenNumber, f.OrganizationId, f.LocationId,
        f.ProcessId, p.ProcessName, f.CounterId, c.CounterName, f.OperatorUserId,
        COALESCE(u.DisplayName, '') AS OperatorName, f.Channel, f.Status, f.Rating, f.Comment,
        f.RequestedAt, f.SubmittedAt, f.ExpiresAt
    FROM `FeedbackSurvey` f
    INNER JOIN `TokenTransaction` t ON t.Id = f.TokenId
    INNER JOIN `Process` p ON p.Id = f.ProcessId
    LEFT JOIN `Counter` c ON c.Id = f.CounterId
    LEFT JOIN `User` u ON u.Id = f.OperatorUserId
    WHERE f.OrganizationId = p_OrganizationId
      AND f.IsDeleted = 0
      AND (p_Status IS NULL OR p_Status = '' OR f.Status = p_Status)
      AND (p_MinRating IS NULL OR f.Rating >= p_MinRating)
      AND (p_MaxRating IS NULL OR f.Rating <= p_MaxRating)
      AND (p_ProcessId IS NULL OR p_ProcessId <= 0 OR f.ProcessId = p_ProcessId)
      AND (p_CounterId IS NULL OR p_CounterId <= 0 OR f.CounterId = p_CounterId)
      AND (p_OperatorUserId IS NULL OR p_OperatorUserId <= 0 OR f.OperatorUserId = p_OperatorUserId)
      AND (p_Channel IS NULL OR p_Channel = '' OR f.Channel = p_Channel)
      AND (p_FromDate IS NULL OR f.RequestedAt >= p_FromDate)
      AND (p_ToDate IS NULL OR f.RequestedAt <= p_ToDate)
    ORDER BY f.RequestedAt DESC
    LIMIT p_PageSize OFFSET v_Offset;

    SELECT
        COUNT(*) AS TotalSurveys,
        SUM(CASE WHEN f.Status = 'Requested' THEN 1 ELSE 0 END) AS TotalRequested,
        SUM(CASE WHEN f.Status = 'Received' THEN 1 ELSE 0 END) AS TotalReceived,
        ROUND(COALESCE(AVG(f.Rating), 0), 2) AS AverageRating,
        ROUND(CASE WHEN COUNT(*) = 0 THEN 0 ELSE (SUM(CASE WHEN f.Status = 'Received' THEN 1.0 ELSE 0.0 END) / COUNT(*)) * 100.0 END, 2) AS ResponseRatePct
    FROM `FeedbackSurvey` f
    WHERE f.OrganizationId = p_OrganizationId
      AND f.IsDeleted = 0
      AND (p_ProcessId IS NULL OR p_ProcessId <= 0 OR f.ProcessId = p_ProcessId)
      AND (p_CounterId IS NULL OR p_CounterId <= 0 OR f.CounterId = p_CounterId)
      AND (p_OperatorUserId IS NULL OR p_OperatorUserId <= 0 OR f.OperatorUserId = p_OperatorUserId)
      AND (p_FromDate IS NULL OR f.RequestedAt >= p_FromDate)
      AND (p_ToDate IS NULL OR f.RequestedAt <= p_ToDate);
END //

-- 8. GDPR Scrubbing Procedure
DROP PROCEDURE IF EXISTS PR_IU_ScrubFeedbackPii //
CREATE PROCEDURE PR_IU_ScrubFeedbackPii (
    IN p_OrganizationId INT,
    IN p_TokenId        INT
)
BEGIN
    UPDATE `TokenTransaction`
    SET CustomerEmail = NULL,
        ModifiedDate  = CURRENT_TIMESTAMP
    WHERE OrganizationId = p_OrganizationId
      AND (p_TokenId IS NULL OR Id = p_TokenId)
      AND CustomerEmail IS NOT NULL;

    UPDATE `FeedbackSurvey`
    SET RecipientAddress = '[ANONYMIZED-GDPR-ART17]',
        ModifiedDate     = UTC_TIMESTAMP()
    WHERE OrganizationId = p_OrganizationId
      AND (p_TokenId IS NULL OR TokenId = p_TokenId)
      AND RecipientAddress IS NOT NULL;
END //

DELIMITER ;

-- 9. Seed Permission & Navigation Menu Entry (/admin/feedback)
INSERT IGNORE INTO `Permission` (`PermissionCode`, `PermissionName`, `ModuleName`, `Description`, `IsActive`, `CreatedBy`, `CreatedDate`, `ModifiedBy`, `ModifiedDate`)
VALUES ('PERM_FEEDBACK_VIEW', 'View CSAT Feedback Console', 'DQMS', 'Allows viewing and filtering CSAT / NPS customer feedback surveys', 1, 1, CURRENT_TIMESTAMP, 1, CURRENT_TIMESTAMP);

INSERT INTO `NavigationMenu` (`Title`, `IconName`, `RoutePath`, `SortOrder`, `ParentId`, `RequiredPermission`, `IsActive`, `CreatedBy`, `CreatedDate`, `ModifiedBy`, `ModifiedDate`, `IsDeleted`)
SELECT 'Feedback & CSAT', 'feedback_rounded', '/admin/feedback', 19, NULL, 'PERM_FEEDBACK_VIEW', 1, 1, CURRENT_TIMESTAMP, 1, CURRENT_TIMESTAMP, 0
WHERE NOT EXISTS (SELECT 1 FROM `NavigationMenu` WHERE `RoutePath` = '/admin/feedback' AND `IsDeleted` = 0);
