# SQL Assessment Tracker

A SQLite version of my Notion assessment tracker. It tracks assignments, quizzes and exams across courses, with weights, due dates, statuses and grades.

## Files

| File | What it is |
|---|---|
| `schema.sql` | Tables, constraints, an index and a view |
| `seed.sql` | Sample data for four Fall 2026 courses |
| `queries.sql` | 25 practice queries, from basic SELECT to window functions |
| `tracker.py` | Command-line app (Python standard library only) |

## Schema

```
courses ──┐
          ├──< assessments >── statuses
assessment_types ┘
```

`assessments` holds one row per item, and the other three are lookup tables (the Notion dropdowns).

## Run it

```bash
python tracker.py init                 # builds tracker.db
python tracker.py list --group         # the "Grouped by Course" view
python tracker.py upcoming --days 7
python tracker.py done 11 --grade 91
python tracker.py grades
```

To run the practice queries, use `sqlite3 -header -column tracker.db < queries.sql`, or open `tracker.db` in DB Browser for SQLite.

## Ideas to extend it

- Add a `terms` table so courses from past semesters stay separate
- Add a `tags` table with a many-to-many link table (e.g. "group work", "online")
- Load query results into pandas and plot grade trends per course
- Add a `study_sessions` table and track hours spent per assessment
