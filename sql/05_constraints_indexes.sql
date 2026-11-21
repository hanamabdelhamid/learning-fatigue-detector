
USE EduFatigueDW;
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_Fact_Student')
    ALTER TABLE dbo.Fact_StepAttempt
    ADD CONSTRAINT FK_Fact_Student
        FOREIGN KEY (StudentKey) REFERENCES dbo.Dim_Student(StudentKey);
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_Fact_Problem')
    ALTER TABLE dbo.Fact_StepAttempt
    ADD CONSTRAINT FK_Fact_Problem
        FOREIGN KEY (ProblemKey) REFERENCES dbo.Dim_Problem(ProblemKey);
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_Fact_KC')
    ALTER TABLE dbo.Fact_StepAttempt
    ADD CONSTRAINT FK_Fact_KC
        FOREIGN KEY (KCKey) REFERENCES dbo.Dim_KC(KCKey);
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_Fact_Date')
    ALTER TABLE dbo.Fact_StepAttempt
    ADD CONSTRAINT FK_Fact_Date
        FOREIGN KEY (DateKey) REFERENCES dbo.Dim_Date(DateKey);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Fact_StepAttempt') AND name = N'IX_Fact_Student_Time')
    CREATE NONCLUSTERED INDEX IX_Fact_Student_Time
        ON dbo.Fact_StepAttempt (StudentKey, FirstTransactionTime, RowID);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Fact_StepAttempt') AND name = N'IX_Fact_Date')
    CREATE NONCLUSTERED INDEX IX_Fact_Date
        ON dbo.Fact_StepAttempt (DateKey);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Fact_StepAttempt') AND name = N'IX_Fact_Problem')
    CREATE NONCLUSTERED INDEX IX_Fact_Problem
        ON dbo.Fact_StepAttempt (ProblemKey);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Fact_StepAttempt') AND name = N'IX_Fact_KC')
    CREATE NONCLUSTERED INDEX IX_Fact_KC
        ON dbo.Fact_StepAttempt (KCKey);
GO

PRINT N'Foreign keys and indexes are ready.';
GO
