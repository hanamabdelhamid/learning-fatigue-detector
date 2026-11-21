
USE EduFatigueDW;
GO

IF OBJECT_ID(N'dbo.Fact_StepAttempt', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Fact_StepAttempt
    (
        StepAttemptKey             INT IDENTITY(1,1) NOT NULL,
        RowID                      INT               NOT NULL,
        StudentKey                 INT               NOT NULL,
        ProblemKey                 INT               NOT NULL,
        KCKey                      INT               NOT NULL,
        DateKey                    INT               NOT NULL,
        StartHour                  TINYINT           NOT NULL,
        ProblemView                SMALLINT          NOT NULL,
        StepStartTime              DATETIME2(0)      NULL,
        FirstTransactionTime       DATETIME2(0)      NOT NULL,
        CorrectTransactionTime     DATETIME2(0)      NULL,
        StepEndTime                DATETIME2(0)      NOT NULL,
        StepDurationSec            DECIMAL(10,3)     NULL,
        CorrectStepDurationSec     DECIMAL(10,3)     NULL,
        ErrorStepDurationSec       DECIMAL(10,3)     NULL,
        Incorrects                 SMALLINT          NOT NULL,
        Hints                      SMALLINT          NOT NULL,
        Corrects                   SMALLINT          NOT NULL,
        CorrectFirstAttempt        TINYINT           NOT NULL,
        OpportunityCount           INT               NULL,
        KCCount                    TINYINT           NOT NULL,
        SessionNo                  INT               NULL,
        StepInSession              INT               NULL,

        CONSTRAINT PK_Fact_StepAttempt PRIMARY KEY (StepAttemptKey),
        CONSTRAINT UQ_Fact_StepAttempt_RowID UNIQUE (RowID),
        CONSTRAINT CK_Fact_StepAttempt_Target
            CHECK (CorrectFirstAttempt IN (0, 1))
    );
END;
GO

SELECT
    c.column_id,
    c.name AS ColumnName,
    TYPE_NAME(c.user_type_id) AS DataType,
    c.max_length,
    c.precision,
    c.scale,
    c.is_nullable
FROM sys.columns c
WHERE c.object_id = OBJECT_ID(N'dbo.Fact_StepAttempt')
ORDER BY c.column_id;
GO
