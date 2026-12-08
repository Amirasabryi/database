/* =====================================================================
   File 4/4 : Test queries (run after files 1-3)
   ===================================================================== */
USE UniversityRobotDB;
GO

-- 1) Search (English / Arabic / room number / keyword)
EXEC dbo.usp_SearchPlaces N'mechatronics';
EXEC dbo.usp_SearchPlaces N'حمام';
EXEC dbo.usp_SearchPlaces N'A101';

-- 2) Place details (+ departments, offices, services inside it)
DECLARE @dep INT = (SELECT location_id FROM dbo.Locations WHERE code = N'B-1-DEP');
EXEC dbo.usp_GetPlace @dep;

-- 3) Route: Main Entrance -> Mechatronics Department
DECLARE @from INT = (SELECT location_id FROM dbo.Locations WHERE code = N'A-G-ENT');
DECLARE @to   INT = (SELECT location_id FROM dbo.Locations WHERE code = N'B-1-DEP');
EXEC dbo.usp_GetRoute @from, @to, 0;

-- 4) Services + Q&A
EXEC dbo.usp_SearchServices N'transcript';
EXEC dbo.usp_SearchKnowledge N'student ID';

-- 5) Anti-hallucination test: edit a record => it disappears until re-verified
DECLARE @lib INT = (SELECT location_id FROM dbo.Locations WHERE code = N'C-G-LIB');
UPDATE dbo.Locations SET name_en = N'Central Library' WHERE location_id = @lib;
EXEC dbo.usp_SearchPlaces N'library';                       -- returns nothing (unverified)
EXEC dbo.usp_VerifyRecord N'Locations', @lib, N'Dr. Reviewer';
EXEC dbo.usp_SearchPlaces N'library';                       -- visible again

-- 6) Unknown question => empty result => robot must answer "I don't have verified info"
EXEC dbo.usp_SearchKnowledge N'tuition fees for 2030';
GO
