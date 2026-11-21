
USE EduFatigueDW;
GO

SET LANGUAGE us_english;
GO

;WITH d AS
(
    SELECT CAST('2005-08-01' AS DATE) AS FullDate

    UNION ALL

    SELECT DATEADD(DAY, 1, FullDate)
    FROM d
    WHERE FullDate < '2006-08-31'
)
INSERT INTO dbo.Dim_Date
(
    DateKey,
    FullDate,
    YearNum,
    MonthNum,
    MonthName,
    DayNum,
    DayOfWeekNum,
    DayName,
    WeekOfYear,
    IsWeekend
)
SELECT
    YEAR(FullDate) * 10000
        + MONTH(FullDate) * 100
        + DAY(FullDate),

    FullDate,
    YEAR(FullDate),
    MONTH(FullDate),
    DATENAME(MONTH, FullDate),
    DAY(FullDate),

    (DATEDIFF(DAY, '2005-01-03', FullDate) % 7) + 1,

    DATENAME(WEEKDAY, FullDate),

    DATEPART(ISO_WEEK, FullDate),

    CASE
        WHEN (DATEDIFF(DAY, '2005-01-03', FullDate) % 7) + 1 >= 6
        THEN 1
        ELSE 0
    END

FROM d
WHERE NOT EXISTS
(
    SELECT 1
    FROM dbo.Dim_Date existingDate
    WHERE existingDate.FullDate = d.FullDate
)
OPTION (MAXRECURSION 1000);
GO

SELECT
    COUNT(*) AS DimDateRows,
    MIN(FullDate) AS FirstDate,
    MAX(FullDate) AS LastDate
FROM dbo.Dim_Date;
GO

SELECT TOP 10
    FullDate,
    MonthName,
    DayName,
    DayOfWeekNum,
    IsWeekend
FROM dbo.Dim_Date
ORDER BY FullDate;
GO
