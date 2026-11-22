-- 11: derived session columns + Dim_Student fill

USE EduFatigueDW;
GO

-- Part 1: SessionNo and StepInSession.
-- A new session starts after a gap of more than 30 minutes between two steps of the same student.
WITH base AS (
    SELECT StepAttemptKey, StudentKey, FirstTransactionTime, RowID,
           LAG(FirstTransactionTime) OVER (PARTITION BY StudentKey
                                           ORDER BY FirstTransactionTime, RowID) AS PrevTime
    FROM dbo.Fact_StepAttempt
), flagged AS (
    SELECT *, CASE WHEN PrevTime IS NULL
                     OR FirstTransactionTime > DATEADD(MINUTE, 30, PrevTime)
                   THEN 1 ELSE 0 END AS NewSession
    FROM base
), sess AS (
    SELECT *, SUM(NewSession) OVER (PARTITION BY StudentKey
                                    ORDER BY FirstTransactionTime, RowID
                                    ROWS UNBOUNDED PRECEDING) AS SessionNo
    FROM flagged
), numbered AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY StudentKey, SessionNo
                                 ORDER BY FirstTransactionTime, RowID) AS StepInSession
    FROM sess
)
UPDATE f
SET f.SessionNo = n.SessionNo, f.StepInSession = n.StepInSession
FROM dbo.Fact_StepAttempt f
JOIN numbered n ON n.StepAttemptKey = f.StepAttemptKey;
GO

-- Part 2: Dim_Student.FirstActivityDate and TotalSteps (suggested in contract v1.2).
UPDATE s
SET FirstActivityDate = x.FirstDate,
    TotalSteps        = x.Steps
FROM dbo.Dim_Student s
JOIN (SELECT StudentKey,
             MIN(CAST(FirstTransactionTime AS DATE)) AS FirstDate,
             COUNT(*) AS Steps
      FROM dbo.Fact_StepAttempt
      GROUP BY StudentKey) x ON x.StudentKey = s.StudentKey;
GO

-- Quick sanity checks (expect 0 rows with NULL session columns, 575 students filled)
SELECT COUNT(*) AS FactRowsMissingSession
FROM dbo.Fact_StepAttempt WHERE SessionNo IS NULL OR StepInSession IS NULL;
SELECT COUNT(*) AS StudentsFilled
FROM dbo.Dim_Student WHERE TotalSteps IS NOT NULL;
GO