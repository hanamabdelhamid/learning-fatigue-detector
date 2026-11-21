
USE EduFatigueDW;
GO

/*
 Test the CHECK constraint only.
 We create valid temporary dimension rows,
 then try to insert an invalid target value (2).

 All temporary records are rolled back.
*/

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRY

    BEGIN TRANSACTION;

    DECLARE @StudentKey INT;
    DECLARE @ProblemKey INT;

    -- Create a valid temporary student
    INSERT INTO dbo.Dim_Student (StudentID)
    VALUES (N'TEST_CHECK_STUDENT');

    SET @StudentKey = SCOPE_IDENTITY();

    -- Create a valid temporary problem
    INSERT INTO dbo.Dim_Problem
    (
        UnitCode,
        SectionCode,
        ProblemName,
        ProblemHierarchy
    )
    VALUES
    (
        N'TEST_UNIT',
        N'TEST_SECTION',
        N'TEST_PROBLEM',
        N'TEST_HIERARCHY'
    );

    SET @ProblemKey = SCOPE_IDENTITY();

    -- Verify the date exists
    IF NOT EXISTS
    (
        SELECT 1
        FROM dbo.Dim_Date
        WHERE DateKey = 20050830
    )
        THROW 51000, 'Required test date is missing.', 1;

    -- All foreign keys are valid.
    -- Only CorrectFirstAttempt is invalid.
    INSERT INTO dbo.Fact_StepAttempt
    (
        RowID,
        StudentKey,
        ProblemKey,
        KCKey,
        DateKey,
        StartHour,
        ProblemView,
        FirstTransactionTime,
        StepEndTime,
        Incorrects,
        Hints,
        Corrects,
        CorrectFirstAttempt,
        KCCount
    )
    VALUES
    (
        -919999,
        @StudentKey,
        @ProblemKey,
        -1,
        20050830,
        9,
        1,
        '2005-08-30T09:00:00',
        '2005-08-30T09:00:10',
        0,
        0,
        0,
        2,
        0
    );

    -- If the INSERT succeeds, the CHECK is missing.
    THROW 51010,
        'ERROR: Invalid target was accepted.',
        1;

END TRY

BEGIN CATCH

    DECLARE @ErrorNumber INT = ERROR_NUMBER();
    DECLARE @ErrorMessage NVARCHAR(4000) = ERROR_MESSAGE();

    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    IF @ErrorNumber = 547
       AND @ErrorMessage LIKE
           '%CK_Fact_StepAttempt_Target%'
    BEGIN
        PRINT 'PASS: Target CHECK constraint works correctly.';
    END
    ELSE
    BEGIN
        THROW;
    END

END CATCH;
GO
