
USE master;
GO

IF DB_ID(N'EduFatigueDW') IS NULL
BEGIN
    CREATE DATABASE EduFatigueDW;
END;
GO

SELECT name, state_desc
FROM sys.databases
WHERE name = N'EduFatigueDW';
GO
