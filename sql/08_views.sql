-- 08: views (contract v1.2). Views store no data; they read the tables when queried.
USE EduFatigueDW;
GO

-- 1) vw_FactSteps
CREATE OR ALTER VIEW dbo.vw_FactSteps AS
SELECT f.*,
       s.StudentID,
       p.UnitCode, p.SectionCode, p.ProblemName,
       k.KCName, k.KCShortName, k.KCType,
       d.FullDate, d.MonthName, d.DayName
FROM dbo.Fact_StepAttempt f
JOIN dbo.Dim_Student s ON s.StudentKey = f.StudentKey
JOIN dbo.Dim_Problem p ON p.ProblemKey = f.ProblemKey
JOIN dbo.Dim_KC      k ON k.KCKey      = f.KCKey
JOIN dbo.Dim_Date    d ON d.DateKey    = f.DateKey;
GO

-- 2) vw_ml_dataset: lagged features + target. Only values known BEFORE the step (no leakage).
--    Each OVER is written out in full (contract: no WINDOW). RowID/StudentKey are identifiers, not features.
CREATE OR ALTER VIEW dbo.vw_ml_dataset AS
SELECT f.RowID, f.StudentKey,
       LAG(f.CorrectFirstAttempt) OVER (PARTITION BY f.StudentKey ORDER BY f.FirstTransactionTime, f.RowID) AS PrevCorrect,
       LAG(f.Hints)               OVER (PARTITION BY f.StudentKey ORDER BY f.FirstTransactionTime, f.RowID) AS PrevHints,
       LAG(f.Incorrects)          OVER (PARTITION BY f.StudentKey ORDER BY f.FirstTransactionTime, f.RowID) AS PrevIncorrects,
       LAG(f.StepDurationSec)     OVER (PARTITION BY f.StudentKey ORDER BY f.FirstTransactionTime, f.RowID) AS PrevStepDurationSec,
       AVG(CAST(f.CorrectFirstAttempt AS FLOAT)) OVER (PARTITION BY f.StudentKey
           ORDER BY f.FirstTransactionTime, f.RowID ROWS BETWEEN 10 PRECEDING AND 1 PRECEDING) AS AccLast10,
       AVG(CAST(f.CorrectFirstAttempt AS FLOAT)) OVER (PARTITION BY f.StudentKey
           ORDER BY f.FirstTransactionTime, f.RowID ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING) AS AccSoFar,
       AVG(CAST(f.CorrectFirstAttempt AS FLOAT)) OVER (PARTITION BY f.StudentKey, f.KCKey
           ORDER BY f.FirstTransactionTime, f.RowID ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING) AS StudentKCAccSoFar,
       f.StepInSession, f.ProblemView, f.OpportunityCount, f.KCKey,
       f.CorrectFirstAttempt                                   -- target
FROM dbo.Fact_StepAttempt f;
GO

-- 3) vw_session_summary
CREATE OR ALTER VIEW dbo.vw_session_summary AS
SELECT StudentKey, SessionNo, COUNT(*) AS StepCount,
       AVG(CASE WHEN StepInSession BETWEEN 11 AND 30 THEN CAST(CorrectFirstAttempt AS FLOAT) END) AS BaselineAccuracy,
       AVG(CASE WHEN StepInSession >= 41             THEN CAST(CorrectFirstAttempt AS FLOAT) END) AS LateAccuracy,
       AVG(CASE WHEN StepInSession BETWEEN 11 AND 30 THEN CAST(CorrectFirstAttempt AS FLOAT) END)
     - AVG(CASE WHEN StepInSession >= 41             THEN CAST(CorrectFirstAttempt AS FLOAT) END) AS AccuracyDrop
FROM dbo.Fact_StepAttempt
GROUP BY StudentKey, SessionNo
HAVING COUNT(*) >= 41;
GO