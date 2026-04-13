-- Create Database
CREATE DATABASE student_tracker;
USE student_tracker;

-- 1. Students Table
CREATE TABLE students (
    student_id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    department VARCHAR(50) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL
);

-- 2. Subjects Table
CREATE TABLE subjects (
    subject_id INT AUTO_INCREMENT PRIMARY KEY,
    subject_name VARCHAR(100) NOT NULL UNIQUE
);

-- 3. Attendance Table
CREATE TABLE attendance (
    attendance_id INT AUTO_INCREMENT PRIMARY KEY,
    student_id INT NOT NULL,
    subject_id INT NOT NULL,
    attendance_date DATE NOT NULL,
    status ENUM('Present', 'Absent') NOT NULL,

    FOREIGN KEY (student_id) REFERENCES students(student_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    FOREIGN KEY (subject_id) REFERENCES subjects(subject_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

-- 4. Marks Table
CREATE TABLE marks (
    mark_id INT AUTO_INCREMENT PRIMARY KEY,
    student_id INT NOT NULL,
    subject_id INT NOT NULL,
    marks INT NOT NULL,

    CHECK (marks BETWEEN 0 AND 100),

    FOREIGN KEY (student_id) REFERENCES students(student_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    FOREIGN KEY (subject_id) REFERENCES subjects(subject_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

-- 5. Performance Table (Optional - for grades)
CREATE TABLE performance (
    performance_id INT AUTO_INCREMENT PRIMARY KEY,
    student_id INT NOT NULL,
    subject_id INT NOT NULL,
    grade CHAR(2),

    FOREIGN KEY (student_id) REFERENCES students(student_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    FOREIGN KEY (subject_id) REFERENCES subjects(subject_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

-- Students
INSERT INTO students (name, department, email) VALUES
('Amit Kumar', 'CSE', 'amit@gmail.com'),
('Priya Sharma', 'ECE', 'priya@gmail.com'),
('Rahul Das', 'IT', 'rahul@gmail.com');

-- Subjects
INSERT INTO subjects (subject_name) VALUES
('Database Systems'),
('Operating Systems'),
('Computer Networks');

-- Attendance
INSERT INTO attendance (student_id, subject_id, attendance_date, status) VALUES
(1, 1, '2026-03-01', 'Present'),
(1, 1, '2026-03-02', 'Absent'),
(2, 2, '2026-03-01', 'Present');

-- Marks
INSERT INTO marks (student_id, subject_id, marks) VALUES
(1, 1, 85),
(2, 2, 78),
(3, 3, 92);

show tables;
desc performance;

-- same student cannot have multiple performance entity
ALTER TABLE performance
ADD CONSTRAINT unique_student_subject
UNIQUE (student_id, subject_id);

-- student grade can only be a,b,c,d,e,f no other random values are allowed
ALTER TABLE performance
ADD CONSTRAINT chk_grade
CHECK (grade IN ('A','B','C','D','F'));

-- Adding Foreign Keys with CASCADE
ALTER TABLE performance
ADD CONSTRAINT fk_perf_student
FOREIGN KEY (student_id) REFERENCES students(student_id)
ON DELETE CASCADE ON UPDATE CASCADE,

ADD CONSTRAINT fk_perf_subject
FOREIGN KEY (subject_id) REFERENCES subjects(subject_id)
ON DELETE CASCADE ON UPDATE CASCADE;

-- alter columns as not null
ALTER TABLE performance
MODIFY student_id INT NOT NULL,
MODIFY subject_id INT NOT NULL;

-- 
-- Removes existing foreign key constraints
ALTER TABLE performance DROP FOREIGN KEY performance_ibfk_1;
ALTER TABLE performance DROP FOREIGN KEY performance_ibfk_2;

-- dispaly each student marks for respective subjects
-- JOIN statements used
SELECT s.name, sub.subject_name, m.marks
FROM students s
JOIN marks m ON s.student_id = m.student_id
JOIN subjects sub ON m.subject_id = sub.subject_id;

-- Attendance Percentage of each student
-- using aggregation function
SELECT s.student_id,s.name,
ROUND(SUM(a.status='Present')/COUNT(*)*100,2) AS attendance_percentage
FROM attendance a
JOIN students s ON s.student_id=a.student_id
GROUP BY s.student_id,s.name;

-- Average Mark for each student all subject marks 
-- using group by
SELECT s.student_id,s.name, AVG(m.marks) AS avg_marks
FROM marks m
JOIN students s ON s.student_id=m.student_id
GROUP BY student_id;

-- Above Average Students
-- Subqueries
SELECT student_id, marks
FROM marks
WHERE marks > (SELECT AVG(marks) FROM marks);

-- calculate above average student subject wise (i.e in dbms which student got marks above avg)
SELECT s.name, sub.subject_name, m.marks
FROM marks m
JOIN students s ON m.student_id = s.student_id
JOIN subjects sub ON m.subject_id = sub.subject_id
WHERE m.marks > (
    SELECT AVG(m2.marks)
    FROM marks m2
    WHERE m2.subject_id = m.subject_id
);

-- creates index of student_id column in marks table
CREATE INDEX idx_student ON marks(student_id);
-- creates index for subject_id column in marks table 
CREATE INDEX idx_subject ON marks(subject_id);

-- procedure to get students performance
DELIMITER //

CREATE PROCEDURE GetStudentPerformance(IN sid INT)
BEGIN
    SELECT s.name, sub.subject_name, m.marks, p.grade
    FROM students s
    JOIN marks m ON s.student_id = m.student_id
    JOIN subjects sub ON m.subject_id = sub.subject_id
    JOIN performance p ON s.student_id = p.student_id
    WHERE s.student_id = sid;
END //

DELIMITER ;
call GetStudentPerformance(1);

-- Auto Grade Calculation using triggers
DELIMITER //

CREATE TRIGGER trg_grade
AFTER INSERT ON marks
FOR EACH ROW
BEGIN
    DECLARE grade_val CHAR(2);

    IF NEW.marks >= 90 THEN SET grade_val = 'A';
    ELSEIF NEW.marks >= 75 THEN SET grade_val = 'B';
    ELSEIF NEW.marks >= 60 THEN SET grade_val = 'C';
    ELSE SET grade_val = 'D';
    END IF;

    INSERT INTO performance(student_id, subject_id, grade)
    VALUES (NEW.student_id, NEW.subject_id, grade_val);
END //

DELIMITER ;

-- adding records and updating marks transaction

START TRANSACTION;
-- Adds a new record
INSERT INTO marks VALUES (NULL,1,1,88);
-- Creates a checkpoint called sp1
SAVEPOINT sp1;
-- Updates marks from 88 → 90
UPDATE marks SET marks=90 WHERE student_id=1;
-- Undo everything after sp1
ROLLBACK TO sp1;
COMMIT;

-- students with attendence than 75%
SELECT student_id
FROM attendance
GROUP BY student_id
HAVING SUM(status='Present')/COUNT(*) < 0.75;

-- Topper List
SELECT student_id, AVG(marks) AS avg_marks
FROM marks
GROUP BY student_id
ORDER BY avg_marks DESC
LIMIT 3;

-- attendance alert system
SELECT 
    student_id,
    subject_id
FROM attendance
GROUP BY student_id, subject_id
HAVING COUNT(CASE WHEN status='Present' THEN 1 END)*100.0/COUNT(*) < 75;



