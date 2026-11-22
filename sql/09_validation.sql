-- 09: the 12 validation checks (contract v1.2, "Validation checks and acceptance")

USE EduFatigueDW;
GO

IF OBJECT_ID('tempdb..#Results') IS NOT NULL DROP TABLE #Results;
CREATE TABLE #Results (
    CheckNo   INT,
    CheckName NVARCHAR(100),
    Actual    NVARCHAR(100),
    Expected  NVARCHAR(100),
    Result    NVARCHAR(10)
);

DECLARE @stg INT  = (SELECT COUNT(*) FROM dbo.stg_StepAttempt);
DECLARE @fact INT = (SELECT COUNT(*) FROM dbo.Fact_StepAttempt);
DECLARE @rej INT  = (SELECT COUNT(*) FROM dbo.Rejects_StepAttempt);

-- 1. Rows in stg_StepAttempt = 813,661
INSERT INTO #Results
SELECT 1, 'Rows in stg_StepAttempt', CAST(@stg AS NVARCHAR(100)), '813661',
       CASE WHEN @stg = 813661 THEN 'PASS' ELSE 'FAIL' END;

-- 2. Staging rows minus fact rows minus reject rows = 0
INSERT INTO #Results
SELECT 2, 'Staging - fact - rejects', CAST(@stg - @fact - @rej AS NVARCHAR(100)), '0',
       CASE WHEN @stg - @fact - @rej = 0 THEN 'PASS' ELSE 'FAIL' END;

-- 3. Dimension row counts: 575, 1206, 110, 396
DECLARE @ds INT = (SELECT COUNT(*) FROM dbo.Dim_Student);
DECLARE @dp INT = (SELECT COUNT(*) FROM dbo.Dim_Problem);
DECLARE @dk INT = (SELECT COUNT(*) FROM dbo.Dim_KC);
DECLARE @dd INT = (SELECT COUNT(*) FROM dbo.Dim_Date);
INSERT INTO #Results
SELECT 3, 'Rows in Dim_Student, Dim_Problem, Dim_KC, Dim_Date',
       CONCAT(@ds, ', ', @dp, ', ', @dk, ', ', @dd), '575, 1206, 110, 396',
       CASE WHEN @ds = 575 AND @dp = 1206 AND @dk = 110 AND @dd = 396 THEN 'PASS' ELSE 'FAIL' END;

-- 4. Fact rows with a NULL key or a key missing from its dimension = 0
DECLARE @orphans INT = (
    SELECT COUNT(*)
    FROM dbo.Fact_StepAttempt f
    LEFT JOIN dbo.Dim_Student s ON s.StudentKey = f.StudentKey
    LEFT JOIN dbo.Dim_Problem p ON p.ProblemKey = f.ProblemKey
    LEFT JOIN dbo.Dim_KC      k ON k.KCKey      = f.KCKey
    LEFT JOIN dbo.Dim_Date    d ON d.DateKey    = f.DateKey
    WHERE f.StudentKey IS NULL OR f.ProblemKey IS NULL OR f.KCKey IS NULL OR f.DateKey IS NULL
       OR s.StudentKey IS NULL OR p.ProblemKey IS NULL OR k.KCKey IS NULL OR d.DateKey IS NULL);
INSERT INTO #Results
SELECT 4, 'Fact rows with NULL or missing dimension key', CAST(@orphans AS NVARCHAR(100)), '0',
       CASE WHEN @orphans = 0 THEN 'PASS' ELSE 'FAIL' END;

-- 5. Duplicate RowID values in the fact = 0
DECLARE @dups INT = (SELECT COUNT(*) FROM (SELECT RowID FROM dbo.Fact_StepAttempt
                                           GROUP BY RowID HAVING COUNT(*) > 1) x);
INSERT INTO #Results
SELECT 5, 'Duplicate RowID values in fact', CAST(@dups AS NVARCHAR(100)), '0',
       CASE WHEN @dups = 0 THEN 'PASS' ELSE 'FAIL' END;

-- 6. StepStartTime NULL and StepDurationSec NULL = 927 each
DECLARE @nullStart INT = (SELECT COUNT(*) FROM dbo.Fact_StepAttempt WHERE StepStartTime IS NULL);
DECLARE @nullDur   INT = (SELECT COUNT(*) FROM dbo.Fact_StepAttempt WHERE StepDurationSec IS NULL);
INSERT INTO #Results
SELECT 6, 'NULL StepStartTime, NULL StepDurationSec', CONCAT(@nullStart, ', ', @nullDur), '927, 927',
       CASE WHEN @nullStart = 927 AND @nullDur = 927 THEN 'PASS' ELSE 'FAIL' END;

-- 7. Fact rows with KCKey = -1 equal the blank KC count in staging (about 25%, roughly 203,700)
DECLARE @unk   INT = (SELECT COUNT(*) FROM dbo.Fact_StepAttempt WHERE KCKey = -1);
DECLARE @blank INT = (SELECT COUNT(*) FROM dbo.stg_StepAttempt
                      WHERE KCDefault IS NULL OR LEN(KCDefault) = 0);
INSERT INTO #Results
SELECT 7, 'Fact KCKey = -1 vs blank KC in staging', CAST(@unk AS NVARCHAR(100)), CAST(@blank AS NVARCHAR(100)),
       CASE WHEN @unk = @blank THEN 'PASS' ELSE 'FAIL' END;

-- 8. CorrectFirstAttempt only 0 and 1, about 77 percent ones
DECLARE @badTarget INT   = (SELECT COUNT(*) FROM dbo.Fact_StepAttempt WHERE CorrectFirstAttempt NOT IN (0, 1));
DECLARE @pctOnes   FLOAT = (SELECT AVG(CAST(CorrectFirstAttempt AS FLOAT)) FROM dbo.Fact_StepAttempt);
INSERT INTO #Results
SELECT 8, 'Target only 0/1, share of ones',
       CONCAT(@badTarget, ' invalid, ', CAST(ROUND(@pctOnes * 100, 1) AS NVARCHAR(10)), '% ones'),
       '0 invalid, about 77% ones',
       CASE WHEN @badTarget = 0 AND @pctOnes BETWEEN 0.75 AND 0.79 THEN 'PASS' ELSE 'FAIL' END;

-- 9. Ten random rows traced from the raw CSV (manual, see query A below)
INSERT INTO #Results VALUES (9, 'Ten random rows traced to the CSV', 'run query A', 'All fields match', 'MANUAL');

-- 10. Power BI Total Steps and Total Students vs SQL (manual, see query B below)
INSERT INTO #Results VALUES (10, 'Power BI vs SQL totals', 'run query B', 'Identical', 'MANUAL');

-- 11. vw_ml_dataset rows where PrevCorrect is NULL = 575 (one first step per student)
DECLARE @firstSteps INT = (SELECT COUNT(*) FROM dbo.vw_ml_dataset WHERE PrevCorrect IS NULL);
INSERT INTO #Results
SELECT 11, 'vw_ml_dataset rows with PrevCorrect NULL', CAST(@firstSteps AS NVARCHAR(100)), '575',
       CASE WHEN @firstSteps = 575 THEN 'PASS' ELSE 'FAIL' END;

-- 12. Backup restored on a second machine (manual, run query C on both machines)
INSERT INTO #Results VALUES (12, 'Backup restored on a second machine', 'run query C', 'Row counts match', 'MANUAL');

SELECT * FROM #Results ORDER BY CheckNo;
GO

-- Query A (check 9): ten random fact rows next to their raw staging row.
-- Compare every field with the raw CSV by eye.
SELECT TOP (10) v.RowID, v.StudentID, v.UnitCode, v.SectionCode, v.ProblemName, v.KCShortName,
       v.FirstTransactionTime, v.StepEndTime, v.StepDurationSec, v.Hints, v.Incorrects,
       v.Corrects, v.CorrectFirstAttempt, v.OpportunityCount, v.KCCount,
       s.AnonStudentId, s.ProblemHierarchy, s.ProblemName AS StgProblemName, s.FirstTransactionTime AS StgFTT,
       s.StepEndTime AS StgEnd, s.StepDuration AS StgDuration, s.Hints AS StgHints,
       s.Incorrects AS StgIncorrects, s.Corrects AS StgCorrects,
       s.CorrectFirstAttempt AS StgTarget, s.KCDefault AS StgKC, s.OpportunityDefault AS StgOpp
FROM dbo.vw_FactSteps v
JOIN dbo.stg_StepAttempt s ON TRY_CAST(s.RowID AS INT) = v.RowID
ORDER BY NEWID();
GO

-- Query B (check 10): compare with Power BI [Total Steps] and [Total Students].
SELECT COUNT(*) AS TotalSteps, COUNT(DISTINCT StudentKey) AS TotalStudents
FROM dbo.Fact_StepAttempt;
GO

-- Query C (check 12): run on BOTH machines (original and restored) and compare.
SELECT 'stg_StepAttempt' AS TableName, COUNT(*) AS Rows FROM dbo.stg_StepAttempt
UNION ALL SELECT 'Dim_Student', COUNT(*) FROM dbo.Dim_Student
UNION ALL SELECT 'Dim_Problem', COUNT(*) FROM dbo.Dim_Problem
UNION ALL SELECT 'Dim_KC', COUNT(*) FROM dbo.Dim_KC
UNION ALL SELECT 'Dim_Date', COUNT(*) FROM dbo.Dim_Date
UNION ALL SELECT 'Fact_StepAttempt', COUNT(*) FROM dbo.Fact_StepAttempt
UNION ALL SELECT 'Rejects_StepAttempt', COUNT(*) FROM dbo.Rejects_StepAttempt;
GO