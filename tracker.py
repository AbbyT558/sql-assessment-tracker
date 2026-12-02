"""
Assessment Tracker — a small command-line app on top of the SQLite database.

Only uses the Python standard library.

    python tracker.py init                 # create tracker.db from schema.sql + seed.sql
    python tracker.py list                 # everything, like the Notion table
    python tracker.py list --course "CS 240" --todo
    python tracker.py upcoming --days 14   # what's due soon
    python tracker.py add "A6" "CS 240" Assignment 2026-12-20 --weight 5
    python tracker.py done 11 --grade 91   # mark id 11 Done with a grade
    python tracker.py start 12             # mark id 12 In progress
    python tracker.py grades               # weighted average per course
    python tracker.py sql "SELECT * FROM courses"   # run any query
"""

import argparse
import sqlite3
import sys
from pathlib import Path

HERE = Path(__file__).parent
DB_PATH = HERE / "tracker.db"


# ---------------------------------------------------------------- helpers

def connect():
    if not DB_PATH.exists():
        sys.exit("No database yet. Run:  python tracker.py init")
    conn = sqlite3.connect(DB_PATH)
    conn.execute("PRAGMA foreign_keys = ON")
    return conn


def print_table(cursor):
    """Print query results as a simple aligned table."""
    rows = cursor.fetchall()
    headers = [col[0] for col in cursor.description]
    if not rows:
        print("(no rows)")
        return
    text = [["" if v is None else str(v) for v in row] for row in rows]
    widths = [max(len(h), *(len(r[i]) for r in text)) for i, h in enumerate(headers)]
    line = "  ".join(h.ljust(w) for h, w in zip(headers, widths))
    print(line)
    print("-" * len(line))
    for r in text:
        print("  ".join(v.ljust(w) for v, w in zip(r, widths)))
    print(f"\n{len(rows)} row(s)")


def lookup_id(conn, table, id_col, name_col, value):
    """Turn a readable name ('CS 240', 'Quiz', 'Done') into its ID, or exit with the valid options."""
    row = conn.execute(
        f"SELECT {id_col} FROM {table} WHERE {name_col} = ? COLLATE NOCASE", (value,)
    ).fetchone()
    if row is None:
        options = [r[0] for r in conn.execute(f"SELECT {name_col} FROM {table}")]
        sys.exit(f"Unknown value '{value}'. Options: {', '.join(options)}")
    return row[0]


def set_status(conn, assessment_id, status_name, grade=None):
    status_id = lookup_id(conn, "statuses", "status_id", "name", status_name)
    # The ? placeholders keep user input out of the SQL text (prevents SQL injection)
    cur = conn.execute(
        "UPDATE assessments SET status_id = ?, grade = COALESCE(?, grade) WHERE assessment_id = ?",
        (status_id, grade, assessment_id),
    )
    conn.commit()
    if cur.rowcount == 0:
        sys.exit(f"No assessment with id {assessment_id}")
    print(f"Assessment {assessment_id} -> {status_name}" + (f" (grade {grade})" if grade is not None else ""))


# ---------------------------------------------------------------- commands

def cmd_init(args):
    if DB_PATH.exists() and not args.force:
        sys.exit("tracker.db already exists. Use  init --force  to rebuild it (this erases your data).")
    conn = sqlite3.connect(DB_PATH)
    conn.executescript((HERE / "schema.sql").read_text())
    if not args.empty:
        conn.executescript((HERE / "seed.sql").read_text())
    conn.commit()
    n = conn.execute("SELECT COUNT(*) FROM assessments").fetchone()[0]
    print(f"Created {DB_PATH.name} with {n} assessments.")


def cmd_list(args):
    conn = connect()
    sql = "SELECT id, course, name, type, weight, due_date, status, grade FROM tracker_view WHERE 1=1"
    params = []
    if args.course:
        sql += " AND course = ? COLLATE NOCASE"
        params.append(args.course)
    if args.todo:
        sql += " AND status_group <> 'Complete'"
    sql += " ORDER BY course, due_date" if args.group else " ORDER BY due_date"
    print_table(conn.execute(sql, params))


def cmd_upcoming(args):
    conn = connect()
    print_table(conn.execute(
        """
        SELECT id, course, name, type, weight, due_date, status,
               CAST(julianday(due_date) - julianday(date('now', 'localtime')) AS INTEGER) AS days_left
        FROM tracker_view
        WHERE status_group <> 'Complete'
          AND due_date <= date('now', 'localtime', ?)
        ORDER BY due_date
        """,
        (f"+{args.days} days",),
    ))


def cmd_add(args):
    conn = connect()
    course_id = lookup_id(conn, "courses", "course_id", "code", args.course)
    type_id = lookup_id(conn, "assessment_types", "type_id", "name", args.type)
    cur = conn.execute(
        "INSERT INTO assessments (course_id, type_id, name, weight, due_date) VALUES (?, ?, ?, ?, ?)",
        (course_id, type_id, args.name, args.weight, args.due_date),
    )
    conn.commit()
    print(f"Added '{args.name}' with id {cur.lastrowid}")


def cmd_done(args):
    set_status(connect(), args.id, "Done", args.grade)


def cmd_start(args):
    set_status(connect(), args.id, "In progress")


def cmd_grades(args):
    conn = connect()
    print_table(conn.execute(
        """
        SELECT course,
               ROUND(SUM(grade * weight) / SUM(weight), 1) AS current_avg,
               SUM(weight)                                 AS weight_graded
        FROM tracker_view
        WHERE grade IS NOT NULL AND weight IS NOT NULL
        GROUP BY course
        ORDER BY current_avg DESC
        """
    ))


def cmd_sql(args):
    conn = connect()
    cur = conn.execute(args.query)
    if cur.description:          # it was a SELECT
        print_table(cur)
    else:
        conn.commit()
        print(f"{cur.rowcount} row(s) affected")


# ---------------------------------------------------------------- CLI

def main():
    p = argparse.ArgumentParser(description="SQL assessment tracker")
    sub = p.add_subparsers(dest="command", required=True)

    s = sub.add_parser("init", help="create the database")
    s.add_argument("--force", action="store_true", help="overwrite an existing tracker.db")
    s.add_argument("--empty", action="store_true", help="skip the sample data")
    s.set_defaults(func=cmd_init)

    s = sub.add_parser("list", help="show assessments")
    s.add_argument("--course", help='e.g. "CS 240"')
    s.add_argument("--todo", action="store_true", help="hide finished items")
    s.add_argument("--group", action="store_true", help="group by course")
    s.set_defaults(func=cmd_list)

    s = sub.add_parser("upcoming", help="unfinished items due soon (and overdue ones)")
    s.add_argument("--days", type=int, default=7)
    s.set_defaults(func=cmd_upcoming)

    s = sub.add_parser("add", help="add an assessment")
    s.add_argument("name")
    s.add_argument("course", help='e.g. "CS 240"')
    s.add_argument("type", help="Quiz, Assignment, Exam, Tutorial or Other")
    s.add_argument("due_date", help="YYYY-MM-DD")
    s.add_argument("--weight", type=float)
    s.set_defaults(func=cmd_add)

    s = sub.add_parser("done", help="mark an assessment Done")
    s.add_argument("id", type=int)
    s.add_argument("--grade", type=float)
    s.set_defaults(func=cmd_done)

    s = sub.add_parser("start", help="mark an assessment In progress")
    s.add_argument("id", type=int)
    s.set_defaults(func=cmd_start)

    s = sub.add_parser("grades", help="weighted average per course")
    s.set_defaults(func=cmd_grades)

    s = sub.add_parser("sql", help="run any SQL query")
    s.add_argument("query")
    s.set_defaults(func=cmd_sql)

    args = p.parse_args()
    args.func(args)


if __name__ == "__main__":
    main()
