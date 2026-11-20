USE EduFatigueDW;
GO


SELECT
    COUNT(*) AS TotalRows,

    SUM(CASE
        WHEN NULLIF(LTRIM(RTRIM(StepStartTime)), '') IS NULL
        THEN 1 ELSE 0
    END) AS MissingStartTime,

    SUM(CASE
        WHEN NULLIF(LTRIM(RTRIM(StepDuration)), '') IS NULL
        THEN 1 ELSE 0
    END) AS MissingDuration,

    SUM(CASE
        WHEN NULLIF(LTRIM(RTRIM(StepStartTime)), '') IS NULL
         AND NULLIF(LTRIM(RTRIM(StepDuration)), '') IS NULL
        THEN 1 ELSE 0
    END) AS BothMissing,

    SUM(CASE
        WHEN NULLIF(LTRIM(RTRIM(StepStartTime)), '') IS NULL
         AND NULLIF(LTRIM(RTRIM(StepDuration)), '') IS NOT NULL
        THEN 1 ELSE 0
    END) AS MissingStartOnly,

    SUM(CASE
        WHEN NULLIF(LTRIM(RTRIM(StepStartTime)), '') IS NOT NULL
         AND NULLIF(LTRIM(RTRIM(StepDuration)), '') IS NULL
        THEN 1 ELSE 0
    END) AS MissingDurationOnly

FROM dbo.stg_StepAttempt;





SELECT
    COUNT(*) AS TotalRows,

    SUM(CASE
        WHEN NULLIF(LTRIM(RTRIM(KCDefault)), '') IS NULL
        THEN 1 ELSE 0
    END) AS MissingKC,

    CAST(
        100.0 *
        SUM(CASE
            WHEN NULLIF(LTRIM(RTRIM(KCDefault)), '') IS NULL
            THEN 1 ELSE 0
        END) / COUNT(*)
        AS DECIMAL(6,2)
    ) AS MissingPercentage

FROM dbo.stg_StepAttempt;




SELECT
    COUNT(*) AS ZeroDurationRows
FROM dbo.stg_StepAttempt
WHERE TRY_CONVERT(
    DECIMAL(10,3),
    NULLIF(LTRIM(RTRIM(StepDuration)), '')
) = 0;





SELECT
    COUNT(*) AS LongDurationRows,

    MAX(TRY_CONVERT(
        DECIMAL(10,3),
        NULLIF(LTRIM(RTRIM(StepDuration)), '')
    )) AS MaximumDuration

FROM dbo.stg_StepAttempt
WHERE TRY_CONVERT(
    DECIMAL(10,3),
    NULLIF(LTRIM(RTRIM(StepDuration)), '')
) > 1000;





SELECT
    COUNT(*) AS NegativeDurationRows,

    MIN(TRY_CONVERT(
        DECIMAL(10,3),
        NULLIF(LTRIM(RTRIM(StepDuration)), '')
    )) AS MinimumDuration

FROM dbo.stg_StepAttempt
WHERE TRY_CONVERT(
    DECIMAL(10,3),
    NULLIF(LTRIM(RTRIM(StepDuration)), '')
) < 0;




SELECT
    COUNT(*) AS TotalRows,
    COUNT(DISTINCT RowID) AS UniqueRowIDs,
    MIN(TRY_CONVERT(BIGINT, RowID)) AS MinimumRowID,
    MAX(TRY_CONVERT(BIGINT, RowID)) AS MaximumRowID
FROM dbo.stg_StepAttempt;

