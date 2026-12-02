-- =============================================================
-- Assessment Tracker — sample data
-- Run AFTER schema.sql:  sqlite3 tracker.db < seed.sql
--
-- The rows visible in the Notion screenshots are copied in.
-- Other dates, weights and ALL grades are made-up placeholders —
-- replace them with your real ones.
-- =============================================================

PRAGMA foreign_keys = ON;

INSERT INTO courses (code, title, term) VALUES
    ('CS 240',   'Data Structures & Data Mgmt',                'Fall 2026'),
    ('STAT 331', 'Applied Linear Models',                      'Fall 2026'),
    ('CS 251',   'Computer Organization & Design',             'Fall 2026'),
    ('STAT 341', 'Computational Statistics & Data Analysis',   'Fall 2026');

INSERT INTO assessment_types (name) VALUES
    ('Quiz'), ('Assignment'), ('Exam'), ('Tutorial'), ('Other');

-- status_id 1 = Not started (the column default)
INSERT INTO statuses (name, status_group) VALUES
    ('Not started', 'To-do'),
    ('In progress', 'In progress'),
    ('Done',        'Complete');

-- -------------------------------------------------------------
-- Instead of typing IDs by hand (course_id = 3?), this INSERT
-- writes readable names and JOINs them to the lookup tables
-- to find the right IDs. SQLite names VALUES columns column1..7.
--   column1 = course code   column2 = type    column3 = status
--   column4 = name          column5 = weight  column6 = due date
--   column7 = grade
-- -------------------------------------------------------------

INSERT INTO assessments (course_id, type_id, status_id, name, weight, due_date, grade)
SELECT c.course_id, t.type_id, s.status_id, v.column4, v.column5, v.column6, v.column7
FROM (VALUES
    -- CS 240 (12 items, like the Notion group count)
    ('CS 240',   'Assignment', 'Done',        'Academic Integrity Declaration 1', NULL, '2026-09-14', NULL),
    ('CS 240',   'Assignment', 'Done',        'A0',                               NULL, '2026-09-14', NULL),
    ('CS 240',   'Assignment', 'Done',        'A1 Written',                       5,    '2026-09-21', 86),
    ('CS 240',   'Assignment', 'Done',        'Programming Question 1',           3,    '2026-09-28', 90),
    ('CS 240',   'Assignment', 'Done',        'A2 Written',                       5,    '2026-10-05', 78),
    ('CS 240',   'Assignment', 'Done',        'Academic Integrity Declaration 2', NULL, '2026-10-05', NULL),
    ('CS 240',   'Exam',       'Done',        'Midterm',                          24,   '2026-10-22', 74),
    ('CS 240',   'Assignment', 'Done',        'A3 Written',                       5,    '2026-10-26', 82),
    ('CS 240',   'Assignment', 'Done',        'A4 Written',                       5,    '2026-11-16', 88),
    ('CS 240',   'Assignment', 'Done',        'Programming Question 2',           3,    '2026-11-23', 95),
    ('CS 240',   'Assignment', 'In progress', 'A5 Written',                       5,    '2026-12-03', NULL),
    ('CS 240',   'Exam',       'Not started', 'Final Exam',                       40,   '2026-12-14', NULL),

    -- STAT 331
    ('STAT 331', 'Tutorial',   'Done',        'Tutorial 1',                       NULL, '2026-09-18', NULL),
    ('STAT 331', 'Assignment', 'Done',        'A1',                               5,    '2026-09-24', 92),
    ('STAT 331', 'Tutorial',   'Done',        'Tutorial 2',                       NULL, '2026-10-02', NULL),
    ('STAT 331', 'Assignment', 'Done',        'A2',                               5,    '2026-10-15', 85),
    ('STAT 331', 'Exam',       'Done',        'Midterm',                          25,   '2026-10-29', 79),
    ('STAT 331', 'Assignment', 'Done',        'A3',                               5,    '2026-11-12', 88),
    ('STAT 331', 'Assignment', 'In progress', 'A4',                               5,    '2026-12-04', NULL),
    ('STAT 331', 'Exam',       'Not started', 'Final Exam',                       55,   '2026-12-16', NULL),

    -- CS 251
    ('CS 251',   'Assignment', 'Done',        'A1',                               4,    '2026-09-30', 91),
    ('CS 251',   'Quiz',       'Done',        'Quiz 1',                           2,    '2026-10-09', 100),
    ('CS 251',   'Assignment', 'Done',        'A2',                               4,    '2026-10-21', 84),
    ('CS 251',   'Exam',       'Done',        'Midterm',                          30,   '2026-11-04', 71),
    ('CS 251',   'Assignment', 'Done',        'A3',                               4,    '2026-11-25', 89),
    ('CS 251',   'Assignment', 'Not started', 'A4',                               6,    '2026-12-07', NULL),
    ('CS 251',   'Exam',       'Not started', 'Final Exam',                       50,   '2026-12-12', NULL),

    -- STAT 341
    ('STAT 341', 'Assignment', 'Done',        'A1 (completion grade)',            4,    '2026-10-02', 100),
    ('STAT 341', 'Assignment', 'Done',        'A2',                               4,    '2026-10-30', 90),
    ('STAT 341', 'Quiz',       'Done',        'Quiz 1',                           5,    '2026-11-06', 80),
    ('STAT 341', 'Assignment', 'Not started', 'A3',                               7,    '2026-11-27', NULL),
    ('STAT 341', 'Other',      'In progress', 'Project',                          20,   '2026-12-05', NULL),
    ('STAT 341', 'Exam',       'Not started', 'Final Exam',                       60,   '2026-12-19', NULL)
) AS v
JOIN courses          c ON c.code = v.column1
JOIN assessment_types t ON t.name = v.column2
JOIN statuses         s ON s.name = v.column3;
