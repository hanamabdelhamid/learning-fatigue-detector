
USE EduFatigueDW;
GO

IF OBJECT_ID(N'dbo.Dim_Student', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Dim_Student
    (
        StudentKey         INT IDENTITY(1,1) NOT NULL,
        StudentID          NVARCHAR(20)      NOT NULL,
        FirstActivityDate  DATE              NULL,
        TotalSteps         INT               NULL,

        CONSTRAINT PK_Dim_Student PRIMARY KEY (StudentKey),
        CONSTRAINT UQ_Dim_Student_StudentID UNIQUE (StudentID)
    );
END;
GO

IF OBJECT_ID(N'dbo.Dim_Problem', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Dim_Problem
    (
        ProblemKey          INT IDENTITY(1,1) NOT NULL,
        UnitCode            NVARCHAR(30)      NOT NULL,
        SectionCode         NVARCHAR(40)      NOT NULL,
        ProblemName         NVARCHAR(30)      NOT NULL,
        ProblemHierarchy    NVARCHAR(100)    NOT NULL,

        CONSTRAINT PK_Dim_Problem PRIMARY KEY (ProblemKey),
        CONSTRAINT UQ_Dim_Problem_NaturalKey
            UNIQUE (UnitCode, SectionCode, ProblemName)
    );
END;
GO

IF OBJECT_ID(N'dbo.Dim_KC', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Dim_KC
    (
        KCKey        INT IDENTITY(1,1) NOT NULL,
        KCName       NVARCHAR(700)     NOT NULL,
        KCShortName  NVARCHAR(100)     NOT NULL,
        KCType       NVARCHAR(20)      NOT NULL,

        CONSTRAINT PK_Dim_KC PRIMARY KEY (KCKey)
    );
END;
GO

IF OBJECT_ID(N'dbo.Dim_Date', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Dim_Date
    (
        DateKey        INT           NOT NULL,
        FullDate       DATE          NOT NULL,
        YearNum        SMALLINT      NOT NULL,
        MonthNum       TINYINT       NOT NULL,
        MonthName      NVARCHAR(10)  NOT NULL,
        DayNum         TINYINT       NOT NULL,
        DayOfWeekNum   TINYINT       NOT NULL,
        DayName        NVARCHAR(10)  NOT NULL,
        WeekOfYear     TINYINT       NOT NULL,
        IsWeekend      TINYINT       NOT NULL,

        CONSTRAINT PK_Dim_Date PRIMARY KEY (DateKey),
        CONSTRAINT UQ_Dim_Date_FullDate UNIQUE (FullDate),
        CONSTRAINT CK_Dim_Date_MonthNum CHECK (MonthNum BETWEEN 1 AND 12),
        CONSTRAINT CK_Dim_Date_DayOfWeekNum CHECK (DayOfWeekNum BETWEEN 1 AND 7),
        CONSTRAINT CK_Dim_Date_IsWeekend CHECK (IsWeekend IN (0, 1))
    );
END;
GO

SELECT name AS DimensionTable
FROM sys.tables
WHERE name IN (N'Dim_Student', N'Dim_Problem', N'Dim_KC', N'Dim_Date')
ORDER BY name;
GO
