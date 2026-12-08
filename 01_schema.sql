/* =====================================================================
   University Robot Database  -  Microsoft SQL Server (2016 SP1+)
   File 1/4 : Database + tables + constraints + triggers
   Design rule: NOTHING is exposed to the robot unless is_verified = 1
   ===================================================================== */
IF DB_ID(N'UniversityRobotDB') IS NULL CREATE DATABASE UniversityRobotDB;
GO
USE UniversityRobotDB;
GO

/* ---------- Buildings ---------- */
CREATE TABLE dbo.Buildings (
    building_id    INT IDENTITY(1,1) CONSTRAINT PK_Buildings PRIMARY KEY,
    code           NVARCHAR(10)  NOT NULL CONSTRAINT UQ_Buildings_code UNIQUE,
    name_ar        NVARCHAR(150) NOT NULL,
    name_en        NVARCHAR(150) NOT NULL,
    description_ar NVARCHAR(500) NULL,
    description_en NVARCHAR(500) NULL,
    floors_count   TINYINT       NOT NULL CONSTRAINT DF_Buildings_floors DEFAULT 1,
    is_verified    BIT           NOT NULL CONSTRAINT DF_Buildings_ver DEFAULT 0,
    verified_by    NVARCHAR(100) NULL,
    verified_at    DATETIME2(0)  NULL,
    updated_at     DATETIME2(0)  NOT NULL CONSTRAINT DF_Buildings_upd DEFAULT SYSUTCDATETIME(),
    CONSTRAINT CK_Buildings_ver CHECK (is_verified = 0 OR (verified_by IS NOT NULL AND verified_at IS NOT NULL))
);
GO

/* ---------- Locations (every navigable point = a "node") ---------- */
CREATE TABLE dbo.Locations (
    location_id    INT IDENTITY(1,1) CONSTRAINT PK_Locations PRIMARY KEY,
    code           NVARCHAR(30)  NOT NULL CONSTRAINT UQ_Locations_code UNIQUE,   -- e.g. B-1-DEP
    building_id    INT           NOT NULL CONSTRAINT FK_Locations_Buildings REFERENCES dbo.Buildings(building_id),
    floor_no       SMALLINT      NOT NULL,                                       -- 0 = ground
    location_type  NVARCHAR(20)  NOT NULL,
    room_number    NVARCHAR(20)  NULL,
    name_ar        NVARCHAR(150) NOT NULL,
    name_en        NVARCHAR(150) NOT NULL,
    description_ar NVARCHAR(500) NULL,
    description_en NVARCHAR(500) NULL,
    map_x          DECIMAL(8,2)  NULL,
    map_y          DECIMAL(8,2)  NULL,
    is_accessible  BIT           NOT NULL CONSTRAINT DF_Loc_acc DEFAULT 1,       -- wheelchair friendly
    is_active      BIT           NOT NULL CONSTRAINT DF_Loc_active DEFAULT 1,
    is_verified    BIT           NOT NULL CONSTRAINT DF_Loc_ver DEFAULT 0,
    verified_by    NVARCHAR(100) NULL,
    verified_at    DATETIME2(0)  NULL,
    updated_at     DATETIME2(0)  NOT NULL CONSTRAINT DF_Loc_upd DEFAULT SYSUTCDATETIME(),
    CONSTRAINT CK_Loc_type CHECK (location_type IN
        (N'entrance',N'hall',N'lecture_hall',N'lab',N'office',N'service',N'corridor',
         N'elevator',N'stairs',N'restroom',N'cafeteria',N'library',N'other')),
    CONSTRAINT CK_Loc_ver CHECK (is_verified = 0 OR (verified_by IS NOT NULL AND verified_at IS NOT NULL))
);
CREATE UNIQUE INDEX UX_Locations_room ON dbo.Locations(building_id, floor_no, room_number) WHERE room_number IS NOT NULL;
GO

/* ---------- Search keywords / aliases (Arabic + English) ---------- */
CREATE TABLE dbo.LocationKeywords (
    keyword_id  INT IDENTITY(1,1) CONSTRAINT PK_LocKeywords PRIMARY KEY,
    location_id INT NOT NULL CONSTRAINT FK_LocKeywords_Loc REFERENCES dbo.Locations(location_id) ON DELETE CASCADE,
    keyword     NVARCHAR(100) NOT NULL,
    lang        CHAR(2)       NOT NULL CONSTRAINT CK_LocKeywords_lang CHECK (lang IN ('ar','en'))
);
CREATE INDEX IX_LocKeywords_keyword ON dbo.LocationKeywords(keyword);
GO

/* ---------- Navigation graph (each pair stored ONCE, from_id < to_id) ---------- */
CREATE TABLE dbo.NavigationEdges (
    edge_id          INT IDENTITY(1,1) CONSTRAINT PK_NavEdges PRIMARY KEY,
    from_location_id INT NOT NULL CONSTRAINT FK_Nav_from REFERENCES dbo.Locations(location_id),
    to_location_id   INT NOT NULL CONSTRAINT FK_Nav_to   REFERENCES dbo.Locations(location_id),
    distance_m       DECIMAL(7,2) NOT NULL CONSTRAINT CK_Nav_dist CHECK (distance_m > 0),
    is_accessible    BIT NOT NULL CONSTRAINT DF_Nav_acc DEFAULT 1,
    hint_ar          NVARCHAR(250) NULL,
    hint_en          NVARCHAR(250) NULL,
    CONSTRAINT CK_Nav_order CHECK (from_location_id < to_location_id),
    CONSTRAINT UQ_Nav_pair  UNIQUE (from_location_id, to_location_id)
);
GO

/* ---------- Departments ---------- */
CREATE TABLE dbo.Departments (
    department_id  INT IDENTITY(1,1) CONSTRAINT PK_Departments PRIMARY KEY,
    name_ar        NVARCHAR(150) NOT NULL,
    name_en        NVARCHAR(150) NOT NULL CONSTRAINT UQ_Dept_name UNIQUE,
    description_ar NVARCHAR(500) NULL,
    description_en NVARCHAR(500) NULL,
    location_id    INT NULL CONSTRAINT FK_Dept_Loc REFERENCES dbo.Locations(location_id),
    phone          NVARCHAR(30)  NULL,
    email          NVARCHAR(150) NULL,
    is_verified    BIT NOT NULL CONSTRAINT DF_Dept_ver DEFAULT 0,
    verified_by    NVARCHAR(100) NULL,
    verified_at    DATETIME2(0)  NULL,
    updated_at     DATETIME2(0)  NOT NULL CONSTRAINT DF_Dept_upd DEFAULT SYSUTCDATETIME(),
    CONSTRAINT CK_Dept_ver CHECK (is_verified = 0 OR (verified_by IS NOT NULL AND verified_at IS NOT NULL))
);
GO

/* ---------- Offices ---------- */
CREATE TABLE dbo.Offices (
    office_id     INT IDENTITY(1,1) CONSTRAINT PK_Offices PRIMARY KEY,
    location_id   INT NOT NULL CONSTRAINT FK_Off_Loc  REFERENCES dbo.Locations(location_id),
    department_id INT NULL     CONSTRAINT FK_Off_Dept REFERENCES dbo.Departments(department_id),
    occupant_name NVARCHAR(150) NULL,
    job_title_ar  NVARCHAR(150) NULL,
    job_title_en  NVARCHAR(150) NULL,
    office_hours  NVARCHAR(150) NULL,
    phone         NVARCHAR(30)  NULL,
    email         NVARCHAR(150) NULL,
    is_verified   BIT NOT NULL CONSTRAINT DF_Off_ver DEFAULT 0,
    verified_by   NVARCHAR(100) NULL,
    verified_at   DATETIME2(0)  NULL,
    updated_at    DATETIME2(0)  NOT NULL CONSTRAINT DF_Off_upd DEFAULT SYSUTCDATETIME(),
    CONSTRAINT CK_Off_ver CHECK (is_verified = 0 OR (verified_by IS NOT NULL AND verified_at IS NOT NULL))
);
GO

/* ---------- Services ---------- */
CREATE TABLE dbo.Services (
    service_id      INT IDENTITY(1,1) CONSTRAINT PK_Services PRIMARY KEY,
    name_ar         NVARCHAR(150) NOT NULL,
    name_en         NVARCHAR(150) NOT NULL,
    description_ar  NVARCHAR(500) NULL,
    description_en  NVARCHAR(500) NULL,
    requirements_ar NVARCHAR(500) NULL,
    requirements_en NVARCHAR(500) NULL,
    working_hours   NVARCHAR(150) NULL,
    fee_text        NVARCHAR(100) NULL,
    location_id     INT NULL CONSTRAINT FK_Srv_Loc  REFERENCES dbo.Locations(location_id),
    department_id   INT NULL CONSTRAINT FK_Srv_Dept REFERENCES dbo.Departments(department_id),
    is_verified     BIT NOT NULL CONSTRAINT DF_Srv_ver DEFAULT 0,
    verified_by     NVARCHAR(100) NULL,
    verified_at     DATETIME2(0)  NULL,
    updated_at      DATETIME2(0)  NOT NULL CONSTRAINT DF_Srv_upd DEFAULT SYSUTCDATETIME(),
    CONSTRAINT CK_Srv_ver CHECK (is_verified = 0 OR (verified_by IS NOT NULL AND verified_at IS NOT NULL))
);
GO

/* ---------- Knowledge base (Q&A). A source is mandatory. ---------- */
CREATE TABLE dbo.KnowledgeBase (
    kb_id               INT IDENTITY(1,1) CONSTRAINT PK_KB PRIMARY KEY,
    category            NVARCHAR(50)  NOT NULL,
    question_ar         NVARCHAR(300) NULL,
    question_en         NVARCHAR(300) NULL,
    answer_ar           NVARCHAR(1000) NULL,
    answer_en           NVARCHAR(1000) NULL,
    related_location_id INT NULL CONSTRAINT FK_KB_Loc REFERENCES dbo.Locations(location_id),
    source              NVARCHAR(200) NOT NULL,          -- where the info came from (office / document)
    is_verified         BIT NOT NULL CONSTRAINT DF_KB_ver DEFAULT 0,
    verified_by         NVARCHAR(100) NULL,
    verified_at         DATETIME2(0)  NULL,
    updated_at          DATETIME2(0)  NOT NULL CONSTRAINT DF_KB_upd DEFAULT SYSUTCDATETIME(),
    CONSTRAINT CK_KB_has_q CHECK (question_ar IS NOT NULL OR question_en IS NOT NULL),
    CONSTRAINT CK_KB_has_a CHECK (answer_ar IS NOT NULL OR answer_en IS NOT NULL),
    CONSTRAINT CK_KB_ver CHECK (is_verified = 0 OR (verified_by IS NOT NULL AND verified_at IS NOT NULL))
);
GO

/* ---------- Verification audit log ---------- */
CREATE TABLE dbo.VerificationLog (
    log_id       INT IDENTITY(1,1) CONSTRAINT PK_VerLog PRIMARY KEY,
    table_name   SYSNAME       NOT NULL,
    record_id    INT           NOT NULL,
    action       NVARCHAR(20)  NOT NULL,
    performed_by NVARCHAR(100) NOT NULL,
    performed_at DATETIME2(0)  NOT NULL CONSTRAINT DF_VerLog_at DEFAULT SYSUTCDATETIME()
);
GO

/* ---------- Triggers: any edit un-verifies the record until re-approved ---------- */
CREATE OR ALTER TRIGGER dbo.trg_Buildings_Unverify ON dbo.Buildings AFTER UPDATE AS
BEGIN SET NOCOUNT ON;
  IF TRIGGER_NESTLEVEL() > 1 OR UPDATE(is_verified) RETURN;
  UPDATE t SET is_verified=0, verified_by=NULL, verified_at=NULL, updated_at=SYSUTCDATETIME()
  FROM dbo.Buildings t JOIN inserted i ON i.building_id=t.building_id;
END;
GO
CREATE OR ALTER TRIGGER dbo.trg_Locations_Unverify ON dbo.Locations AFTER UPDATE AS
BEGIN SET NOCOUNT ON;
  IF TRIGGER_NESTLEVEL() > 1 OR UPDATE(is_verified) RETURN;
  UPDATE t SET is_verified=0, verified_by=NULL, verified_at=NULL, updated_at=SYSUTCDATETIME()
  FROM dbo.Locations t JOIN inserted i ON i.location_id=t.location_id;
END;
GO
CREATE OR ALTER TRIGGER dbo.trg_Departments_Unverify ON dbo.Departments AFTER UPDATE AS
BEGIN SET NOCOUNT ON;
  IF TRIGGER_NESTLEVEL() > 1 OR UPDATE(is_verified) RETURN;
  UPDATE t SET is_verified=0, verified_by=NULL, verified_at=NULL, updated_at=SYSUTCDATETIME()
  FROM dbo.Departments t JOIN inserted i ON i.department_id=t.department_id;
END;
GO
CREATE OR ALTER TRIGGER dbo.trg_Offices_Unverify ON dbo.Offices AFTER UPDATE AS
BEGIN SET NOCOUNT ON;
  IF TRIGGER_NESTLEVEL() > 1 OR UPDATE(is_verified) RETURN;
  UPDATE t SET is_verified=0, verified_by=NULL, verified_at=NULL, updated_at=SYSUTCDATETIME()
  FROM dbo.Offices t JOIN inserted i ON i.office_id=t.office_id;
END;
GO
CREATE OR ALTER TRIGGER dbo.trg_Services_Unverify ON dbo.Services AFTER UPDATE AS
BEGIN SET NOCOUNT ON;
  IF TRIGGER_NESTLEVEL() > 1 OR UPDATE(is_verified) RETURN;
  UPDATE t SET is_verified=0, verified_by=NULL, verified_at=NULL, updated_at=SYSUTCDATETIME()
  FROM dbo.Services t JOIN inserted i ON i.service_id=t.service_id;
END;
GO
CREATE OR ALTER TRIGGER dbo.trg_KB_Unverify ON dbo.KnowledgeBase AFTER UPDATE AS
BEGIN SET NOCOUNT ON;
  IF TRIGGER_NESTLEVEL() > 1 OR UPDATE(is_verified) RETURN;
  UPDATE t SET is_verified=0, verified_by=NULL, verified_at=NULL, updated_at=SYSUTCDATETIME()
  FROM dbo.KnowledgeBase t JOIN inserted i ON i.kb_id=t.kb_id;
END;
GO
