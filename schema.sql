-- =============================================================
-- Assessment Tracker — schema
-- A SQL version of the Notion "Assignments, Quizzes & Exams" table.
-- Run with:  sqlite3 tracker.db < schema.sql
-- =============================================================

PRAGMA foreign_keys = ON;   -- SQLite only enforces foreign keys when this is on

-- Drop in reverse dependency order so the script can be re-run safely
DROP VIEW  IF EXISTS tracker_view;
DROP TABLE IF EXISTS assessments;
DROP TABLE IF EXISTS statuses;
DROP TABLE IF EXISTS assessment_types;
DROP TABLE IF EXISTS courses;

-- -------------------------------------------------------------
-- Lookup tables
-- In Notion, "Course", "Type" and "Status" are dropdowns.
-- In SQL, a dropdown becomes its own small table, and the main
-- table stores a reference (foreign key) to one of its rows.
-- -------------------------------------------------------------

CREATE TABLE courses (
    course_id INTEGER PRIMARY KEY,          -- auto-increments in SQLite
    code      TEXT NOT NULL UNIQUE,         -- 'CS 240'
    title     TEXT NOT NULL,                -- 'Data Structures & Data Mgmt'
    term      TEXT                          -- 'Fall 2026'
);

CREATE TABLE assessment_types (
    type_id INTEGER PRIMARY KEY,
    name    TEXT NOT NULL UNIQUE            -- Quiz, Assignment, Exam, Tutorial, Other
);

CREATE TABLE statuses (
    status_id    INTEGER PRIMARY KEY,
    name         TEXT NOT NULL UNIQUE,      -- Not started, In progress, Done
    status_group TEXT NOT NULL              -- Notion's groups: To-do / In progress / Complete
        CHECK (status_group IN ('To-do', 'In progress', 'Complete'))
);

-- -------------------------------------------------------------
-- Main table: one row per assessment
-- -------------------------------------------------------------

CREATE TABLE assessments (
    assessment_id INTEGER PRIMARY KEY,
    course_id     INTEGER NOT NULL REFERENCES courses(course_id),
    type_id       INTEGER NOT NULL REFERENCES assessment_types(type_id),
    status_id     INTEGER NOT NULL DEFAULT 1 REFERENCES statuses(status_id),
    name          TEXT    NOT NULL,
    weight        REAL    CHECK (weight IS NULL OR weight BETWEEN 0 AND 100),  -- % of final grade
    due_date      TEXT    NOT NULL,         -- ISO format 'YYYY-MM-DD' so text sorting = date sorting
    grade         REAL    CHECK (grade  IS NULL OR grade  BETWEEN 0 AND 100),  -- your mark, in %
    notes         TEXT
);

-- An index makes "what's due soon?" queries fast once the table gets big
CREATE INDEX idx_assessments_due_date ON assessments(due_date);

-- -------------------------------------------------------------
-- A view is a saved query you can SELECT from like a table.
-- This one rebuilds the Notion table with readable names.
-- -------------------------------------------------------------

CREATE VIEW tracker_view AS
SELECT
    a.assessment_id          AS id,
    a.name                   AS name,
    a.weight                 AS weight,
    t.name                   AS type,
    a.due_date               AS due_date,
    s.name                   AS status,
    s.status_group           AS status_group,
    c.code                   AS course,
    c.code || ' - ' || c.title AS course_full,
    a.grade                  AS grade
FROM assessments a
JOIN courses          c ON c.course_id = a.course_id
JOIN assessment_types t ON t.type_id   = a.type_id
JOIN statuses         s ON s.status_id = a.status_id;
