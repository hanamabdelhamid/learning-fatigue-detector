
USE EduFatigueDW;
GO

IF NOT EXISTS (SELECT 1 FROM dbo.Dim_KC WHERE KCKey = -1)
BEGIN
    SET IDENTITY_INSERT dbo.Dim_KC ON;

    INSERT INTO dbo.Dim_KC (KCKey, KCName, KCShortName, KCType)
    VALUES (-1, N'Unknown KC', N'Unknown KC', N'Unknown');

    SET IDENTITY_INSERT dbo.Dim_KC OFF;
END;
GO

SELECT KCKey, KCName, KCShortName, KCType
FROM dbo.Dim_KC
WHERE KCKey = -1;
GO
