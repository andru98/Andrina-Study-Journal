-- =====================================================================
-- LeetCode 1280: Students and Examinations
-- =====================================================================
-- Problem: tables Students(student_id, student_name), Subjects(subject_name)
-- and Examinations(student_id, subject_name). Examinations has one row per
-- exam a student attended, so the same student and subject can repeat.
-- For EVERY student and EVERY subject, report how many times the student
-- attended that subject's exam, including 0. Order by student_id, then
-- subject_name.
--
-- Dialect: standard SQL. Tested on DuckDB, written to run on PostgreSQL,
-- MySQL 8+, SQL Server and Snowflake too.
--
-- Pattern: "include the zeros" = first build every combination you want to
-- report (CROSS JOIN), then LEFT JOIN the facts onto it and count.
-- =====================================================================

CREATE TABLE students (student_id INT, student_name VARCHAR);
CREATE TABLE subjects (subject_name VARCHAR);
CREATE TABLE examinations (student_id INT, subject_name VARCHAR);

INSERT INTO students VALUES
    (1, 'Alice'),
    (2, 'Bob'),
    (13, 'John'),
    (6, 'Alex');       -- Alex never attended any exam

INSERT INTO subjects VALUES
    ('Math'),
    ('Physics'),
    ('Programming');

INSERT INTO examinations VALUES
    (1, 'Math'),
    (1, 'Physics'),
    (1, 'Programming'),
    (2, 'Programming'),
    (1, 'Physics'),
    (1, 'Math'),
    (13, 'Math'),
    (13, 'Programming'),
    (13, 'Physics'),
    (2, 'Math'),
    (1, 'Math');

-- Expected result for every version below (12 rows, 4 students x 3 subjects):
--   1  Alice  Math 3 | Physics 2 | Programming 1
--   2  Bob    Math 1 | Physics 0 | Programming 1
--   6  Alex   Math 0 | Physics 0 | Programming 0
--   13 John   Math 1 | Physics 1 | Programming 1


-- ---------------------------------------------------------------------
-- My first attempt (wrong, kept as a comment so I remember why)
-- ---------------------------------------------------------------------
--   select s.student_id, s.student_name, e.subject_name, count(*) as attended_exams
--   from students s
--   left join examinations e on s.student_id = e.student_id
--   group by s.student_id, s.student_name, e.subject_name
--
-- Three mistakes:
--   1. It never uses the Subjects table. The subject only comes from
--      Examinations, so a subject a student never took has no row at all
--      (Bob has no Physics row).
--   2. A student with no exams (Alex) gets one row with subject_name NULL,
--      because the LEFT JOIN keeps Alex with NULLs on the right side.
--   3. COUNT(*) counts rows, and that NULL-filled row is still a row, so
--      Alex shows 1 instead of 0. COUNT(column) skips NULLs.
--   Also missing: the ORDER BY the problem asks for.


-- ---------------------------------------------------------------------
-- Version 1: CROSS JOIN, then LEFT JOIN, then COUNT(column)
-- ---------------------------------------------------------------------
-- Step 1: students CROSS JOIN subjects gives every (student, subject) pair.
-- Step 2: LEFT JOIN examinations on BOTH columns, so only exams for that
--         exact student and subject match.
-- Step 3: COUNT(e.subject_name) counts only matched rows, so a pair with
--         no exams gives 0.
SELECT
    s.student_id,
    s.student_name,
    sub.subject_name,
    COUNT(e.subject_name) AS attended_exams
FROM students s
CROSS JOIN subjects sub
LEFT JOIN examinations e
       ON e.student_id = s.student_id
      AND e.subject_name = sub.subject_name
GROUP BY s.student_id, s.student_name, sub.subject_name
ORDER BY s.student_id, sub.subject_name;


-- ---------------------------------------------------------------------
-- Version 2: count exams first, then attach the counts
-- ---------------------------------------------------------------------
-- Same answer, but the big Examinations table is collapsed to one row per
-- (student, subject) before it is joined. That is cheaper when exams has
-- millions of rows. A missing pair comes back as NULL, so COALESCE makes it 0.
WITH exam_counts AS (
    SELECT student_id, subject_name, COUNT(*) AS cnt
    FROM examinations
    GROUP BY student_id, subject_name
)
SELECT
    s.student_id,
    s.student_name,
    sub.subject_name,
    COALESCE(c.cnt, 0) AS attended_exams
FROM students s
CROSS JOIN subjects sub
LEFT JOIN exam_counts c
       ON c.student_id = s.student_id
      AND c.subject_name = sub.subject_name
ORDER BY s.student_id, sub.subject_name;


-- ---------------------------------------------------------------------
-- Version 3: scalar subquery per (student, subject) pair
-- ---------------------------------------------------------------------
-- Reads the most like the problem statement: for each pair, count the
-- matching exams. No GROUP BY needed. COUNT over zero rows is 0, not NULL.
-- It re-scans examinations once per pair, so I would not use it on a big
-- table, but it is easy to explain.
SELECT
    s.student_id,
    s.student_name,
    sub.subject_name,
    (SELECT COUNT(*)
     FROM examinations e
     WHERE e.student_id = s.student_id
       AND e.subject_name = sub.subject_name) AS attended_exams
FROM students s
CROSS JOIN subjects sub
ORDER BY s.student_id, sub.subject_name;


-- ---------------------------------------------------------------------
-- Interview notes
-- ---------------------------------------------------------------------
-- * Whenever the answer needs rows for things that may have no activity
--   (zero counts), the pairs have to exist before you count. A plain
--   LEFT JOIN can only keep what the left side already has.
-- * COUNT(*) vs COUNT(column): COUNT(*) counts rows, COUNT(column) counts
--   non-NULL values. After a LEFT JOIN, use the right table's column.
-- * Join on both keys. Joining only on student_id would match every exam of
--   that student against every subject and inflate the counts.
-- * The result has students x subjects rows, so CROSS JOIN is fine here
--   because both tables are small.
