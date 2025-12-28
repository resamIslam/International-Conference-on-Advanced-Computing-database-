DROP TABLE Organizer CASCADE CONSTRAINTS;
DROP TABLE Review CASCADE CONSTRAINTS;
DROP TABLE PaperVersion CASCADE CONSTRAINTS;
DROP TABLE Author_Paper CASCADE CONSTRAINTS;
DROP TABLE Paper CASCADE CONSTRAINTS;
DROP TABLE Category CASCADE CONSTRAINTS;
DROP TABLE Track CASCADE CONSTRAINTS;
DROP TABLE Reviewer CASCADE CONSTRAINTS;
DROP TABLE Author CASCADE CONSTRAINTS;
DROP TABLE Users CASCADE CONSTRAINTS;

CREATE TABLE Users (
    user_id INT PRIMARY KEY,
    user_name VARCHAR2(100) NOT NULL,
    user_role VARCHAR2(50) NOT NULL,
    user_email VARCHAR2(250) NOT NULL,
    user_contact VARCHAR2(25) NOT NULL,
    CONSTRAINT uq_user_email UNIQUE (user_email),
    CONSTRAINT chk_user_role CHECK (user_role IN ('author', 'reviewer', 'organizer'))
);

CREATE TABLE Author (
    author_id INT PRIMARY KEY,
    author_affiliation VARCHAR2(150),
    expertise_area VARCHAR2(100),
    user_id INT,
    CONSTRAINT fk_author_user FOREIGN KEY (user_id) REFERENCES Users(user_id)
);

CREATE TABLE Reviewer (
    reviewer_id INT PRIMARY KEY,
    reviewer_affiliation VARCHAR2(150),
    expertise_area VARCHAR2(100),
    user_id INT,
    CONSTRAINT fk_reviewer_user FOREIGN KEY (user_id) REFERENCES Users(user_id)
);

CREATE TABLE Track (
    track_id INT PRIMARY KEY NOT NULL,
    track_name VARCHAR2(100),
    track_description VARCHAR2(255)
);

CREATE TABLE Category (
    category_id INT PRIMARY KEY NOT NULL,
    category_name VARCHAR2(100) NOT NULL,
    category_description VARCHAR2(255)
);

CREATE TABLE Paper (
    paper_id INT PRIMARY KEY,
    paper_title VARCHAR2(200) NOT NULL,
    paper_abstract VARCHAR2(800),
    paper_status VARCHAR2(20) NOT NULL,
    submit_date DATE NOT NULL,
    track_id INT,
    category_id INT,
    CONSTRAINT fk_paper_track FOREIGN KEY (track_id) REFERENCES Track(track_id),
    CONSTRAINT fk_paper_category FOREIGN KEY (category_id) REFERENCES Category(category_id),
    CONSTRAINT chk_paper_status CHECK (paper_status IN ('submitted', 'under review', 'accepted', 'rejected', 'withdrawn'))
);

CREATE TABLE Author_Paper (
    author_id INT,
    paper_id INT,
    is_main_author VARCHAR2(3) NOT NULL,
    is_corresponding_author VARCHAR2(3) NOT NULL,
    CONSTRAINT pk_author_paper PRIMARY KEY (author_id, paper_id),
    CONSTRAINT fk_ap_author FOREIGN KEY (author_id) REFERENCES Author(author_id),
    CONSTRAINT fk_ap_paper FOREIGN KEY (paper_id) REFERENCES Paper(paper_id),
    CONSTRAINT chk_is_main_author CHECK (is_main_author IN ('YES','NO')),
    CONSTRAINT chk_is_corr_author CHECK (is_corresponding_author IN ('YES','NO'))
);



--allow multiple co-authors but only one main author per paper
CREATE UNIQUE INDEX uq_one_main_author_per_paper ON Author_Paper (CASE WHEN is_main_author = 'YES' THEN paper_id ELSE NULL END);

-- ADD THE TRIGGER HERE
CREATE OR REPLACE TRIGGER trg_limit_author_papers
BEFORE INSERT ON Author_Paper
FOR EACH ROW
DECLARE
    v_paper_count NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_paper_count
    FROM Author_Paper
    WHERE author_id = :NEW.author_id;

    IF v_paper_count >= 3 THEN
        RAISE_APPLICATION_ERROR(-20001, 'Author cannot have more than 3 papers.');
    END IF;
END;
/

CREATE TABLE PaperVersion (
    version_id INT PRIMARY KEY,
    version_number INT NOT NULL,
    file_url VARCHAR2(400) NOT NULL,
    upload_date DATE,
    paper_id INT,
    CONSTRAINT fk_version_paper FOREIGN KEY (paper_id) REFERENCES Paper(paper_id),
    CONSTRAINT uq_paper_version UNIQUE (paper_id, version_number)
);

CREATE TABLE Review (
    review_id INT PRIMARY KEY,
    review_score NUMBER(2) NOT NULL,
    review_comment VARCHAR2(500) NOT NULL,
    review_date DATE NOT NULL,
    review_status VARCHAR2(20) NOT NULL,
    paper_id INT,
    reviewer_id INT,
    CONSTRAINT fk_review_paper FOREIGN KEY (paper_id) REFERENCES Paper(paper_id),
    CONSTRAINT fk_review_reviewer FOREIGN KEY (reviewer_id) REFERENCES Reviewer(reviewer_id),
    CONSTRAINT chk_review_score CHECK (review_score BETWEEN 1 AND 10),
    CONSTRAINT chk_review_status CHECK (review_status IN ('pending', 'completed'))
);

CREATE OR REPLACE TRIGGER trg_no_self_review
BEFORE INSERT ON Review
FOR EACH ROW
DECLARE
    v_count INT;
BEGIN
    SELECT COUNT(*) INTO v_count
    FROM Author_Paper AP
    JOIN Author A ON AP.author_id = A.author_id
    JOIN Reviewer R ON R.user_id = A.user_id
    WHERE AP.paper_id = :NEW.paper_id
    AND R.reviewer_id = :NEW.reviewer_id;

    IF v_count > 0 THEN
        RAISE_APPLICATION_ERROR(-20002,'Reviewer cannot review own paper');
    END IF;
END;
/

CREATE TABLE Organizer (
    organizer_id INT PRIMARY KEY,
    organizer_affiliation VARCHAR2(150),
    responsibility_area VARCHAR2(100),
    is_lead_organizer VARCHAR2(3),
    user_id INT,
    CONSTRAINT fk_organizer_user FOREIGN KEY (user_id) REFERENCES Users(user_id),
    CONSTRAINT chk_lead_organizer CHECK (is_lead_organizer IN ('YES','NO'))
);

-- Users
INSERT INTO Users VALUES (10001, 'Dr. Elena Rodriguez', 'author', 'elena@stanford.edu', '+65-9001');
INSERT INTO Users VALUES (10002, 'Prof. Marcus Chen', 'author', 'marcus@mit.edu', '+65-9002');
INSERT INTO Users VALUES (10003, 'Sarah Patel', 'author', 'sarah@oxford.edu', '+65-9003');
INSERT INTO Users VALUES (10004, 'James Liu', 'author', 'james@tsinghua.edu.cn', '+65-9004');
INSERT INTO Users VALUES (10005, 'Aisha Khan', 'author', 'aisha@cmu.edu', '+65-9005');
INSERT INTO Users VALUES (10006, 'Roberto Silva', 'author', 'roberto@usp.br', '+65-9006');
INSERT INTO Users VALUES (10007, 'Nina Ivanov', 'author', 'nina@ethz.ch', '+65-9007');
INSERT INTO Users VALUES (10008, 'Omar Al-Farsi', 'author', 'omar@kaust.edu.sa', '+65-9008');
INSERT INTO Users VALUES (10009, 'Prof. Helena Voss', 'reviewer', 'helena@harvard.edu', '+65-9101');
INSERT INTO Users VALUES (10010, 'Dr. Raj Singh', 'reviewer', 'raj@iisc.ac.in', '+65-9102');
INSERT INTO Users VALUES (10011, 'Maria Gonzalez', 'reviewer', 'maria@upm.es', '+65-9103');
INSERT INTO Users VALUES (10012, 'Takashi Yamamoto', 'reviewer', 'takashi@tokyo.ac.jp', '+65-9104');
INSERT INTO Users VALUES (10013, 'Fatima Ahmed', 'reviewer', 'fatima@kaust.edu.sa', '+65-9105');
INSERT INTO Users VALUES (10014, 'Victor Petrov', 'reviewer', 'victor@msu.ru', '+65-9106');
INSERT INTO Users VALUES (10015, 'Sophie Dubois', 'reviewer', 'sophie@inria.fr', '+65-9107');
INSERT INTO Users VALUES (10016, 'Anil Mehta', 'reviewer', 'anil@iitb.ac.in', '+65-9108');
INSERT INTO Users VALUES (10017, 'Prof. Carla Bianchi', 'organizer', 'carla@icac.org', '+65-9201');
INSERT INTO Users VALUES (10018, 'Dr. Wei Zhang', 'organizer', 'wei@icac.org', '+65-9202');
INSERT INTO Users VALUES (10019, 'Lucas Ferreira', 'organizer', 'lucas@icac.org', '+65-9203');

-- Author
INSERT INTO Author VALUES (20001, 'Stanford University', 'AI Models', 10001);
INSERT INTO Author VALUES (20002, 'MIT', 'Deep Learning', 10002);
INSERT INTO Author VALUES (20003, 'Oxford University', 'Data Mining', 10003);
INSERT INTO Author VALUES (20004, 'Tsinghua University', 'Cyber Defense', 10004);
INSERT INTO Author VALUES (20005, 'Carnegie Mellon', 'Agile Methods', 10005);
INSERT INTO Author VALUES (20006, 'University of São Paulo', 'Computer Vision', 10006);
INSERT INTO Author VALUES (20007, 'ETH Zurich', 'NLP', 10007);
INSERT INTO Author VALUES (20008, 'KAUST', 'Machine Learning', 10008);

-- Reviewer
INSERT INTO Reviewer VALUES (20001, 'Harvard', 'AI Models', 10009);
INSERT INTO Reviewer VALUES (20002, 'IISc', 'Data Mining', 10010);
INSERT INTO Reviewer VALUES (20003, 'UPM', 'Cyber Defense', 10011);
INSERT INTO Reviewer VALUES (20004, 'University of Tokyo', 'Deep Learning', 10012);
INSERT INTO Reviewer VALUES (20005, 'KAUST', 'Cyber Security', 10013);
INSERT INTO Reviewer VALUES (20006, 'MSU', 'Network Security', 10014);
INSERT INTO Reviewer VALUES (20007, 'INRIA', 'NLP', 10015);
INSERT INTO Reviewer VALUES (20008, 'IIT Bombay', 'Agile Methods', 10016);

-- Tracks
INSERT INTO Track VALUES (30001, 'AI Models', 'Advanced ML and deep learning models');
INSERT INTO Track VALUES (30002, 'Cyber Defense', 'Security, threat detection, defense');
INSERT INTO Track VALUES (30003, 'Data Mining', 'Knowledge discovery and big data');
INSERT INTO Track VALUES (30004, 'Agile Methods', 'Agile, DevOps, software methodologies');
INSERT INTO Track VALUES (30005, 'Computer Vision', 'Image and video analysis');
INSERT INTO Track VALUES (30006, 'Natural Language Processing', 'Text and speech processing');
INSERT INTO Track VALUES (30007, 'Cloud and Edge Computing', 'Distributed and edge systems');
INSERT INTO Track VALUES (30008, 'Software Engineering', 'Design, testing, quality');

-- Categories
INSERT INTO Category VALUES (30001, 'Full Research Paper', 'Complete research (8-10 pages)');
INSERT INTO Category VALUES (30002, 'Short Paper', 'Preliminary results (4-6 pages)');
INSERT INTO Category VALUES (30003, 'Industry Paper', 'Applied case studies');
INSERT INTO Category VALUES (30004, 'Poster', 'Visual presentation');
INSERT INTO Category VALUES (30005, 'Demo', 'System demonstration');
INSERT INTO Category VALUES (30006, 'PhD Symposium', 'Student research');
INSERT INTO Category VALUES (30007, 'Workshop Paper', 'Focused workshop topics');
INSERT INTO Category VALUES (30008, 'Tutorial', 'Educational session');

-- Paper
INSERT INTO Paper VALUES (40001, 'Efficient Transformer Models', 'New architecture...', 'accepted', DATE '2025-11-15', 30001, 30001);
INSERT INTO Paper VALUES (40002, 'Zero-Trust Security Framework', 'Implementation...', 'under review', DATE '2025-12-01', 30002, 30001);
INSERT INTO Paper VALUES (40003, 'Graph Mining at Scale', 'Algorithms...', 'accepted', DATE '2025-11-20', 30003, 30001);
INSERT INTO Paper VALUES (40004, 'Agile in Large Teams', 'Case study...', 'rejected', DATE '2025-11-25', 30004, 30003);
INSERT INTO Paper VALUES (40005, 'Edge Object Detection', 'Optimized...', 'under review', DATE '2025-12-10', 30005, 30001);
INSERT INTO Paper VALUES (40006, 'Multilingual NLP Models', 'Cross-language...', 'accepted', DATE '2025-11-18', 30006, 30002);
INSERT INTO Paper VALUES (40007, 'Federated Edge Learning', 'Privacy...', 'submitted', DATE '2025-12-20', 30007, 30001);
INSERT INTO Paper VALUES (40008, 'AI-Driven Testing', 'Automated tests...', 'under review', DATE '2025-12-23', 30008, 30001);
INSERT INTO Paper VALUES (40009, 'Post-Quantum Crypto', 'Resistant schemes...', 'accepted', DATE '2025-12-05', 30002, 30001);
INSERT INTO Paper VALUES (40010, 'Autoencoder Anomaly Detection', 'Unsupervised...', 'under review', DATE '2025-12-18', 30002, 30002);

-- Author_Paper 
INSERT INTO Author_Paper VALUES (20001, 40001, 'YES', 'YES');
INSERT INTO Author_Paper VALUES (20002, 40001, 'NO', 'NO');
INSERT INTO Author_Paper VALUES (20003, 40001, 'NO', 'NO');
INSERT INTO Author_Paper VALUES (20004, 40002, 'YES', 'YES');
INSERT INTO Author_Paper VALUES (20005, 40002, 'NO', 'NO');
INSERT INTO Author_Paper VALUES (20003, 40003, 'YES', 'YES');
INSERT INTO Author_Paper VALUES (20005, 40004, 'YES', 'YES');
INSERT INTO Author_Paper VALUES (20006, 40005, 'YES', 'YES');
INSERT INTO Author_Paper VALUES (20008, 40005, 'NO', 'NO');
INSERT INTO Author_Paper VALUES (20004, 40005, 'NO', 'NO');
INSERT INTO Author_Paper VALUES (20007, 40006, 'YES', 'YES');
INSERT INTO Author_Paper VALUES (20001, 40007, 'YES', 'YES');
INSERT INTO Author_Paper VALUES (20005, 40008, 'YES', 'YES');
INSERT INTO Author_Paper VALUES (20003, 40008, 'NO', 'NO');
INSERT INTO Author_Paper VALUES (20004, 40008, 'NO', 'NO');
INSERT INTO Author_Paper VALUES (20008, 40010, 'YES', 'YES');
INSERT INTO Author_Paper VALUES (20006, 40010, 'NO', 'NO');
INSERT INTO Author_Paper VALUES (20001, 40010, 'NO', 'NO');

-- PaperVersion
INSERT INTO PaperVersion VALUES (50001, 1, '/files/p40001_v1.pdf', DATE '2025-11-15', 40001);
INSERT INTO PaperVersion VALUES (50002, 2, '/files/p40001_v2.pdf', DATE '2025-12-10', 40001);
INSERT INTO PaperVersion VALUES (50003, 1, '/files/p40002_v1.pdf', DATE '2025-12-01', 40002);
INSERT INTO PaperVersion VALUES (50004, 2, '/files/p40002_v2.pdf', DATE '2025-12-15', 40002);
INSERT INTO PaperVersion VALUES (50005, 1, '/files/p40003_v1.pdf', DATE '2025-11-20', 40003);
INSERT INTO PaperVersion VALUES (50006, 1, '/files/p40005_v1.pdf', DATE '2025-12-10', 40005);
INSERT INTO PaperVersion VALUES (50007, 1, '/files/p40006_v1.pdf', DATE '2025-11-18', 40006);
INSERT INTO PaperVersion VALUES (50008, 1, '/files/p40007_v1.pdf', DATE '2025-12-20', 40007);
INSERT INTO PaperVersion VALUES (50009, 1, '/files/p40008_v1.pdf', DATE '2025-12-23', 40008);
INSERT INTO PaperVersion VALUES (50010, 1, '/files/p40010_v1.pdf', DATE '2025-12-18', 40010);

-- Review
INSERT INTO Review VALUES (50001, 9, 'Excellent methodology', DATE '2025-12-10', 'completed', 40001, 20001);
INSERT INTO Review VALUES (50002, 8, 'Minor revisions', DATE '2025-12-12', 'completed', 40001, 20002);
INSERT INTO Review VALUES (50003, 7, 'Needs more experiments', DATE '2025-12-18', 'completed', 40002, 20003);
INSERT INTO Review VALUES (50004, 6, 'Evaluation limited', DATE '2025-12-23', 'pending', 40002, 20005);
INSERT INTO Review VALUES (50005, 10, 'Outstanding contribution', DATE '2025-12-05', 'completed', 40003, 20004);
INSERT INTO Review VALUES (50006, 4, 'Major issues', DATE '2025-12-15', 'completed', 40004, 20008);
INSERT INTO Review VALUES (50007, 8, 'Strong results', DATE '2025-12-20', 'completed', 40005, 20001);
INSERT INTO Review VALUES (50008, 9, 'Clear and innovative', DATE '2025-12-10', 'completed', 40006, 20007);
INSERT INTO Review VALUES (50009, 7, 'Needs implementation details', DATE '2025-12-23', 'pending', 40007, 20006);
INSERT INTO Review VALUES (50010, 5, 'Average work', DATE '2025-12-22', 'completed', 40010, 20005);
INSERT INTO Review VALUES (50011, 9, 'Highly relevant', DATE '2025-12-15', 'completed', 40009, 20003);
INSERT INTO Review VALUES (50012, 8, 'Solid content', DATE '2025-12-23', 'completed', 40008, 20002);

-- Organizer
INSERT INTO Organizer VALUES (20001, 'ICAC Committee', 'General Chair', 'YES', 10017);
INSERT INTO Organizer VALUES (20002, 'ICAC Committee', 'Program Chair', 'NO', 10018);
INSERT INTO Organizer VALUES (20003, 'ICAC Committee', 'Publications', 'NO', 10019);
INSERT INTO Organizer VALUES (20004, 'ICAC Committee', 'Finance', 'NO', 10017);
INSERT INTO Organizer VALUES (20005, 'ICAC Committee', 'Publicity', 'NO', 10018);
INSERT INTO Organizer VALUES (20006, 'ICAC Committee', 'Web', 'NO', 10019);
INSERT INTO Organizer VALUES (20007, 'ICAC Committee', 'Sponsorship', 'NO', 10017);
INSERT INTO Organizer VALUES (20008, 'ICAC Committee', 'Local Arrangements', 'NO', 10018);

COMMIT;

--Track Participation Overview
SELECT T.track_name, P.paper_title
FROM Track T
LEFT OUTER JOIN Paper P ON T.track_id = P.track_id
ORDER BY T.track_name;

--Research Quality Analytics by Track
SELECT T.track_name, COUNT(R.review_id) AS total_reviews, ROUND(AVG(R.review_score), 2) AS avg_track_score
FROM Track T
JOIN Paper P ON T.track_id = P.track_id
JOIN Review R ON P.paper_id = R.paper_id
JOIN Category C ON P.category_id = C.category_id
WHERE C.category_name = 'Full Research Paper'
GROUP BY T.track_name;

--Submission Deadline Filtering
SELECT paper_title, submit_date
FROM Paper
WHERE paper_title LIKE '%Models%'
AND submit_date BETWEEN TO_DATE('2025-11-01', 'YYYY-MM-DD') AND TO_DATE('2025-11-30', 'YYYY-MM-DD');

--High-Profile Author Identification
SELECT U.user_name, A.author_affiliation, A.expertise_area
FROM Users U
JOIN Author A ON U.user_id = A.user_id
WHERE (A.author_affiliation = 'Stanford University' OR A.author_affiliation = 'MIT')
AND (A.expertise_area = 'AI Models' OR A.expertise_area = 'Deep Learning');

--Identifying Top-Performing Authors
SELECT 
    U.user_name AS Author_Name,
    'Above Average' AS Performance_Status,
    (SELECT ROUND(AVG(review_score), 2) FROM Review) AS Conference_Average,
    (SELECT MAX(review_score) FROM Review R 
     JOIN Paper P ON R.paper_id = P.paper_id 
     JOIN Author_Paper AP ON P.paper_id = AP.paper_id 
     WHERE AP.author_id = A.author_id) AS Author_Best_Score
FROM Users U
JOIN Author A ON U.user_id = A.user_id
WHERE U.user_id IN (
    SELECT user_id FROM Author WHERE author_id IN (
        SELECT author_id FROM Author_Paper WHERE paper_id IN (
            SELECT paper_id FROM Review WHERE review_score > (SELECT AVG(review_score) FROM Review)
        )
    )
);

--Expert Reviewer Recognition
SELECT U.user_name AS Reviewer_Name, P.paper_title, R.review_score
FROM Users U
JOIN Reviewer RW ON U.user_id = RW.user_id
JOIN Review R ON RW.reviewer_id = R.reviewer_id
JOIN Paper P ON R.paper_id = P.paper_id
WHERE R.review_score > (SELECT AVG(review_score) FROM Review)
AND RW.reviewer_id IN (
    SELECT reviewer_id 
    FROM Review 
    GROUP BY reviewer_id 
    HAVING AVG(review_score) >= 8
);