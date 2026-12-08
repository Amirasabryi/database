/* =====================================================================
   File 2/4 : Verified-only views, stored procedures, robot role
   The robot/API must ONLY use these objects (never the base tables).
   ===================================================================== */
USE UniversityRobotDB;
GO

/* ---------- Views (verified + active only) ---------- */
CREATE OR ALTER VIEW dbo.vw_Places AS
SELECT l.location_id, l.code, l.location_type, l.room_number, l.floor_no,
       l.name_ar, l.name_en, l.description_ar, l.description_en, l.is_accessible,
       b.building_id, b.code AS building_code,
       b.name_ar AS building_name_ar, b.name_en AS building_name_en
FROM dbo.Locations l
JOIN dbo.Buildings b ON b.building_id = l.building_id
WHERE l.is_verified = 1 AND l.is_active = 1 AND b.is_verified = 1;
GO

CREATE OR ALTER VIEW dbo.vw_Departments AS
SELECT d.department_id, d.name_ar, d.name_en, d.description_ar, d.description_en,
       d.phone, d.email, p.location_id, p.room_number, p.floor_no,
       p.building_name_ar, p.building_name_en
FROM dbo.Departments d
LEFT JOIN dbo.vw_Places p ON p.location_id = d.location_id
WHERE d.is_verified = 1;
GO

CREATE OR ALTER VIEW dbo.vw_Offices AS
SELECT o.office_id, o.occupant_name, o.job_title_ar, o.job_title_en, o.office_hours,
       o.phone, o.email, o.department_id, p.location_id, p.room_number, p.floor_no,
       p.name_ar AS place_name_ar, p.name_en AS place_name_en,
       p.building_name_ar, p.building_name_en
FROM dbo.Offices o
JOIN dbo.vw_Places p ON p.location_id = o.location_id
WHERE o.is_verified = 1;
GO

CREATE OR ALTER VIEW dbo.vw_Services AS
SELECT s.service_id, s.name_ar, s.name_en, s.description_ar, s.description_en,
       s.requirements_ar, s.requirements_en, s.working_hours, s.fee_text,
       s.department_id, p.location_id, p.room_number, p.floor_no,
       p.building_name_ar, p.building_name_en
FROM dbo.Services s
LEFT JOIN dbo.vw_Places p ON p.location_id = s.location_id
WHERE s.is_verified = 1;
GO

CREATE OR ALTER VIEW dbo.vw_KnowledgeBase AS
SELECT kb_id, category, question_ar, question_en, answer_ar, answer_en, related_location_id, source
FROM dbo.KnowledgeBase
WHERE is_verified = 1;
GO

/* Graph edges in BOTH directions, only between verified/active nodes */
CREATE OR ALTER VIEW dbo.vw_NavEdges AS
SELECT e.from_location_id AS from_id, e.to_location_id AS to_id,
       e.distance_m, e.is_accessible, e.hint_ar, e.hint_en
FROM dbo.NavigationEdges e
JOIN dbo.vw_Places a ON a.location_id = e.from_location_id
JOIN dbo.vw_Places b ON b.location_id = e.to_location_id
UNION ALL
SELECT e.to_location_id, e.from_location_id,
       e.distance_m, e.is_accessible, e.hint_ar, e.hint_en
FROM dbo.NavigationEdges e
JOIN dbo.vw_Places a ON a.location_id = e.from_location_id
JOIN dbo.vw_Places b ON b.location_id = e.to_location_id;
GO

/* ---------- Search places (name / room / keyword, Arabic or English) ---------- */
CREATE OR ALTER PROCEDURE dbo.usp_SearchPlaces
    @q NVARCHAR(100), @top INT = 5
AS
BEGIN
    SET NOCOUNT ON;
    SET @q = LTRIM(RTRIM(@q));
    IF @q IS NULL OR LEN(@q) = 0 RETURN;
    DECLARE @pat NVARCHAR(220) =
        N'%' + REPLACE(REPLACE(REPLACE(@q, N'[', N'[[]'), N'%', N'[%]'), N'_', N'[_]') + N'%';

    SELECT TOP (@top)
           p.location_id AS node_id, p.code, p.location_type, p.room_number, p.floor_no,
           p.name_ar, p.name_en, p.building_name_ar, p.building_name_en, p.is_accessible
    FROM dbo.vw_Places p
    WHERE p.name_ar LIKE @pat OR p.name_en LIKE @pat OR p.room_number = @q OR p.code = @q
       OR EXISTS (SELECT 1 FROM dbo.LocationKeywords k
                  WHERE k.location_id = p.location_id AND k.keyword LIKE @pat)
    ORDER BY CASE WHEN p.room_number = @q OR p.name_en = @q OR p.name_ar = @q THEN 1
                  WHEN p.name_en LIKE @q + N'%' OR p.name_ar LIKE @q + N'%'   THEN 2
                  ELSE 3 END,
             p.name_en;
END;
GO

/* ---------- One place + what is inside it ---------- */
CREATE OR ALTER PROCEDURE dbo.usp_GetPlace @location_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT * FROM dbo.vw_Places WHERE location_id = @location_id;                 -- result 1
    SELECT department_id, name_ar, name_en, phone, email
      FROM dbo.vw_Departments WHERE location_id = @location_id;                    -- result 2
    SELECT office_id, occupant_name, job_title_ar, job_title_en, office_hours, phone, email
      FROM dbo.vw_Offices WHERE location_id = @location_id;                        -- result 3
    SELECT service_id, name_ar, name_en, working_hours
      FROM dbo.vw_Services WHERE location_id = @location_id;                       -- result 4
END;
GO

/* ---------- Search services ---------- */
CREATE OR ALTER PROCEDURE dbo.usp_SearchServices @q NVARCHAR(100), @top INT = 5
AS
BEGIN
    SET NOCOUNT ON;
    SET @q = LTRIM(RTRIM(@q));
    IF @q IS NULL OR LEN(@q) = 0 RETURN;
    DECLARE @pat NVARCHAR(220) =
        N'%' + REPLACE(REPLACE(REPLACE(@q, N'[', N'[[]'), N'%', N'[%]'), N'_', N'[_]') + N'%';
    SELECT TOP (@top) * FROM dbo.vw_Services
    WHERE name_ar LIKE @pat OR name_en LIKE @pat OR description_ar LIKE @pat OR description_en LIKE @pat
    ORDER BY name_en;
END;
GO

/* ---------- Search Q&A. Empty result => robot must say "I don't know" ---------- */
CREATE OR ALTER PROCEDURE dbo.usp_SearchKnowledge @q NVARCHAR(200), @top INT = 3
AS
BEGIN
    SET NOCOUNT ON;
    SET @q = LTRIM(RTRIM(@q));
    IF @q IS NULL OR LEN(@q) = 0 RETURN;
    DECLARE @pat NVARCHAR(420) =
        N'%' + REPLACE(REPLACE(REPLACE(@q, N'[', N'[[]'), N'%', N'[%]'), N'_', N'[_]') + N'%';
    SELECT TOP (@top) * FROM dbo.vw_KnowledgeBase
    WHERE question_ar LIKE @pat OR question_en LIKE @pat OR answer_ar LIKE @pat OR answer_en LIKE @pat
    ORDER BY CASE WHEN question_ar LIKE @pat OR question_en LIKE @pat THEN 1 ELSE 2 END;
END;
GO

/* ---------- Shortest route between two nodes (by distance) ---------- */
CREATE OR ALTER PROCEDURE dbo.usp_GetRoute
    @from_id INT, @to_id INT, @accessible_only BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.vw_Places WHERE location_id = @from_id)
    OR NOT EXISTS (SELECT 1 FROM dbo.vw_Places WHERE location_id = @to_id)
    BEGIN
        SELECT CAST(NULL AS INT) AS step_no WHERE 1 = 0;   -- unknown/unverified node => no route
        RETURN;
    END;

    DECLARE @path NVARCHAR(4000), @total DECIMAL(10,2);

    ;WITH Paths AS (
        SELECT CAST(@from_id AS INT) AS node_id,
               CAST(0 AS DECIMAL(10,2)) AS total_m,
               CAST(CAST(@from_id AS NVARCHAR(10)) AS NVARCHAR(4000)) AS path,
               CAST(0 AS INT) AS steps
        UNION ALL
        SELECT e.to_id,
               CAST(p.total_m + e.distance_m AS DECIMAL(10,2)),
               CAST(p.path + N',' + CAST(e.to_id AS NVARCHAR(10)) AS NVARCHAR(4000)),
               p.steps + 1
        FROM Paths p
        JOIN dbo.vw_NavEdges e ON e.from_id = p.node_id
        WHERE p.node_id <> @to_id
          AND p.steps < 30
          AND (@accessible_only = 0 OR e.is_accessible = 1)
          AND N',' + p.path + N',' NOT LIKE N'%,' + CAST(e.to_id AS NVARCHAR(10)) + N',%'
    )
    SELECT TOP (1) @path = path, @total = total_m
    FROM Paths WHERE node_id = @to_id
    ORDER BY total_m
    OPTION (MAXRECURSION 100);

    IF @path IS NULL
    BEGIN
        SELECT CAST(NULL AS INT) AS step_no WHERE 1 = 0;   -- no connected route
        RETURN;
    END;

    SELECT @from_id AS from_id, @to_id AS to_id, @total AS total_distance_m,
           (LEN(@path) - LEN(REPLACE(@path, N',', N''))) AS steps;          -- result 1: summary

    ;WITH s AS (
        SELECT CAST([key] AS INT) + 1 AS step_no, CAST(value AS INT) AS location_id
        FROM OPENJSON(N'[' + @path + N']')
    ), s2 AS (
        SELECT step_no, location_id, LAG(location_id) OVER (ORDER BY step_no) AS prev_id FROM s
    )
    SELECT s2.step_no, p.location_id AS node_id, p.name_ar, p.name_en, p.floor_no,
           p.building_name_ar, p.building_name_en,
           e.distance_m, e.hint_ar, e.hint_en                                -- result 2: step by step
    FROM s2
    JOIN dbo.vw_Places p ON p.location_id = s2.location_id
    LEFT JOIN dbo.vw_NavEdges e ON e.from_id = s2.prev_id AND e.to_id = s2.location_id
    ORDER BY s2.step_no;
END;
GO

/* ---------- Admin helpers ---------- */
CREATE OR ALTER PROCEDURE dbo.usp_AddEdge
    @code_a NVARCHAR(30), @code_b NVARCHAR(30), @distance_m DECIMAL(7,2),
    @is_accessible BIT = 1, @hint_ar NVARCHAR(250) = NULL, @hint_en NVARCHAR(250) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @a INT = (SELECT location_id FROM dbo.Locations WHERE code = @code_a);
    DECLARE @b INT = (SELECT location_id FROM dbo.Locations WHERE code = @code_b);
    IF @a IS NULL OR @b IS NULL THROW 50010, N'Unknown location code.', 1;
    INSERT dbo.NavigationEdges(from_location_id, to_location_id, distance_m, is_accessible, hint_ar, hint_en)
    VALUES (CASE WHEN @a < @b THEN @a ELSE @b END, CASE WHEN @a < @b THEN @b ELSE @a END,
            @distance_m, @is_accessible, @hint_ar, @hint_en);
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_VerifyRecord
    @table_name SYSNAME, @record_id INT, @verified_by NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    IF @verified_by IS NULL OR LEN(LTRIM(RTRIM(@verified_by))) = 0
        THROW 50001, N'verified_by is required.', 1;
    DECLARE @rows INT = 0;

    IF @table_name = N'Buildings' BEGIN
        UPDATE dbo.Buildings SET is_verified=1, verified_by=@verified_by, verified_at=SYSUTCDATETIME() WHERE building_id=@record_id;
        SET @rows = @@ROWCOUNT; END
    ELSE IF @table_name = N'Locations' BEGIN
        UPDATE dbo.Locations SET is_verified=1, verified_by=@verified_by, verified_at=SYSUTCDATETIME() WHERE location_id=@record_id;
        SET @rows = @@ROWCOUNT; END
    ELSE IF @table_name = N'Departments' BEGIN
        UPDATE dbo.Departments SET is_verified=1, verified_by=@verified_by, verified_at=SYSUTCDATETIME() WHERE department_id=@record_id;
        SET @rows = @@ROWCOUNT; END
    ELSE IF @table_name = N'Offices' BEGIN
        UPDATE dbo.Offices SET is_verified=1, verified_by=@verified_by, verified_at=SYSUTCDATETIME() WHERE office_id=@record_id;
        SET @rows = @@ROWCOUNT; END
    ELSE IF @table_name = N'Services' BEGIN
        UPDATE dbo.Services SET is_verified=1, verified_by=@verified_by, verified_at=SYSUTCDATETIME() WHERE service_id=@record_id;
        SET @rows = @@ROWCOUNT; END
    ELSE IF @table_name = N'KnowledgeBase' BEGIN
        UPDATE dbo.KnowledgeBase SET is_verified=1, verified_by=@verified_by, verified_at=SYSUTCDATETIME() WHERE kb_id=@record_id;
        SET @rows = @@ROWCOUNT; END
    ELSE THROW 50002, N'Unknown table name.', 1;

    IF @rows = 0 THROW 50003, N'Record not found.', 1;
    INSERT dbo.VerificationLog(table_name, record_id, action, performed_by)
    VALUES (@table_name, @record_id, N'VERIFY', @verified_by);
END;
GO

/* ---------- Least-privilege role for the robot / API ---------- */
IF DATABASE_PRINCIPAL_ID(N'robot_reader') IS NULL CREATE ROLE robot_reader;
GO
GRANT SELECT  ON dbo.vw_Places        TO robot_reader;
GRANT SELECT  ON dbo.vw_Departments   TO robot_reader;
GRANT SELECT  ON dbo.vw_Offices       TO robot_reader;
GRANT SELECT  ON dbo.vw_Services      TO robot_reader;
GRANT SELECT  ON dbo.vw_KnowledgeBase TO robot_reader;
GRANT EXECUTE ON dbo.usp_SearchPlaces    TO robot_reader;
GRANT EXECUTE ON dbo.usp_GetPlace        TO robot_reader;
GRANT EXECUTE ON dbo.usp_SearchServices  TO robot_reader;
GRANT EXECUTE ON dbo.usp_SearchKnowledge TO robot_reader;
GRANT EXECUTE ON dbo.usp_GetRoute        TO robot_reader;
GO
