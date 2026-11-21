
USE EduFatigueDW;
GO

IF OBJECT_ID(N'dbo.stg_StepAttempt', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.stg_StepAttempt
    (
        RowID                    NVARCHAR(20)   NULL,
        AnonStudentId            NVARCHAR(20)   NULL,
        ProblemHierarchy         NVARCHAR(200)  NULL,
        ProblemName              NVARCHAR(100)  NULL,
        ProblemView              NVARCHAR(10)   NULL,
        StepName                 NVARCHAR(200)  NULL,
        StepStartTime            NVARCHAR(30)   NULL,
        FirstTransactionTime     NVARCHAR(30)   NULL,
        CorrectTransactionTime   NVARCHAR(30)   NULL,
        StepEndTime              NVARCHAR(30)   NULL,
        StepDuration             NVARCHAR(30)   NULL,
        CorrectStepDuration      NVARCHAR(30)   NULL,
        ErrorStepDuration        NVARCHAR(30)   NULL,
        CorrectFirstAttempt      NVARCHAR(5)    NULL,
        Incorrects               NVARCHAR(10)   NULL,
        Hints                    NVARCHAR(10)   NULL,
        Corrects                 NVARCHAR(10)   NULL,
        KCDefault                NVARCHAR(2000) NULL,
        OpportunityDefault       NVARCHAR(200)  NULL,
        LoadedAt                 DATETIME2(0)   NOT NULL
            CONSTRAINT DF_stg_StepAttempt_LoadedAt
            DEFAULT (SYSDATETIME())
    );
END;
GO

IF OBJECT_ID(N'dbo.Rejects_StepAttempt', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Rejects_StepAttempt
    (
        RejectID       INT IDENTITY(1,1) NOT NULL,
        RowID          INT               NULL,
        PackageName    NVARCHAR(50)      NOT NULL,
        RejectReason   NVARCHAR(200)     NOT NULL,
        RejectedAt     DATETIME2(0)      NOT NULL
            CONSTRAINT DF_Rejects_StepAttempt_RejectedAt
            DEFAULT (SYSDATETIME()),

        CONSTRAINT PK_Rejects_StepAttempt
            PRIMARY KEY (RejectID)
    );
END;
GO

IF OBJECT_ID(N'dbo.ETL_RunLog', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ETL_RunLog
    (
        RunLogID       INT IDENTITY(1,1) NOT NULL,
        PackageName    NVARCHAR(50)      NOT NULL,
        RowsRead       INT               NULL,
        LoggedAt       DATETIME2(0)      NOT NULL
            CONSTRAINT DF_ETL_RunLog_LoggedAt
            DEFAULT (SYSDATETIME()),

        CONSTRAINT PK_ETL_RunLog
            PRIMARY KEY (RunLogID)
    );
END;
GO

SELECT
    OBJECT_SCHEMA_NAME(object_id) AS SchemaName,
    name AS TableName
FROM sys.tables
WHERE name IN
(
    N'stg_StepAttempt',
    N'Rejects_StepAttempt',
    N'ETL_RunLog'
)
ORDER BY name;
GO
