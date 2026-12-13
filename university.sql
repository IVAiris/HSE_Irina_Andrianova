-- ===== 01_schema.sql =====
-- 01_schema.sql
-- Схема учебной базы: 8 таблиц, ключи, ограничения и индексы.

CREATE TABLE study_groups (
    group_id       integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    course_no      smallint NOT NULL
                   CHECK (course_no BETWEEN 1 AND 5),
    group_no       smallint NOT NULL
                   CHECK (group_no BETWEEN 1 AND 99),
    admission_year smallint NOT NULL
                   DEFAULT (extract(year FROM CURRENT_DATE)::smallint)
                   CHECK (admission_year BETWEEN 2000 AND 2099),
    group_code     varchar(6) GENERATED ALWAYS AS (
                       course_no::text
                       || lpad(group_no::text, 2, '0')
                       || '-'
                       || right(admission_year::text, 2)
                   ) STORED,
    UNIQUE (group_code)
);

CREATE TABLE students (
    student_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name  text NOT NULL
               CHECK (length(btrim(full_name)) >= 2),
    birth_date date NOT NULL,
    email      varchar(60) NOT NULL
               CHECK (email ~ '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$'),
               CHECK (email = lower(email)),
    group_id   integer NOT NULL
               REFERENCES study_groups(group_id)
               ON DELETE RESTRICT
);

CREATE TABLE teachers (
    teacher_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name  text NOT NULL
               CHECK (length(btrim(full_name)) >= 2),
    birth_date date NOT NULL,
    email      varchar(60) NOT NULL
               CHECK (email ~ '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$'),
               CHECK (email = lower(email)),
    phone      varchar(20)
               CHECK (phone IS NULL OR length(btrim(phone)) BETWEEN 5 AND 20)
);

CREATE TABLE subject_areas (
    area_code varchar(20) PRIMARY KEY
              CHECK (length(btrim(area_code)) > 0),
    area_name text NOT NULL UNIQUE
              CHECK (length(btrim(area_name)) > 0)
);

CREATE TABLE subjects (
    subject_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name       text NOT NULL
               CHECK (length(btrim(name)) > 0),
    area_code  varchar(20) NOT NULL
               REFERENCES subject_areas(area_code)
               ON DELETE RESTRICT,
    is_active  boolean NOT NULL DEFAULT true
);

CREATE UNIQUE INDEX subjects_name_uq
    ON subjects (lower(name));

CREATE TABLE course_offerings (
    course_id     integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    subject_id    integer NOT NULL
                  REFERENCES subjects(subject_id)
                  ON DELETE RESTRICT,
    teacher_id    integer NOT NULL
                  REFERENCES teachers(teacher_id)
                  ON DELETE RESTRICT,
    academic_year smallint NOT NULL
                  CHECK (academic_year BETWEEN 2000 AND 2099),
    semester      smallint NOT NULL
                  CHECK (semester IN (1, 2)),
    UNIQUE (subject_id, teacher_id, academic_year, semester)
);

CREATE TABLE enrollments (
    course_id  integer NOT NULL
               REFERENCES course_offerings(course_id)
               ON DELETE RESTRICT,
    student_id integer NOT NULL
               REFERENCES students(student_id)
               ON DELETE RESTRICT,
    PRIMARY KEY (course_id, student_id)
);

CREATE INDEX enrollments_student_idx
    ON enrollments (student_id);

CREATE TABLE grades (
    course_id    integer NOT NULL,
    student_id   integer NOT NULL,
    teacher_id   integer NOT NULL
                 REFERENCES teachers(teacher_id)
                 ON DELETE RESTRICT,
    grade_date   date NOT NULL,
    control_type varchar(10) NOT NULL
                 CHECK (control_type IN ('exam', 'test', 'homework')),
    score        smallint NOT NULL
                 CHECK (score BETWEEN 1 AND 5),
    PRIMARY KEY (course_id, student_id, grade_date, control_type),
    FOREIGN KEY (course_id, student_id)
        REFERENCES enrollments(course_id, student_id)
        ON DELETE RESTRICT
);

CREATE INDEX grades_student_idx
    ON grades (student_id);

-- ===== 02_seed.sql =====
-- 02_seed.sql
-- Детерминированная фикстура: без random(); group_id 1–3 предполагают чистое создание схемы.

INSERT INTO subject_areas (area_code, area_name) VALUES
    ('math', 'Математические и естественно-научные'),
    ('humanities', 'Гуманитарные'),
    ('other', 'Прочие');

INSERT INTO subjects (name, area_code) VALUES
    ('math', 'math'),
    ('math_1', 'math'),
    ('discrete_math', 'math'),
    ('algos', 'math'),
    ('ml', 'math'),
    ('history', 'humanities'),
    ('philosophy', 'humanities'),
    ('physical_education', 'other');

INSERT INTO study_groups (course_no, group_no, admission_year) VALUES
    (2, 1, 2025),
    (2, 2, 2025),
    (1, 1, 2026);

INSERT INTO teachers (full_name, birth_date, email) VALUES
    ('Anton Abacov', '1980-01-15', 'abacov@example.com'),
    ('Boris Belenco', '1982-02-20', 'belenco@example.com'),
    ('Sergey Cidorov', '1978-03-25', 'cidorov@example.com'),
    ('Egor Fedorov', '1985-05-15', 'fedorov@example.com'),
    ('Dmitry Delov', '1990-04-10', 'delov@example.com');

INSERT INTO students (full_name, birth_date, email, group_id) VALUES
    ('Anna Ivanova', '2006-01-10', 'anna@example.com', 1),
    ('Bil Petrov', '2006-02-11', 'bil@example.com', 1),
    ('Cid Smirnov', '2006-03-12', 'cid@example.com', 1),
    ('Den Kuznetsov', '2006-04-13', 'den@example.com', 2),
    ('Eddy Popov', '2006-05-14', 'eddy@example.com', 2),
    ('Fil Orlov', '2006-06-15', 'fil@example.com', 2),
    ('Gen Sokolov', '2008-07-16', 'gen@example.com', 3),
    ('Hana Volkova', '2008-08-17', 'hana@example.com', 3),
    ('Ian Morozov', '2008-09-18', 'ian@example.com', 3),
    ('Kira Leonova', '2008-10-19', 'kira@example.com', 3);

INSERT INTO course_offerings (subject_id, teacher_id, academic_year, semester)
SELECT sub.subject_id, t.teacher_id, v.academic_year::smallint, v.semester::smallint
FROM (VALUES
    ('math', 'Anton Abacov', 2025, 1),
    ('history', 'Boris Belenco', 2025, 1),
    ('algos', 'Dmitry Delov', 2025, 1),
    ('physical_education', 'Sergey Cidorov', 2025, 1),
    ('math', 'Anton Abacov', 2026, 1),
    ('math_1', 'Anton Abacov', 2026, 1),
    ('discrete_math', 'Anton Abacov', 2026, 1),
    ('algos', 'Anton Abacov', 2026, 1),
    ('ml', 'Anton Abacov', 2026, 1),
    ('history', 'Boris Belenco', 2026, 1),
    ('philosophy', 'Boris Belenco', 2026, 1),
    ('ml', 'Boris Belenco', 2026, 1),
    ('physical_education', 'Sergey Cidorov', 2026, 1)
) AS v(subject_name, teacher_name, academic_year, semester)
JOIN subjects AS sub ON sub.name = v.subject_name
JOIN teachers AS t ON t.full_name = v.teacher_name;

-- 101-26: 3 строк
INSERT INTO enrollments (course_id, student_id)
SELECT co.course_id, s.student_id
FROM (VALUES
    ('101-26', 'math', 'Anton Abacov', 2026, 1),
    ('101-26', 'history', 'Boris Belenco', 2026, 1),
    ('101-26', 'physical_education', 'Sergey Cidorov', 2026, 1)
) AS v(group_code, subject_name, teacher_name, academic_year, semester)
JOIN study_groups AS sg ON sg.group_code = v.group_code
JOIN students AS s ON s.group_id = sg.group_id
JOIN subjects AS sub ON sub.name = v.subject_name
JOIN teachers AS t ON t.full_name = v.teacher_name
JOIN course_offerings AS co
  ON co.subject_id = sub.subject_id
 AND co.teacher_id = t.teacher_id
 AND co.academic_year = v.academic_year
 AND co.semester = v.semester;

-- 201-25: 9 строк
INSERT INTO enrollments (course_id, student_id)
SELECT co.course_id, s.student_id
FROM (VALUES
    ('201-25', 'math_1', 'Anton Abacov', 2026, 1),
    ('201-25', 'discrete_math', 'Anton Abacov', 2026, 1),
    ('201-25', 'algos', 'Anton Abacov', 2026, 1),
    ('201-25', 'ml', 'Anton Abacov', 2026, 1),
    ('201-25', 'philosophy', 'Boris Belenco', 2026, 1),
    ('201-25', 'math', 'Anton Abacov', 2025, 1),
    ('201-25', 'history', 'Boris Belenco', 2025, 1),
    ('201-25', 'algos', 'Dmitry Delov', 2025, 1),
    ('201-25', 'physical_education', 'Sergey Cidorov', 2025, 1)
) AS v(group_code, subject_name, teacher_name, academic_year, semester)
JOIN study_groups AS sg ON sg.group_code = v.group_code
JOIN students AS s ON s.group_id = sg.group_id
JOIN subjects AS sub ON sub.name = v.subject_name
JOIN teachers AS t ON t.full_name = v.teacher_name
JOIN course_offerings AS co
  ON co.subject_id = sub.subject_id
 AND co.teacher_id = t.teacher_id
 AND co.academic_year = v.academic_year
 AND co.semester = v.semester;

-- 202-25: 8 строк
INSERT INTO enrollments (course_id, student_id)
SELECT co.course_id, s.student_id
FROM (VALUES
    ('202-25', 'math_1', 'Anton Abacov', 2026, 1),
    ('202-25', 'discrete_math', 'Anton Abacov', 2026, 1),
    ('202-25', 'algos', 'Anton Abacov', 2026, 1),
    ('202-25', 'ml', 'Boris Belenco', 2026, 1),
    ('202-25', 'math', 'Anton Abacov', 2025, 1),
    ('202-25', 'history', 'Boris Belenco', 2025, 1),
    ('202-25', 'algos', 'Dmitry Delov', 2025, 1),
    ('202-25', 'physical_education', 'Sergey Cidorov', 2025, 1)
) AS v(group_code, subject_name, teacher_name, academic_year, semester)
JOIN study_groups AS sg ON sg.group_code = v.group_code
JOIN students AS s ON s.group_id = sg.group_id
JOIN subjects AS sub ON sub.name = v.subject_name
JOIN teachers AS t ON t.full_name = v.teacher_name
JOIN course_offerings AS co
  ON co.subject_id = sub.subject_id
 AND co.teacher_id = t.teacher_id
 AND co.academic_year = v.academic_year
 AND co.semester = v.semester;

-- ===== 02b_grades.sql =====
-- 02b_grades.sql
-- Оценки по студентам: 106 строк, 9 блоков.

-- Anna Ivanova: 16 оценок
INSERT INTO grades (course_id, student_id, teacher_id, grade_date, control_type, score)
SELECT co.course_id, s.student_id, t.teacher_id, v.grade_date::date, v.control_type, v.score
FROM (VALUES
    ('Anna Ivanova', 'math', 2025, 1, 'test', 5, '2025-02-10', 'Anton Abacov'),
    ('Anna Ivanova', 'math', 2025, 1, 'homework', 5, '2025-03-10', 'Anton Abacov'),
    ('Anna Ivanova', 'history', 2025, 1, 'test', 3, '2025-02-10', 'Boris Belenco'),
    ('Anna Ivanova', 'history', 2025, 1, 'homework', 3, '2025-03-10', 'Boris Belenco'),
    ('Anna Ivanova', 'algos', 2025, 1, 'test', 5, '2025-02-10', 'Dmitry Delov'),
    ('Anna Ivanova', 'algos', 2025, 1, 'homework', 5, '2025-03-10', 'Dmitry Delov'),
    ('Anna Ivanova', 'physical_education', 2025, 1, 'test', 4, '2025-02-10', 'Sergey Cidorov'),
    ('Anna Ivanova', 'physical_education', 2025, 1, 'homework', 4, '2025-03-10', 'Sergey Cidorov'),
    ('Anna Ivanova', 'math_1', 2026, 1, 'test', 5, '2026-02-10', 'Anton Abacov'),
    ('Anna Ivanova', 'math_1', 2026, 1, 'homework', 5, '2026-03-10', 'Anton Abacov'),
    ('Anna Ivanova', 'algos', 2026, 1, 'test', 5, '2026-02-10', 'Dmitry Delov'),
    ('Anna Ivanova', 'algos', 2026, 1, 'homework', 5, '2026-03-10', 'Dmitry Delov'),
    ('Anna Ivanova', 'ml', 2026, 1, 'test', 5, '2026-02-10', 'Anton Abacov'),
    ('Anna Ivanova', 'ml', 2026, 1, 'homework', 5, '2026-03-10', 'Anton Abacov'),
    ('Anna Ivanova', 'philosophy', 2026, 1, 'test', 2, '2026-02-10', 'Boris Belenco'),
    ('Anna Ivanova', 'philosophy', 2026, 1, 'homework', 2, '2026-03-10', 'Boris Belenco')
) AS v(student_name, subject_name, academic_year, semester, control_type, score, grade_date, grader_name)
JOIN students AS s ON s.full_name = v.student_name
JOIN enrollments AS e
  ON e.student_id = s.student_id
JOIN course_offerings AS co
  ON co.course_id = e.course_id
JOIN subjects AS sub
  ON sub.subject_id = co.subject_id
 AND sub.name = v.subject_name
JOIN teachers AS t ON t.full_name = v.grader_name
WHERE co.academic_year = v.academic_year
  AND co.semester = v.semester;

-- Bil Petrov: 16 оценок
INSERT INTO grades (course_id, student_id, teacher_id, grade_date, control_type, score)
SELECT co.course_id, s.student_id, t.teacher_id, v.grade_date::date, v.control_type, v.score
FROM (VALUES
    ('Bil Petrov', 'math', 2025, 1, 'test', 4, '2025-02-10', 'Anton Abacov'),
    ('Bil Petrov', 'math', 2025, 1, 'homework', 4, '2025-03-10', 'Anton Abacov'),
    ('Bil Petrov', 'history', 2025, 1, 'test', 2, '2025-02-10', 'Boris Belenco'),
    ('Bil Petrov', 'history', 2025, 1, 'homework', 2, '2025-03-10', 'Boris Belenco'),
    ('Bil Petrov', 'algos', 2025, 1, 'test', 4, '2025-02-10', 'Dmitry Delov'),
    ('Bil Petrov', 'algos', 2025, 1, 'homework', 4, '2025-03-10', 'Dmitry Delov'),
    ('Bil Petrov', 'physical_education', 2025, 1, 'test', 3, '2025-02-10', 'Sergey Cidorov'),
    ('Bil Petrov', 'physical_education', 2025, 1, 'homework', 3, '2025-03-10', 'Sergey Cidorov'),
    ('Bil Petrov', 'math_1', 2026, 1, 'test', 4, '2026-02-10', 'Anton Abacov'),
    ('Bil Petrov', 'math_1', 2026, 1, 'homework', 4, '2026-03-10', 'Anton Abacov'),
    ('Bil Petrov', 'algos', 2026, 1, 'test', 4, '2026-02-10', 'Anton Abacov'),
    ('Bil Petrov', 'algos', 2026, 1, 'homework', 4, '2026-03-10', 'Anton Abacov'),
    ('Bil Petrov', 'ml', 2026, 1, 'test', 4, '2026-02-10', 'Dmitry Delov'),
    ('Bil Petrov', 'ml', 2026, 1, 'homework', 4, '2026-03-10', 'Anton Abacov'),
    ('Bil Petrov', 'philosophy', 2026, 1, 'test', 2, '2026-02-10', 'Boris Belenco'),
    ('Bil Petrov', 'philosophy', 2026, 1, 'homework', 2, '2026-03-10', 'Boris Belenco')
) AS v(student_name, subject_name, academic_year, semester, control_type, score, grade_date, grader_name)
JOIN students AS s ON s.full_name = v.student_name
JOIN enrollments AS e
  ON e.student_id = s.student_id
JOIN course_offerings AS co
  ON co.course_id = e.course_id
JOIN subjects AS sub
  ON sub.subject_id = co.subject_id
 AND sub.name = v.subject_name
JOIN teachers AS t ON t.full_name = v.grader_name
WHERE co.academic_year = v.academic_year
  AND co.semester = v.semester;

-- Cid Smirnov: 16 оценок
INSERT INTO grades (course_id, student_id, teacher_id, grade_date, control_type, score)
SELECT co.course_id, s.student_id, t.teacher_id, v.grade_date::date, v.control_type, v.score
FROM (VALUES
    ('Cid Smirnov', 'math', 2025, 1, 'test', 5, '2025-02-10', 'Anton Abacov'),
    ('Cid Smirnov', 'math', 2025, 1, 'homework', 5, '2025-03-10', 'Anton Abacov'),
    ('Cid Smirnov', 'history', 2025, 1, 'test', 3, '2025-02-10', 'Boris Belenco'),
    ('Cid Smirnov', 'history', 2025, 1, 'homework', 3, '2025-03-10', 'Boris Belenco'),
    ('Cid Smirnov', 'algos', 2025, 1, 'test', 5, '2025-02-10', 'Dmitry Delov'),
    ('Cid Smirnov', 'algos', 2025, 1, 'homework', 5, '2025-03-10', 'Dmitry Delov'),
    ('Cid Smirnov', 'physical_education', 2025, 1, 'test', 4, '2025-02-10', 'Sergey Cidorov'),
    ('Cid Smirnov', 'physical_education', 2025, 1, 'homework', 4, '2025-03-10', 'Sergey Cidorov'),
    ('Cid Smirnov', 'math_1', 2026, 1, 'test', 5, '2026-02-10', 'Anton Abacov'),
    ('Cid Smirnov', 'math_1', 2026, 1, 'homework', 5, '2026-03-10', 'Anton Abacov'),
    ('Cid Smirnov', 'algos', 2026, 1, 'test', 5, '2026-02-10', 'Anton Abacov'),
    ('Cid Smirnov', 'algos', 2026, 1, 'homework', 5, '2026-03-10', 'Anton Abacov'),
    ('Cid Smirnov', 'ml', 2026, 1, 'test', 5, '2026-02-10', 'Anton Abacov'),
    ('Cid Smirnov', 'ml', 2026, 1, 'homework', 5, '2026-03-10', 'Anton Abacov'),
    ('Cid Smirnov', 'philosophy', 2026, 1, 'test', 3, '2026-02-10', 'Boris Belenco'),
    ('Cid Smirnov', 'philosophy', 2026, 1, 'homework', 3, '2026-03-10', 'Boris Belenco')
) AS v(student_name, subject_name, academic_year, semester, control_type, score, grade_date, grader_name)
JOIN students AS s ON s.full_name = v.student_name
JOIN enrollments AS e
  ON e.student_id = s.student_id
JOIN course_offerings AS co
  ON co.course_id = e.course_id
JOIN subjects AS sub
  ON sub.subject_id = co.subject_id
 AND sub.name = v.subject_name
JOIN teachers AS t ON t.full_name = v.grader_name
WHERE co.academic_year = v.academic_year
  AND co.semester = v.semester;

-- Den Kuznetsov: 12 оценок
INSERT INTO grades (course_id, student_id, teacher_id, grade_date, control_type, score)
SELECT co.course_id, s.student_id, t.teacher_id, v.grade_date::date, v.control_type, v.score
FROM (VALUES
    ('Den Kuznetsov', 'math', 2025, 1, 'test', 5, '2025-02-10', 'Anton Abacov'),
    ('Den Kuznetsov', 'math', 2025, 1, 'homework', 5, '2025-03-10', 'Anton Abacov'),
    ('Den Kuznetsov', 'history', 2025, 1, 'test', 2, '2025-02-10', 'Boris Belenco'),
    ('Den Kuznetsov', 'history', 2025, 1, 'homework', 2, '2025-03-10', 'Boris Belenco'),
    ('Den Kuznetsov', 'algos', 2025, 1, 'test', 5, '2025-02-10', 'Dmitry Delov'),
    ('Den Kuznetsov', 'algos', 2025, 1, 'homework', 5, '2025-03-10', 'Dmitry Delov'),
    ('Den Kuznetsov', 'physical_education', 2025, 1, 'test', 3, '2025-02-10', 'Sergey Cidorov'),
    ('Den Kuznetsov', 'physical_education', 2025, 1, 'homework', 3, '2025-03-10', 'Sergey Cidorov'),
    ('Den Kuznetsov', 'math_1', 2026, 1, 'test', 5, '2026-02-10', 'Anton Abacov'),
    ('Den Kuznetsov', 'math_1', 2026, 1, 'homework', 5, '2026-03-10', 'Anton Abacov'),
    ('Den Kuznetsov', 'algos', 2026, 1, 'test', 5, '2026-02-10', 'Anton Abacov'),
    ('Den Kuznetsov', 'algos', 2026, 1, 'homework', 5, '2026-03-10', 'Anton Abacov')
) AS v(student_name, subject_name, academic_year, semester, control_type, score, grade_date, grader_name)
JOIN students AS s ON s.full_name = v.student_name
JOIN enrollments AS e
  ON e.student_id = s.student_id
JOIN course_offerings AS co
  ON co.course_id = e.course_id
JOIN subjects AS sub
  ON sub.subject_id = co.subject_id
 AND sub.name = v.subject_name
JOIN teachers AS t ON t.full_name = v.grader_name
WHERE co.academic_year = v.academic_year
  AND co.semester = v.semester;

-- Eddy Popov: 12 оценок
INSERT INTO grades (course_id, student_id, teacher_id, grade_date, control_type, score)
SELECT co.course_id, s.student_id, t.teacher_id, v.grade_date::date, v.control_type, v.score
FROM (VALUES
    ('Eddy Popov', 'math', 2025, 1, 'test', 5, '2025-02-10', 'Anton Abacov'),
    ('Eddy Popov', 'math', 2025, 1, 'homework', 5, '2025-03-10', 'Anton Abacov'),
    ('Eddy Popov', 'history', 2025, 1, 'test', 2, '2025-02-10', 'Boris Belenco'),
    ('Eddy Popov', 'history', 2025, 1, 'homework', 2, '2025-03-10', 'Boris Belenco'),
    ('Eddy Popov', 'algos', 2025, 1, 'test', 5, '2025-02-10', 'Dmitry Delov'),
    ('Eddy Popov', 'algos', 2025, 1, 'homework', 5, '2025-03-10', 'Dmitry Delov'),
    ('Eddy Popov', 'physical_education', 2025, 1, 'test', 4, '2025-02-10', 'Sergey Cidorov'),
    ('Eddy Popov', 'physical_education', 2025, 1, 'homework', 4, '2025-03-10', 'Sergey Cidorov'),
    ('Eddy Popov', 'math_1', 2026, 1, 'test', 5, '2026-02-10', 'Anton Abacov'),
    ('Eddy Popov', 'math_1', 2026, 1, 'homework', 5, '2026-03-10', 'Anton Abacov'),
    ('Eddy Popov', 'algos', 2026, 1, 'test', 5, '2026-02-10', 'Anton Abacov'),
    ('Eddy Popov', 'algos', 2026, 1, 'homework', 5, '2026-03-10', 'Anton Abacov')
) AS v(student_name, subject_name, academic_year, semester, control_type, score, grade_date, grader_name)
JOIN students AS s ON s.full_name = v.student_name
JOIN enrollments AS e
  ON e.student_id = s.student_id
JOIN course_offerings AS co
  ON co.course_id = e.course_id
JOIN subjects AS sub
  ON sub.subject_id = co.subject_id
 AND sub.name = v.subject_name
JOIN teachers AS t ON t.full_name = v.grader_name
WHERE co.academic_year = v.academic_year
  AND co.semester = v.semester;

-- Fil Orlov: 14 оценок
INSERT INTO grades (course_id, student_id, teacher_id, grade_date, control_type, score)
SELECT co.course_id, s.student_id, t.teacher_id, v.grade_date::date, v.control_type, v.score
FROM (VALUES
    ('Fil Orlov', 'math', 2025, 1, 'test', 3, '2025-02-10', 'Anton Abacov'),
    ('Fil Orlov', 'math', 2025, 1, 'homework', 3, '2025-03-10', 'Anton Abacov'),
    ('Fil Orlov', 'history', 2025, 1, 'test', 5, '2025-02-10', 'Boris Belenco'),
    ('Fil Orlov', 'history', 2025, 1, 'homework', 5, '2025-03-10', 'Boris Belenco'),
    ('Fil Orlov', 'algos', 2025, 1, 'test', 3, '2025-02-10', 'Dmitry Delov'),
    ('Fil Orlov', 'algos', 2025, 1, 'homework', 3, '2025-03-10', 'Dmitry Delov'),
    ('Fil Orlov', 'physical_education', 2025, 1, 'test', 3, '2025-02-10', 'Sergey Cidorov'),
    ('Fil Orlov', 'physical_education', 2025, 1, 'homework', 3, '2025-03-10', 'Sergey Cidorov'),
    ('Fil Orlov', 'math_1', 2026, 1, 'test', 3, '2026-02-10', 'Anton Abacov'),
    ('Fil Orlov', 'math_1', 2026, 1, 'homework', 3, '2026-03-10', 'Anton Abacov'),
    ('Fil Orlov', 'algos', 2026, 1, 'test', 3, '2026-02-10', 'Anton Abacov'),
    ('Fil Orlov', 'algos', 2026, 1, 'homework', 3, '2026-03-10', 'Anton Abacov'),
    ('Fil Orlov', 'ml', 2026, 1, 'test', 3, '2026-02-10', 'Anton Abacov'),
    ('Fil Orlov', 'ml', 2026, 1, 'homework', 3, '2026-03-10', 'Anton Abacov')
) AS v(student_name, subject_name, academic_year, semester, control_type, score, grade_date, grader_name)
JOIN students AS s ON s.full_name = v.student_name
JOIN enrollments AS e
  ON e.student_id = s.student_id
JOIN course_offerings AS co
  ON co.course_id = e.course_id
JOIN subjects AS sub
  ON sub.subject_id = co.subject_id
 AND sub.name = v.subject_name
JOIN teachers AS t ON t.full_name = v.grader_name
WHERE co.academic_year = v.academic_year
  AND co.semester = v.semester;

-- Hana Volkova: 9 оценок
INSERT INTO grades (course_id, student_id, teacher_id, grade_date, control_type, score)
SELECT co.course_id, s.student_id, t.teacher_id, v.grade_date::date, v.control_type, v.score
FROM (VALUES
    ('Hana Volkova', 'math', 2026, 1, 'test', 5, '2026-02-10', 'Anton Abacov'),
    ('Hana Volkova', 'math', 2026, 1, 'homework', 5, '2026-03-10', 'Anton Abacov'),
    ('Hana Volkova', 'history', 2026, 1, 'test', 5, '2026-02-10', 'Boris Belenco'),
    ('Hana Volkova', 'history', 2026, 1, 'homework', 5, '2026-03-10', 'Boris Belenco'),
    ('Hana Volkova', 'physical_education', 2026, 1, 'test', 4, '2026-02-10', 'Sergey Cidorov'),
    ('Hana Volkova', 'physical_education', 2026, 1, 'homework', 4, '2026-03-10', 'Sergey Cidorov'),
    ('Hana Volkova', 'math', 2026, 1, 'exam', 5, '2026-06-10', 'Anton Abacov'),
    ('Hana Volkova', 'history', 2026, 1, 'exam', 5, '2026-06-10', 'Boris Belenco'),
    ('Hana Volkova', 'physical_education', 2026, 1, 'exam', 5, '2026-06-10', 'Sergey Cidorov')
) AS v(student_name, subject_name, academic_year, semester, control_type, score, grade_date, grader_name)
JOIN students AS s ON s.full_name = v.student_name
JOIN enrollments AS e
  ON e.student_id = s.student_id
JOIN course_offerings AS co
  ON co.course_id = e.course_id
JOIN subjects AS sub
  ON sub.subject_id = co.subject_id
 AND sub.name = v.subject_name
JOIN teachers AS t ON t.full_name = v.grader_name
WHERE co.academic_year = v.academic_year
  AND co.semester = v.semester;

-- Ian Morozov: 9 оценок
INSERT INTO grades (course_id, student_id, teacher_id, grade_date, control_type, score)
SELECT co.course_id, s.student_id, t.teacher_id, v.grade_date::date, v.control_type, v.score
FROM (VALUES
    ('Ian Morozov', 'math', 2026, 1, 'test', 5, '2026-02-10', 'Anton Abacov'),
    ('Ian Morozov', 'math', 2026, 1, 'homework', 5, '2026-03-10', 'Anton Abacov'),
    ('Ian Morozov', 'history', 2026, 1, 'test', 2, '2026-02-10', 'Boris Belenco'),
    ('Ian Morozov', 'history', 2026, 1, 'homework', 2, '2026-03-10', 'Boris Belenco'),
    ('Ian Morozov', 'physical_education', 2026, 1, 'test', 5, '2026-02-10', 'Sergey Cidorov'),
    ('Ian Morozov', 'physical_education', 2026, 1, 'homework', 5, '2026-03-10', 'Sergey Cidorov'),
    ('Ian Morozov', 'math', 2026, 1, 'exam', 5, '2026-06-10', 'Anton Abacov'),
    ('Ian Morozov', 'history', 2026, 1, 'exam', 5, '2026-06-10', 'Boris Belenco'),
    ('Ian Morozov', 'physical_education', 2026, 1, 'exam', 5, '2026-06-10', 'Sergey Cidorov')
) AS v(student_name, subject_name, academic_year, semester, control_type, score, grade_date, grader_name)
JOIN students AS s ON s.full_name = v.student_name
JOIN enrollments AS e
  ON e.student_id = s.student_id
JOIN course_offerings AS co
  ON co.course_id = e.course_id
JOIN subjects AS sub
  ON sub.subject_id = co.subject_id
 AND sub.name = v.subject_name
JOIN teachers AS t ON t.full_name = v.grader_name
WHERE co.academic_year = v.academic_year
  AND co.semester = v.semester;

-- Kira Leonova: 2 оценок
INSERT INTO grades (course_id, student_id, teacher_id, grade_date, control_type, score)
SELECT co.course_id, s.student_id, t.teacher_id, v.grade_date::date, v.control_type, v.score
FROM (VALUES
    ('Kira Leonova', 'math', 2026, 1, 'test',     5, '2026-02-10', 'Anton Abacov'),
    ('Kira Leonova', 'math', 2026, 1, 'homework', 5, '2026-03-10', 'Anton Abacov')
) AS v(student_name, subject_name, academic_year, semester, control_type, score, grade_date, grader_name)
JOIN students AS s ON s.full_name = v.student_name
JOIN enrollments AS e
  ON e.student_id = s.student_id
JOIN course_offerings AS co
  ON co.course_id = e.course_id
JOIN subjects AS sub
  ON sub.subject_id = co.subject_id
 AND sub.name = v.subject_name
JOIN teachers AS t ON t.full_name = v.grader_name
WHERE co.academic_year = v.academic_year
  AND co.semester = v.semester;

-- ===== 03_q01_q03.sql =====
-- 03_q01_q03.sql
-- Q01: студенты по названию предмета
-- Q02: предметы преподавателя по части ФИО
-- Q03: средний балл студента по части ФИО

CREATE OR REPLACE FUNCTION get_students_by_subject(
    p_subject_name text
)
RETURNS TABLE (
    student_id  integer,
    full_name   text,
    group_code  varchar(6),
    subject_name text
)
LANGUAGE sql
STABLE
AS $$
    SELECT DISTINCT
           s.student_id,
           s.full_name,
           g.group_code,
           sub.name AS subject_name
    FROM subjects AS sub
    JOIN course_offerings AS co
      ON co.subject_id = sub.subject_id
    JOIN enrollments AS e
      ON e.course_id = co.course_id
    JOIN students AS s
      ON s.student_id = e.student_id
    JOIN study_groups AS g
      ON g.group_id = s.group_id
    WHERE p_subject_name IS NOT NULL
      AND btrim(p_subject_name) <> ''
      AND lower(sub.name) = lower(btrim(p_subject_name))
    ORDER BY g.group_code, s.full_name, s.student_id;
$$;

CREATE OR REPLACE FUNCTION get_subjects_by_teacher(
    p_teacher_name text
)
RETURNS TABLE (
    teacher_id   integer,
    teacher_name text,
    subject_id   integer,
    subject_name text
)
LANGUAGE sql
STABLE
AS $$
    SELECT DISTINCT
           t.teacher_id,
           t.full_name AS teacher_name,
           s.subject_id,
           s.name AS subject_name
    FROM teachers AS t
    JOIN course_offerings AS co
      ON co.teacher_id = t.teacher_id
    JOIN subjects AS s
      ON s.subject_id = co.subject_id
    WHERE p_teacher_name IS NOT NULL
      AND trim(p_teacher_name) <> ''
      AND t.full_name ILIKE '%' || trim(p_teacher_name) || '%'
    ORDER BY subject_name, subject_id;
$$;

CREATE OR REPLACE FUNCTION get_student_average(
    p_student_name text
)
RETURNS TABLE (
    student_id integer,
    full_name  text,
    avg_score  text
)
LANGUAGE sql
STABLE
AS $$
    SELECT
           s.student_id,
           s.full_name,
           coalesce(round(avg(g.score), 2)::text, 'Оценок нет') AS avg_score
    FROM students AS s
    LEFT JOIN grades AS g
      ON g.student_id = s.student_id
    WHERE p_student_name IS NOT NULL
      AND trim(p_student_name) <> ''
      AND s.full_name ILIKE '%' || trim(p_student_name) || '%'
    GROUP BY s.student_id, s.full_name
    ORDER BY s.full_name, s.student_id;
$$;

-- ===== 04_q04_q06.sql =====
-- 04_q04_q06.sql
-- Q04: рейтинг преподавателей
-- Q05: преподаватели с более чем 3 предметами за учебный год
-- Q06: студенты с математическим средним > 4 и гуманитарным < 3

CREATE OR REPLACE FUNCTION get_teacher_rating()
RETURNS TABLE (
    rating integer, teacher_id integer, teacher_name text, avg_score numeric, grades_count integer
)
LANGUAGE sql
STABLE
AS $$
    WITH teacher_scores AS (
        SELECT t.teacher_id, t.full_name, avg(g.score) AS avg_raw, count(g.score)::integer AS grades_count
        FROM teachers AS t
        LEFT JOIN course_offerings AS co ON co.teacher_id = t.teacher_id
        LEFT JOIN grades AS g ON g.course_id = co.course_id
        GROUP BY t.teacher_id, t.full_name
    )
    SELECT
        row_number() OVER (
            ORDER BY avg_raw DESC NULLS LAST, grades_count DESC, full_name ASC, teacher_id ASC
        )::integer AS rating, teacher_id, full_name AS teacher_name, round(avg_raw, 2) AS avg_score, grades_count
    FROM teacher_scores
    ORDER BY avg_raw DESC NULLS LAST, grades_count DESC, full_name ASC, teacher_id ASC;
$$;

CREATE OR REPLACE FUNCTION get_teachers_over_three_subjects(
    p_academic_year smallint DEFAULT NULL
)
RETURNS TABLE (teacher_id integer, teacher_name text, subject_count integer, subject_names text)
LANGUAGE sql
STABLE
AS $$
    SELECT t.teacher_id, t.full_name AS teacher_name, count(DISTINCT co.subject_id)::integer AS subject_count, string_agg(DISTINCT s.name, ', ' ORDER BY s.name) AS subject_names
    FROM teachers AS t
    JOIN course_offerings AS co ON co.teacher_id = t.teacher_id
    JOIN subjects AS s ON s.subject_id = co.subject_id
    WHERE co.academic_year = coalesce(p_academic_year, (SELECT max(academic_year) FROM course_offerings))
    GROUP BY t.teacher_id, t.full_name
    HAVING count(DISTINCT co.subject_id) > 3
    ORDER BY subject_count DESC, teacher_name ASC, t.teacher_id ASC;
$$;

CREATE OR REPLACE FUNCTION get_math_humanities_students()
RETURNS TABLE (student_id integer, full_name text, math_avg numeric, hum_avg numeric)
LANGUAGE sql
STABLE
AS $$
    WITH math_stats AS (SELECT g.student_id, avg(g.score) AS math_avg FROM grades AS g
        JOIN course_offerings AS co ON co.course_id = g.course_id
        JOIN subjects AS sub ON sub.subject_id = co.subject_id
        WHERE sub.area_code = 'math' GROUP BY g.student_id),
    hum_stats AS ( SELECT e.student_id, avg(g.score) AS hum_avg FROM enrollments AS e
        JOIN course_offerings AS co ON co.course_id = e.course_id
        JOIN subjects AS sub ON sub.subject_id = co.subject_id
        LEFT JOIN grades AS g ON g.course_id = e.course_id AND g.student_id = e.student_id
        WHERE sub.area_code = 'humanities' GROUP BY e.student_id)
    SELECT s.student_id, s.full_name, round(m.math_avg, 2) AS math_avg, round(h.hum_avg, 2) AS hum_avg FROM students AS s
    JOIN math_stats AS m ON m.student_id = s.student_id
    JOIN hum_stats AS h ON h.student_id = s.student_id
    WHERE m.math_avg > 4 AND (h.hum_avg < 3 OR h.hum_avg IS NULL) ORDER BY s.full_name, s.student_id;
$$;

-- ===== 05_q07_q10.sql =====
-- 05_q07_q10.sql
-- Q07: предметы с максимумом двоек в текущем семестре
-- Q08: студенты с пятёрками по всем экзаменам
-- Q09: средний балл студента по учебным годам
-- Q10: сравнение групп по найденным предметам

CREATE OR REPLACE FUNCTION get_subjects_with_most_twos()
RETURNS TABLE (subject_id integer, subject_name text, twos_count integer)
LANGUAGE plpgsql
STABLE
AS $$
BEGIN
    RETURN QUERY
    WITH current_period AS (SELECT academic_year, semester FROM course_offerings ORDER BY academic_year DESC, semester DESC LIMIT 1),
    twos AS (SELECT sub.subject_id, sub.name, count(*)::integer AS twos_count
        FROM grades AS g
        JOIN course_offerings AS co ON co.course_id = g.course_id
        JOIN subjects AS sub ON sub.subject_id = co.subject_id
        JOIN current_period AS cp ON co.academic_year = cp.academic_year AND co.semester = cp.semester
        WHERE g.score = 2 AND sub.is_active = true GROUP BY sub.subject_id, sub.name)
    SELECT twos.subject_id, twos.name AS subject_name, twos.twos_count FROM twos
    WHERE twos.twos_count = (SELECT max(twos.twos_count) FROM twos) ORDER BY twos.twos_count DESC, twos.name ASC, twos.subject_id ASC;

    IF NOT FOUND THEN RAISE NOTICE 'Поздравляем! Двоек нет!';
    END IF;
END;
$$;

CREATE OR REPLACE FUNCTION get_perfect_exam_students()
RETURNS TABLE (student_id integer, student_name text, subject_id integer, subject_name text, course_teacher_name text, grader_name text)
LANGUAGE sql
STABLE
AS $$
    WITH perfect_students AS (SELECT g.student_id FROM grades AS g WHERE g.control_type = 'exam' GROUP BY g.student_id HAVING min(g.score) = 5)
    SELECT DISTINCT s.student_id, s.full_name AS student_name, sub.subject_id, sub.name AS subject_name, ct.full_name AS course_teacher_name, gt.full_name AS grader_name FROM perfect_students AS p
    JOIN students AS s ON s.student_id = p.student_id
    JOIN grades AS g ON g.student_id = p.student_id AND g.control_type = 'exam'
    JOIN course_offerings AS co ON co.course_id = g.course_id
    JOIN subjects AS sub ON sub.subject_id = co.subject_id
    JOIN teachers AS ct ON ct.teacher_id = co.teacher_id
    JOIN teachers AS gt ON gt.teacher_id = g.teacher_id
    ORDER BY s.full_name, s.student_id, sub.name, sub.subject_id, ct.full_name, gt.full_name;
$$;

CREATE OR REPLACE FUNCTION get_student_average_by_year(p_student_name text)
RETURNS TABLE (student_id integer, full_name text, academic_year smallint, avg_score numeric)
LANGUAGE sql
STABLE
AS $$
    SELECT s.student_id, s.full_name, co.academic_year, round(avg(g.score), 2) AS avg_score FROM students AS s
    JOIN grades AS g ON g.student_id = s.student_id
    JOIN course_offerings AS co ON co.course_id = g.course_id
    WHERE p_student_name IS NOT NULL AND trim(p_student_name) <> '' AND s.full_name ILIKE '%' || trim(p_student_name) || '%'
    GROUP BY s.student_id, s.full_name, co.academic_year
    ORDER BY s.full_name, s.student_id, co.academic_year;
$$;

CREATE OR REPLACE FUNCTION get_group_comparison(p_subject_name text)
RETURNS TABLE (group_id integer, group_code varchar(6), group_avg numeric, student_count integer, subject_id integer, subject_name  text, teacher_name  text, subject_avg numeric)
LANGUAGE sql
STABLE
AS $$
    WITH group_subject AS (SELECT sg.group_id, sg.group_code, sub.subject_id, sub.name AS subject_name, t.teacher_id, t.full_name AS teacher_name, count(DISTINCT e.student_id)::integer AS student_count, avg(g.score) AS subject_avg FROM enrollments AS e
        JOIN students AS s ON s.student_id = e.student_id JOIN study_groups AS sg ON sg.group_id = s.group_id JOIN course_offerings AS co ON co.course_id = e.course_id JOIN subjects AS sub ON sub.subject_id = co.subject_id JOIN teachers AS t ON t.teacher_id = co.teacher_id LEFT JOIN grades AS g ON g.course_id = e.course_id AND g.student_id = e.student_id
        WHERE p_subject_name IS NOT NULL AND trim(p_subject_name) <> '' AND sub.name ILIKE '%' || trim(p_subject_name) || '%' AND sub.is_active = true GROUP BY sg.group_id, sg.group_code, sub.subject_id, sub.name, t.teacher_id, t.full_name)
    SELECT group_id, group_code, round(avg(subject_avg) OVER (PARTITION BY group_id), 2) AS group_avg, student_count, subject_id, subject_name, teacher_name, round(subject_avg, 2) AS subject_avg FROM group_subject ORDER BY group_avg DESC NULLS LAST, group_code, subject_avg DESC NULLS LAST, subject_name, teacher_name;
$$;

-- ===== 06_q11_q12.sql =====
-- 06_q11_q12.sql
-- Q11: вставка нового студента
-- Q12: обновление контакта преподавателя

CREATE OR REPLACE PROCEDURE add_student(p_full_name text, p_birth_date date, p_email text, p_group_code varchar(6))
LANGUAGE plpgsql
AS $$
DECLARE
    v_group_id integer;
BEGIN
    IF p_full_name IS NULL OR length(btrim(p_full_name)) < 2 THEN RAISE EXCEPTION 'ФИО должно содержать не менее 2 символов';
    END IF;

    IF p_birth_date IS NULL THEN RAISE EXCEPTION 'Дата рождения обязательна';
    END IF;

    IF p_email IS NULL OR btrim(p_email) = '' THEN RAISE EXCEPTION 'Email обязателен';
    END IF;

    SELECT sg.group_id INTO v_group_id FROM study_groups AS sg WHERE sg.group_code = btrim(p_group_code);

    IF v_group_id IS NULL THEN RAISE EXCEPTION 'Группа % не найдена', p_group_code;
    END IF;

    INSERT INTO students (full_name, birth_date, email, group_id)
    VALUES (btrim(p_full_name), p_birth_date, lower(btrim(p_email)), v_group_id);
END;
$$;

CREATE OR REPLACE PROCEDURE update_teacher_contact(p_teacher_id integer, p_email text DEFAULT NULL, p_phone text DEFAULT NULL)
LANGUAGE plpgsql
AS $$
DECLARE v_teacher_id integer; v_teacher_name text;
BEGIN
    IF p_teacher_id IS NULL THEN RAISE EXCEPTION 'Укажите ID преподавателя';
    END IF;

    IF coalesce(btrim(p_email), '') = '' AND coalesce(btrim(p_phone), '') = '' THEN RAISE EXCEPTION 'Укажите email или телефон';
    END IF;

    SELECT t.teacher_id, t.full_name INTO v_teacher_id, v_teacher_name FROM teachers AS t WHERE t.teacher_id = p_teacher_id;

    IF v_teacher_id IS NULL THEN RAISE EXCEPTION 'Преподаватель с ID % не найден', p_teacher_id;
    END IF;

    UPDATE teachers
       SET email = CASE WHEN coalesce(btrim(p_email), '') <> '' THEN lower(btrim(p_email)) ELSE email
                   END,
           phone = CASE WHEN coalesce(btrim(p_phone), '') <> '' THEN btrim(p_phone) ELSE phone
                   END
     WHERE teacher_id = v_teacher_id;

    RAISE NOTICE 'Контакт преподавателя % обновлен', v_teacher_name;
END;
$$;

-- ===== 07_q13_q14.sql =====
-- 07_q13_q14.sql
-- Q13: логическое удаление предмета
-- Q14: вставка оценки

CREATE OR REPLACE PROCEDURE deactivate_subject(p_subject_id integer)
LANGUAGE plpgsql
AS $$
DECLARE v_subject_name text; v_is_active    boolean;
BEGIN
    SELECT s.name, s.is_active INTO v_subject_name, v_is_active FROM subjects AS s WHERE s.subject_id = p_subject_id;

    IF NOT FOUND THEN RAISE EXCEPTION 'Предмет с ID % не найден', p_subject_id;
    END IF;

    IF NOT v_is_active THEN RAISE NOTICE 'Предмет % уже неактивен', v_subject_name; RETURN;
    END IF;

    UPDATE subjects SET is_active = false WHERE subject_id = p_subject_id;

    RAISE NOTICE 'Предмет % помечен как неактивный', v_subject_name;
END;
$$;

CREATE OR REPLACE PROCEDURE add_grade(p_student_name text, p_subject_id integer, p_score integer, p_control_type varchar(10) DEFAULT 'exam', p_grade_date date DEFAULT CURRENT_DATE, p_teacher_id integer DEFAULT NULL)
LANGUAGE plpgsql
AS $$
DECLARE v_student_id integer; v_student_name text; v_course_id integer; v_course_teacher_id integer; v_grade_teacher_id integer; v_subject_name text;
BEGIN
    BEGIN
        SELECT s.student_id, s.full_name INTO STRICT v_student_id, v_student_name FROM students AS s WHERE p_student_name IS NOT NULL AND trim(p_student_name) <> '' AND s.full_name ILIKE '%' || trim(p_student_name) || '%';
    EXCEPTION
        WHEN NO_DATA_FOUND THEN RAISE EXCEPTION 'Студент не найден';
        WHEN TOO_MANY_ROWS THEN RAISE EXCEPTION 'Найдено несколько студентов; уточните ФИО';
    END;

    BEGIN
        SELECT co.course_id, co.teacher_id, sub.name INTO STRICT v_course_id, v_course_teacher_id, v_subject_name FROM enrollments AS e JOIN course_offerings AS co ON co.course_id = e.course_id JOIN subjects AS sub ON sub.subject_id = co.subject_id WHERE e.student_id = v_student_id AND co.subject_id = p_subject_id AND sub.is_active = true;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN RAISE EXCEPTION 'Курс по предмету для студента не найден';
        WHEN TOO_MANY_ROWS THEN RAISE EXCEPTION 'Найдено несколько курсов по предмету; уточните период';
    END;

    v_grade_teacher_id := coalesce(p_teacher_id, v_course_teacher_id);

    INSERT INTO grades (course_id, student_id, teacher_id, grade_date, control_type, score)
    VALUES (v_course_id, v_student_id, v_grade_teacher_id, p_grade_date, p_control_type, p_score::smallint);

    RAISE NOTICE 'Оценка % по предмету % добавлена студенту % (преподаватель ID %)', p_score, v_subject_name, v_student_name, v_grade_teacher_id;
END;
$$;

-- ===== Демонстрационные вызовы Q01–Q14 =====
-- Q01
SELECT * FROM get_students_by_subject('math');
-- Q02
SELECT * FROM get_subjects_by_teacher('Abac');
-- Q03
SELECT * FROM get_student_average('Anna');
-- Q04
SELECT * FROM get_teacher_rating();
-- Q05
SELECT * FROM get_teachers_over_three_subjects();
-- Q06
SELECT * FROM get_math_humanities_students();
-- Q07
SELECT * FROM get_subjects_with_most_twos();
-- Q08
SELECT * FROM get_perfect_exam_students();
-- Q09
SELECT * FROM get_student_average_by_year('Anna');
-- Q10
SELECT * FROM get_group_comparison('mat');
-- Q11
CALL add_student('Olga Smirnova', '2009-01-20', 'OLGA@EXAMPLE.COM', '101-26');
-- Q12
CALL update_teacher_contact(1, 'new_abacov@example.com', '+7 999 123-45-67');
-- Q14
CALL add_grade('Gen', 1, 5, 'test', '2026-09-01');
-- Q13
CALL deactivate_subject(7);
