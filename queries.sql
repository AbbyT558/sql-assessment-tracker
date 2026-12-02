-- =============================================================
-- Assessment Tracker — practice queries, easiest to hardest
-- Run one at a time in DB Browser for SQLite, or all at once:
--     sqlite3 -header -column tracker.db < queries.sql
--
-- Tip: before reading each answer, try writing the query yourself
-- from the comment alone.
-- =============================================================


-- =============================================================
-- LEVEL 1 — SELECT, WHERE, ORDER BY
-- =============================================================

-- 1. Show every row of the main table (IDs only, not names yet)
SELECT * FROM assessments;

-- 2. Every assessment's name and due date, soonest first
SELECT name, due_date
FROM assessments
ORDER BY due_date;

-- 3. The big-ticket items: anything worth 20% or more
SELECT name, weight, due_date
FROM assessments
WHERE weight >= 20
ORDER BY weight DESC;

-- 4. Anything with "Exam" in the name (LIKE does pattern matching; % = any text)
SELECT name, due_date
FROM assessments
WHERE name LIKE '%Exam%';

-- 5. Items with no weight set (NULL needs IS NULL, not = NULL)
SELECT name, due_date
FROM assessments
WHERE weight IS NULL;


-- =============================================================
-- LEVEL 2 — JOINs (getting names back from the lookup tables)
-- =============================================================

-- 6. Rebuild the Notion "Table" view: names instead of IDs
SELECT a.name, a.weight, t.name AS type, a.due_date, s.name AS status,
       c.code || ' - ' || c.title AS course
FROM assessments a
JOIN courses          c ON c.course_id = a.course_id
JOIN assessment_types t ON t.type_id   = a.type_id
JOIN statuses         s ON s.status_id = a.status_id
ORDER BY a.due_date;

-- 7. Same thing, using the saved view from schema.sql (much shorter!)
SELECT name, weight, type, due_date, status, course_full
FROM tracker_view
ORDER BY due_date;

-- 8. Your to-do list: everything that isn't finished yet
SELECT course, name, type, due_date, status
FROM tracker_view
WHERE status_group <> 'Complete'
ORDER BY due_date;

-- 9. The Notion "Grouped by Course" view: sort by course, then by date
SELECT course, name, type, due_date, status
FROM tracker_view
ORDER BY course, due_date;


-- =============================================================
-- LEVEL 3 — GROUP BY and aggregate functions
-- =============================================================

-- 10. How many assessments per course (the "12" badge next to each Notion group)
SELECT course, COUNT(*) AS num_assessments
FROM tracker_view
GROUP BY course
ORDER BY num_assessments DESC;

-- 11. Count by course AND status
SELECT course, status, COUNT(*) AS n
FROM tracker_view
GROUP BY course, status
ORDER BY course, status;

-- 12. Total weight per course, and how much of it is already done
--     (CASE WHEN works like an if-statement inside a query)
SELECT course,
       SUM(weight)                                                    AS total_weight,
       SUM(CASE WHEN status_group = 'Complete' THEN weight ELSE 0 END) AS weight_done,
       ROUND(100.0 * SUM(CASE WHEN status_group = 'Complete' THEN weight ELSE 0 END)
             / SUM(weight), 1)                                        AS pct_of_course_done
FROM tracker_view
GROUP BY course;

-- 13. Courses with more than 1 item still to do (HAVING filters groups; WHERE filters rows)
SELECT course, COUNT(*) AS remaining
FROM tracker_view
WHERE status_group <> 'Complete'
GROUP BY course
HAVING COUNT(*) > 1;


-- =============================================================
-- LEVEL 4 — Working with dates
-- date('now', 'localtime') is today (plain date('now') is UTC, which can be a day off). julianday() turns dates into numbers you can subtract.
-- (If you run this after the sample term is over, these will come back empty —
--  add your own upcoming rows!)
-- =============================================================

-- 14. What's due in the next 7 days, with a countdown
SELECT course, name, due_date,
       CAST(julianday(due_date) - julianday(date('now', 'localtime')) AS INTEGER) AS days_left
FROM tracker_view
WHERE status_group <> 'Complete'
  AND due_date BETWEEN date('now', 'localtime') AND date('now', 'localtime', '+7 days')
ORDER BY due_date;

-- 15. Overdue: the due date has passed but it's not marked Done
SELECT course, name, due_date, status
FROM tracker_view
WHERE due_date < date('now', 'localtime')
  AND status_group <> 'Complete';

-- 16. Busiest months: how many things are due each month
SELECT strftime('%Y-%m', due_date) AS month, COUNT(*) AS items_due
FROM assessments
GROUP BY month
ORDER BY month;


-- =============================================================
-- LEVEL 5 — Grades and CTEs (WITH ... AS = a named temporary result)
-- =============================================================

-- 17. Current weighted average per course, counting only graded items
--     weighted avg = SUM(grade * weight) / SUM(weight)
SELECT course,
       ROUND(SUM(grade * weight) / SUM(weight), 1) AS current_avg,
       SUM(weight)                                 AS weight_graded
FROM tracker_view
WHERE grade IS NOT NULL AND weight IS NOT NULL
GROUP BY course;

-- 18. "What do I need on the rest to finish with 80%?"
--     needed = (target * total_weight - points_earned) / remaining_weight
WITH per_course AS (
    SELECT course,
           SUM(weight)                                                AS total_weight,
           SUM(CASE WHEN grade IS NOT NULL THEN grade * weight END)   AS points_earned,
           SUM(CASE WHEN grade IS NULL     THEN weight ELSE 0 END)    AS remaining_weight
    FROM tracker_view
    WHERE weight IS NOT NULL
    GROUP BY course
)
SELECT course,
       remaining_weight,
       ROUND((80 * total_weight - points_earned) / remaining_weight, 1) AS avg_needed_for_80
FROM per_course
WHERE remaining_weight > 0
ORDER BY avg_needed_for_80 DESC;

-- 19. Best and worst graded item in each course
SELECT course,
       MAX(grade) AS best,
       MIN(grade) AS worst,
       ROUND(AVG(grade), 1) AS simple_avg   -- unweighted, compare with query 17
FROM tracker_view
WHERE grade IS NOT NULL
GROUP BY course;


-- =============================================================
-- LEVEL 6 — Window functions (calculations across related rows)
-- =============================================================

-- 20. Running total of weight completed through the term, per course
SELECT course, name, due_date, weight,
       SUM(weight) OVER (PARTITION BY course ORDER BY due_date
                         ROWS UNBOUNDED PRECEDING) AS cumulative_weight
FROM tracker_view
WHERE weight IS NOT NULL
ORDER BY course, due_date;

-- 21. The single next thing due in each course
WITH ranked AS (
    SELECT course, name, due_date,
           ROW_NUMBER() OVER (PARTITION BY course ORDER BY due_date) AS rn
    FROM tracker_view
    WHERE status_group <> 'Complete'
)
SELECT course, name, due_date
FROM ranked
WHERE rn = 1
ORDER BY due_date;

-- 22. Did each grade go up or down vs. your previous grade in that course? (LAG)
SELECT course, name, due_date, grade,
       LAG(grade) OVER (PARTITION BY course ORDER BY due_date) AS previous_grade,
       grade - LAG(grade) OVER (PARTITION BY course ORDER BY due_date) AS change
FROM tracker_view
WHERE grade IS NOT NULL
ORDER BY course, due_date;


-- =============================================================
-- LEVEL 7 — Changing data (INSERT / UPDATE / DELETE)
-- Wrapped in a transaction and ROLLBACK'd so running this file
-- doesn't change your data. Change ROLLBACK to COMMIT to keep it.
-- =============================================================

BEGIN TRANSACTION;

-- 23. Add a new assessment (looking up the IDs by name)
INSERT INTO assessments (course_id, type_id, status_id, name, weight, due_date)
VALUES (
    (SELECT course_id FROM courses          WHERE code = 'CS 240'),
    (SELECT type_id   FROM assessment_types WHERE name = 'Quiz'),
    (SELECT status_id FROM statuses         WHERE name = 'Not started'),
    'Practice Quiz', 0, '2026-12-10'
);

-- 24. Mark CS 240's A5 Written as Done with a grade of 91
UPDATE assessments
SET status_id = (SELECT status_id FROM statuses WHERE name = 'Done'),
    grade     = 91
WHERE name = 'A5 Written'
  AND course_id = (SELECT course_id FROM courses WHERE code = 'CS 240');

-- 25. Delete the practice quiz again
DELETE FROM assessments WHERE name = 'Practice Quiz';

-- Check the changes before they're undone
SELECT course, name, status, grade FROM tracker_view WHERE course = 'CS 240' ORDER BY due_date DESC LIMIT 3;

ROLLBACK;
