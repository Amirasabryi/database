/* =====================================================================
   File 3/4 : SAMPLE data (placeholder campus) - replace with real data.
   Marked verified_by = 'SAMPLE_SEED' so it works for demo/testing.
   Phones/e-mails/names are intentionally left NULL: fill from official sources only.
   ===================================================================== */
USE UniversityRobotDB;
GO

INSERT dbo.Buildings(code,name_ar,name_en,floors_count,is_verified,verified_by,verified_at) VALUES
(N'A',N'مبنى الإدارة',N'Administration Building',2,1,N'SAMPLE_SEED',SYSUTCDATETIME()),
(N'B',N'مبنى الهندسة',N'Engineering Building',2,1,N'SAMPLE_SEED',SYSUTCDATETIME()),
(N'C',N'مبنى المكتبة والخدمات',N'Library & Services Building',1,1,N'SAMPLE_SEED',SYSUTCDATETIME());
GO

INSERT dbo.Locations(code,building_id,floor_no,location_type,room_number,name_ar,name_en,is_accessible,is_verified,verified_by,verified_at)
SELECT v.code, b.building_id, v.floor_no, v.typ, v.room, v.ar, v.en, 1, 1, N'SAMPLE_SEED', SYSUTCDATETIME()
FROM (VALUES
 (N'A-G-ENT',N'A',0,N'entrance',   NULL,   N'المدخل الرئيسي',        N'Main Entrance'),
 (N'A-G-REC',N'A',0,N'service',    N'A001',N'مكتب الاستقبال',        N'Reception Desk'),
 (N'A-G-COR',N'A',0,N'corridor',   NULL,   N'الممر الرئيسي',         N'Main Corridor'),
 (N'A-G-ELV',N'A',0,N'elevator',   NULL,   N'المصعد',                N'Elevator A'),
 (N'A-G-STA',N'A',0,N'office',     N'A010',N'شؤون الطلاب',           N'Student Affairs Office'),
 (N'A-G-REG',N'A',0,N'office',     N'A012',N'مكتب التسجيل',          N'Registrar Office'),
 (N'A-1-ELV',N'A',1,N'elevator',   NULL,   N'المصعد (الدور الأول)',  N'Elevator A (1st floor)'),
 (N'A-1-COR',N'A',1,N'corridor',   NULL,   N'ممر الدور الأول',       N'1st Floor Corridor'),
 (N'A-1-ADM',N'A',1,N'office',     N'A101',N'مكتب القبول',           N'Admissions Office'),
 (N'B-G-ENT',N'B',0,N'entrance',   NULL,   N'مدخل مبنى الهندسة',     N'Engineering Building Entrance'),
 (N'B-G-COR',N'B',0,N'corridor',   NULL,   N'ممر مبنى الهندسة',      N'Engineering Ground Corridor'),
 (N'B-G-RST',N'B',0,N'restroom',   NULL,   N'دورة المياه',           N'Restrooms'),
 (N'B-G-H1', N'B',0,N'lecture_hall',N'B001',N'قاعة المحاضرات 1',     N'Lecture Hall 1'),
 (N'B-G-LAB',N'B',0,N'lab',        N'B010',N'معمل الميكاترونيكس',    N'Mechatronics Lab'),
 (N'B-G-ELV',N'B',0,N'elevator',   NULL,   N'مصعد مبنى الهندسة',     N'Elevator B'),
 (N'B-1-ELV',N'B',1,N'elevator',   NULL,   N'مصعد مبنى الهندسة (الدور الأول)', N'Elevator B (1st floor)'),
 (N'B-1-COR',N'B',1,N'corridor',   NULL,   N'ممر الدور الأول - الهندسة', N'Engineering 1st Floor Corridor'),
 (N'B-1-DEP',N'B',1,N'office',     N'B101',N'قسم هندسة الميكاترونيكس', N'Mechatronics Engineering Department'),
 (N'C-G-ENT',N'C',0,N'entrance',   NULL,   N'مدخل المكتبة',          N'Library Entrance'),
 (N'C-G-LIB',N'C',0,N'library',    N'C001',N'المكتبة',               N'Library'),
 (N'C-G-CAF',N'C',0,N'cafeteria',  N'C002',N'الكافيتريا',            N'Cafeteria')
) v(code,bcode,floor_no,typ,room,ar,en)
JOIN dbo.Buildings b ON b.code = v.bcode;
GO

/* Keywords */
INSERT dbo.LocationKeywords(location_id,keyword,lang)
SELECT l.location_id, v.kw, v.lang
FROM (VALUES
 (N'A-G-REC',N'استقبال','ar'),(N'A-G-REC',N'reception','en'),(N'A-G-REC',N'information','en'),
 (N'A-G-STA',N'student affairs','en'),(N'A-G-REG',N'registration','en'),(N'A-G-REG',N'تسجيل المواد',N'ar'),
 (N'A-1-ADM',N'admission','en'),(N'A-1-ADM',N'تقديم','ar'),
 (N'B-G-RST',N'toilet','en'),(N'B-G-RST',N'bathroom','en'),(N'B-G-RST',N'حمام','ar'),(N'B-G-RST',N'تواليت','ar'),
 (N'B-G-LAB',N'mechatronics','en'),(N'B-G-LAB',N'ميكاترونيكس','ar'),
 (N'B-1-DEP',N'mechatronics','en'),(N'B-1-DEP',N'ميكاترونيكس','ar'),
 (N'C-G-LIB',N'books','en'),(N'C-G-LIB',N'كتب','ar'),
 (N'C-G-CAF',N'canteen','en'),(N'C-G-CAF',N'food','en'),(N'C-G-CAF',N'كافتيريا','ar'),(N'C-G-CAF',N'أكل','ar')
) v(code,kw,lang)
JOIN dbo.Locations l ON l.code = v.code;
GO

/* Navigation graph (distances in metres - sample values) */
EXEC dbo.usp_AddEdge N'A-G-ENT', N'A-G-COR', 10, 1, N'سر مستقيم داخل الممر الرئيسي', N'Walk straight into the main corridor';
EXEC dbo.usp_AddEdge N'A-G-REC', N'A-G-COR', 5,  1, N'مكتب الاستقبال على جانب الممر', N'The reception desk is beside the corridor';
EXEC dbo.usp_AddEdge N'A-G-STA', N'A-G-COR', 8,  1, N'شؤون الطلاب على اليمين', N'Student Affairs is on the right';
EXEC dbo.usp_AddEdge N'A-G-REG', N'A-G-COR', 12, 1, N'مكتب التسجيل على اليسار', N'The Registrar is on the left';
EXEC dbo.usp_AddEdge N'A-G-ELV', N'A-G-COR', 15, 1, N'المصعد في نهاية الممر', N'The elevator is at the end of the corridor';
EXEC dbo.usp_AddEdge N'A-G-ELV', N'A-1-ELV', 4,  1, N'اصعد بالمصعد إلى الدور الأول', N'Take the elevator to the 1st floor';
EXEC dbo.usp_AddEdge N'A-1-ELV', N'A-1-COR', 3,  1, N'اخرج من المصعد إلى الممر', N'Exit the elevator into the corridor';
EXEC dbo.usp_AddEdge N'A-1-ADM', N'A-1-COR', 7,  1, N'مكتب القبول في آخر الممر', N'Admissions is at the end of the corridor';
EXEC dbo.usp_AddEdge N'A-G-COR', N'B-G-ENT', 60, 1, N'اخرج إلى الممشى الخارجي متجهًا إلى مبنى الهندسة', N'Exit via the outdoor walkway to the Engineering Building';
EXEC dbo.usp_AddEdge N'B-G-ENT', N'B-G-COR', 8,  1, N'ادخل إلى ممر مبنى الهندسة', N'Enter the Engineering ground corridor';
EXEC dbo.usp_AddEdge N'B-G-H1',  N'B-G-COR', 10, 1, N'قاعة المحاضرات 1 على اليمين', N'Lecture Hall 1 is on the right';
EXEC dbo.usp_AddEdge N'B-G-LAB', N'B-G-COR', 15, 1, N'معمل الميكاترونيكس على اليسار', N'The Mechatronics Lab is on the left';
EXEC dbo.usp_AddEdge N'B-G-RST', N'B-G-COR', 6,  1, N'دورة المياه بجانب المدخل', N'Restrooms are next to the entrance';
EXEC dbo.usp_AddEdge N'B-G-ELV', N'B-G-COR', 18, 1, N'المصعد في نهاية الممر', N'The elevator is at the end of the corridor';
EXEC dbo.usp_AddEdge N'B-G-ELV', N'B-1-ELV', 4,  1, N'اصعد بالمصعد إلى الدور الأول', N'Take the elevator to the 1st floor';
EXEC dbo.usp_AddEdge N'B-1-ELV', N'B-1-COR', 3,  1, N'اخرج من المصعد إلى الممر', N'Exit the elevator into the corridor';
EXEC dbo.usp_AddEdge N'B-1-DEP', N'B-1-COR', 6,  1, N'مكتب القسم على اليمين', N'The department office is on the right';
EXEC dbo.usp_AddEdge N'A-G-ENT', N'C-G-ENT', 80, 1, N'اتجه إلى مبنى المكتبة', N'Head to the Library Building';
EXEC dbo.usp_AddEdge N'C-G-ENT', N'C-G-LIB', 5,  1, N'المكتبة أمامك مباشرة', N'The library is straight ahead';
EXEC dbo.usp_AddEdge N'C-G-ENT', N'C-G-CAF', 12, 1, N'الكافيتيريا على اليمين', N'The cafeteria is on the right';
GO

/* Departments */
INSERT dbo.Departments(name_ar,name_en,description_ar,description_en,location_id,is_verified,verified_by,verified_at)
SELECT v.ar, v.en, v.dar, v.den, l.location_id, 1, N'SAMPLE_SEED', SYSUTCDATETIME()
FROM (VALUES
 (N'قسم هندسة الميكاترونيكس',N'Mechatronics Engineering Department',N'قسم أكاديمي',N'Academic department',N'B-1-DEP'),
 (N'شؤون الطلاب',N'Student Affairs',N'خدمات الطلاب',N'Student services',N'A-G-STA'),
 (N'التسجيل',N'Registrar',N'التسجيل وشؤون السجلات',N'Registration and records',N'A-G-REG'),
 (N'القبول',N'Admissions',N'القبول والتقديم',N'Admissions and applications',N'A-1-ADM')
) v(ar,en,dar,den,lcode)
JOIN dbo.Locations l ON l.code = v.lcode;
GO

/* Offices (no personal names / phones in sample data) */
INSERT dbo.Offices(location_id,department_id,job_title_ar,job_title_en,office_hours,is_verified,verified_by,verified_at)
SELECT l.location_id, d.department_id, v.tar, v.ten, N'Sun-Thu 09:00-15:00 (sample)', 1, N'SAMPLE_SEED', SYSUTCDATETIME()
FROM (VALUES
 (N'B-1-DEP',N'Mechatronics Engineering Department',N'رئيس القسم',N'Head of Department'),
 (N'A-G-STA',N'Student Affairs',N'مدير شؤون الطلاب',N'Student Affairs Manager'),
 (N'A-G-REG',N'Registrar',N'مسؤول التسجيل',N'Registrar Officer'),
 (N'A-1-ADM',N'Admissions',N'مسؤول القبول',N'Admissions Officer')
) v(lcode,dname,tar,ten)
JOIN dbo.Locations l ON l.code = v.lcode
JOIN dbo.Departments d ON d.name_en = v.dname;
GO

/* Services */
INSERT dbo.Services(name_ar,name_en,description_ar,description_en,requirements_ar,requirements_en,working_hours,location_id,department_id,is_verified,verified_by,verified_at)
SELECT v.ar, v.en, v.dar, v.den, v.rar, v.ren, N'Sun-Thu 09:00-15:00 (sample)', l.location_id, d.department_id, 1, N'SAMPLE_SEED', SYSUTCDATETIME()
FROM (VALUES
 (N'استخراج بطاقة الطالب',N'Student ID Card',N'إصدار أو استبدال بطاقة الطالب',N'Issue or replace the student ID card',N'صورة شخصية وإثبات هوية',N'Personal photo and ID',N'A-G-STA',N'Student Affairs'),
 (N'طلب كشف درجات',N'Transcript Request',N'طلب كشف درجات رسمي',N'Request an official transcript',N'بطاقة الطالب',N'Student ID card',N'A-G-REG',N'Registrar'),
 (N'الاستفسار عن القبول',N'Admissions Inquiry',N'معلومات التقديم والقبول',N'Application and admission information',NULL,NULL,N'A-1-ADM',N'Admissions')
) v(ar,en,dar,den,rar,ren,lcode,dname)
JOIN dbo.Locations l ON l.code = v.lcode
JOIN dbo.Departments d ON d.name_en = v.dname;
GO

/* Knowledge base */
INSERT dbo.KnowledgeBase(category,question_ar,question_en,answer_ar,answer_en,related_location_id,source,is_verified,verified_by,verified_at)
SELECT v.cat, v.qar, v.qen, v.aar, v.aen, l.location_id, N'SAMPLE - replace with official source', 1, N'SAMPLE_SEED', SYSUTCDATETIME()
FROM (VALUES
 (N'services',N'أين أستخرج بطاقة الطالب؟',N'Where can I get my student ID card?',N'من مكتب شؤون الطلاب في مبنى الإدارة بالدور الأرضي.',N'From the Student Affairs office on the ground floor of the Administration Building.',N'A-G-STA'),
 (N'facilities',N'أين المكتبة؟',N'Where is the library?',N'المكتبة في مبنى المكتبة والخدمات.',N'The library is in the Library & Services Building.',N'C-G-LIB')
) v(cat,qar,qen,aar,aen,lcode)
JOIN dbo.Locations l ON l.code = v.lcode;
GO