-- =====================================================================
-- Skripta.sql  |  Projekti 10: Cinema Ticket Booking System
-- SMBD: MySQL 8.0+   |   Pjesa 2 (krijimi i tabelave) dhe Pjesa 4
-- =====================================================================

DROP DATABASE IF EXISTS cinema_db;
CREATE DATABASE cinema_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE cinema_db;

-- ---------------------------------------------------------------------
-- 1) KRIJIMI I TABELAVE DHE LIDHJEVE
-- ---------------------------------------------------------------------

CREATE TABLE Genre (
    genre_id      INT          NOT NULL AUTO_INCREMENT,
    name          VARCHAR(40)  NOT NULL,
    PRIMARY KEY (genre_id),
    UNIQUE (name)
);

CREATE TABLE Movie (
    movie_id      INT          NOT NULL AUTO_INCREMENT,
    title         VARCHAR(120) NOT NULL,
    genre_id      INT          NOT NULL,
    release_date  DATE         NOT NULL,
    duration_min  INT          NOT NULL CHECK (duration_min > 0),
    PRIMARY KEY (movie_id),
    FOREIGN KEY (genre_id) REFERENCES Genre (genre_id)
);

CREATE TABLE Hall (
    hall_id       INT          NOT NULL AUTO_INCREMENT,
    name          VARCHAR(50)  NOT NULL,
    capacity      INT          NOT NULL CHECK (capacity > 0),
    PRIMARY KEY (hall_id),
    UNIQUE (name)
);

-- event_type: NULL = shfaqje e zakonshme; 'Premiere' / 'Exclusive' = ngjarje speciale
-- ticket_price: cmimi varet nga ora (matine, mbremje, nate vone)
CREATE TABLE Screening (
    screening_id    INT           NOT NULL AUTO_INCREMENT,
    hall_id         INT           NOT NULL,
    movie_id        INT           NOT NULL,
    screening_date  DATE          NOT NULL,
    start_time      TIME          NOT NULL,
    ticket_price    DECIMAL(6,2)  NOT NULL CHECK (ticket_price >= 0),
    event_type      VARCHAR(30)   NULL,
    PRIMARY KEY (screening_id),
    UNIQUE (hall_id, screening_date, start_time),
    FOREIGN KEY (hall_id)  REFERENCES Hall (hall_id),
    FOREIGN KEY (movie_id) REFERENCES Movie (movie_id)
);

CREATE TABLE Customer (
    customer_id   INT          NOT NULL AUTO_INCREMENT,
    name          VARCHAR(80)  NOT NULL,
    phone         VARCHAR(20)  NOT NULL,
    email         VARCHAR(100) NOT NULL,
    PRIMARY KEY (customer_id),
    UNIQUE (email)
);

-- tabele ndihmese (m-n): zhanret e preferuara te klienteve
CREATE TABLE FavoriteGenre (
    customer_id   INT NOT NULL,
    genre_id      INT NOT NULL,
    PRIMARY KEY (customer_id, genre_id),
    FOREIGN KEY (customer_id) REFERENCES Customer (customer_id),
    FOREIGN KEY (genre_id)    REFERENCES Genre (genre_id)
);

CREATE TABLE Invoice (
    invoice_id        INT           NOT NULL AUTO_INCREMENT,
    customer_id       INT           NOT NULL,
    invoice_date      DATETIME      NOT NULL,
    discount_percent  DECIMAL(5,2)  NOT NULL DEFAULT 0,
    total_amount      DECIMAL(8,2)  NOT NULL,
    PRIMARY KEY (invoice_id),
    FOREIGN KEY (customer_id) REFERENCES Customer (customer_id)
);

-- UNIQUE (screening_id, seat_number) ndalon rezervimin e dyfishte te te njejtit ulese
CREATE TABLE Ticket (
    ticket_id     INT           NOT NULL AUTO_INCREMENT,
    screening_id  INT           NOT NULL,
    customer_id   INT           NOT NULL,
    invoice_id    INT           NOT NULL,
    seat_number   VARCHAR(5)    NOT NULL,
    price         DECIMAL(6,2)  NOT NULL,
    PRIMARY KEY (ticket_id),
    UNIQUE (screening_id, seat_number),
    FOREIGN KEY (screening_id) REFERENCES Screening (screening_id),
    FOREIGN KEY (customer_id)  REFERENCES Customer (customer_id),
    FOREIGN KEY (invoice_id)   REFERENCES Invoice (invoice_id)
);

CREATE TABLE Staff (
    staff_id      INT           NOT NULL AUTO_INCREMENT,
    name          VARCHAR(80)   NOT NULL,
    position      VARCHAR(40)   NOT NULL,
    salary        DECIMAL(8,2)  NOT NULL CHECK (salary > 0),
    PRIMARY KEY (staff_id)
);

-- tabele ndihmese (m-n): stafi i caktuar per shfaqje
CREATE TABLE ScreeningStaff (
    screening_id  INT NOT NULL,
    staff_id      INT NOT NULL,
    PRIMARY KEY (screening_id, staff_id),
    FOREIGN KEY (screening_id) REFERENCES Screening (screening_id),
    FOREIGN KEY (staff_id)     REFERENCES Staff (staff_id)
);

CREATE TABLE Feedback (
    feedback_id    INT           NOT NULL AUTO_INCREMENT,
    customer_id    INT           NOT NULL,
    movie_id       INT           NOT NULL,
    rating         INT           NOT NULL CHECK (rating BETWEEN 1 AND 5),
    comment_text   VARCHAR(255)  NULL,
    feedback_date  DATE          NOT NULL,
    PRIMARY KEY (feedback_id),
    FOREIGN KEY (customer_id) REFERENCES Customer (customer_id),
    FOREIGN KEY (movie_id)    REFERENCES Movie (movie_id)
);

CREATE TABLE Equipment (
    equipment_id      INT          NOT NULL AUTO_INCREMENT,
    hall_id           INT          NOT NULL,
    type              VARCHAR(30)  NOT NULL,
    name              VARCHAR(80)  NOT NULL,
    last_maintenance  DATE         NOT NULL,
    next_maintenance  DATE         NOT NULL,
    PRIMARY KEY (equipment_id),
    FOREIGN KEY (hall_id) REFERENCES Hall (hall_id)
);

CREATE TABLE EquipmentIssue (
    issue_id       INT           NOT NULL AUTO_INCREMENT,
    equipment_id   INT           NOT NULL,
    reported_date  DATE          NOT NULL,
    description    VARCHAR(255)  NOT NULL,
    status         VARCHAR(15)   NOT NULL DEFAULT 'Open',
    PRIMARY KEY (issue_id),
    FOREIGN KEY (equipment_id) REFERENCES Equipment (equipment_id)
);

-- ---------------------------------------------------------------------
-- 2) FUTJA E TE DHENAVE (deri ne 10 rreshta per tabele)
-- ---------------------------------------------------------------------

INSERT INTO Genre (genre_id, name) VALUES
(1, 'Sci-Fi'),
(2, 'Dramë'),
(3, 'Aksion'),
(4, 'Thriller'),
(5, 'Komedi'),
(6, 'Animacion');

INSERT INTO Movie (movie_id, title, genre_id, release_date, duration_min) VALUES
(1,  'Inception',         1, '2010-07-16', 148),
(2,  'Interstellar',      1, '2014-11-07', 169),
(3,  'The Dark Knight',   3, '2008-07-18', 152),
(4,  'Parasite',          4, '2019-05-30', 132),
(5,  'Joker',             2, '2019-10-04', 122),
(6,  'Oppenheimer',       2, '2023-07-21', 180),
(7,  'Dune: Part Two',    1, '2024-03-01', 166),
(8,  'Gladiator',         3, '2000-05-05', 155),
(9,  'Forrest Gump',      2, '1994-07-06', 142),
(10, 'Shrek',             6, '2001-05-18',  90);

INSERT INTO Hall (hall_id, name, capacity) VALUES
(1, 'Salla 1',        120),
(2, 'Salla 2',         90),
(3, 'Salla VIP',       40),
(4, 'Salla Premium',   60);

INSERT INTO Screening (screening_id, hall_id, movie_id, screening_date, start_time, ticket_price, event_type) VALUES
(1,  1, 1,  '2026-11-25', '18:00:00',  8.00, NULL),
(2,  1, 2,  '2026-11-25', '21:00:00',  9.00, NULL),
(3,  2, 3,  '2026-11-26', '15:00:00',  6.00, NULL),
(4,  2, 4,  '2026-11-26', '20:00:00',  9.00, NULL),
(5,  3, 6,  '2026-11-27', '19:00:00', 10.00, 'Exclusive'),
(6,  3, 5,  '2026-11-27', '22:30:00',  7.00, NULL),
(7,  4, 7,  '2026-11-28', '18:30:00',  9.50, 'Premiere'),
(8,  1, 8,  '2026-11-28', '14:00:00',  6.00, NULL),
(9,  2, 9,  '2026-11-29', '17:00:00',  7.00, NULL),
(10, 4, 10, '2026-11-29', '12:00:00',  5.00, NULL);

INSERT INTO Customer (customer_id, name, phone, email) VALUES
(1,  'Arta Krasniqi',     '+383 44 100 201', 'arta.krasniqi@example.com'),
(2,  'Blerim Gashi',      '+383 44 100 202', 'blerim.gashi@example.com'),
(3,  'Drita Berisha',     '+383 45 100 203', 'drita.berisha@example.com'),
(4,  'Fatos Hoxha',       '+383 45 100 204', 'fatos.hoxha@example.com'),
(5,  'Gentiana Rama',     '+383 49 100 205', 'gentiana.rama@example.com'),
(6,  'Ilir Morina',       '+383 49 100 206', 'ilir.morina@example.com'),
(7,  'Jeta Shala',        '+383 44 100 207', 'jeta.shala@example.com'),
(8,  'Kushtrim Bytyqi',   '+383 45 100 208', 'kushtrim.bytyqi@example.com'),
(9,  'Lirie Kelmendi',    '+383 49 100 209', 'lirie.kelmendi@example.com'),
(10, 'Mentor Zeqiri',     '+383 44 100 210', 'mentor.zeqiri@example.com');

INSERT INTO FavoriteGenre (customer_id, genre_id) VALUES
(1, 1), (1, 2), (2, 1), (3, 2), (4, 3),
(5, 4), (6, 3), (7, 5), (8, 6), (9, 2);

INSERT INTO Invoice (invoice_id, customer_id, invoice_date, discount_percent, total_amount) VALUES
(1, 1, '2026-10-28 10:15:00',  0.00, 16.00),
(2, 2, '2026-11-05 18:40:00', 10.00, 32.40),   -- zbritje grupi (4 bileta)
(3, 3, '2026-11-08 12:05:00',  0.00,  9.00),
(4, 4, '2026-11-10 16:30:00',  0.00, 10.00),
(5, 5, '2026-11-12 19:20:00',  0.00,  9.50),
(6, 6, '2026-11-15 09:50:00',  0.00,  6.00);

INSERT INTO Ticket (ticket_id, screening_id, customer_id, invoice_id, seat_number, price) VALUES
(1,  1, 1, 1, 'A5',  8.00),
(2,  1, 1, 1, 'A6',  8.00),
(3,  2, 2, 2, 'B1',  9.00),
(4,  2, 2, 2, 'B2',  9.00),
(5,  2, 2, 2, 'B3',  9.00),
(6,  2, 2, 2, 'B4',  9.00),
(7,  4, 3, 3, 'C3',  9.00),
(8,  5, 4, 4, 'D7', 10.00),
(9,  7, 5, 5, 'E2',  9.50),
(10, 3, 6, 6, 'F1',  6.00);

INSERT INTO Staff (staff_id, name, position, salary) VALUES
(1, 'Agron Dervishi',   'Menaxher',    1200.00),
(2, 'Besa Kastrati',    'Projektues',   800.00),
(3, 'Valon Ahmeti',     'Projektues',   800.00),
(4, 'Teuta Mehmeti',    'Arkëtar',      600.00),
(5, 'Ardit Sylejmani',  'Shoqërues',    550.00),
(6, 'Mirlinda Gjoka',   'Shoqërues',    550.00),
(7, 'Shpend Rexhepi',   'Teknik',       900.00),
(8, 'Rina Haziri',      'Arkëtar',      600.00);

INSERT INTO ScreeningStaff (screening_id, staff_id) VALUES
(1, 2), (1, 5), (2, 3), (2, 6), (3, 2),
(4, 3), (5, 2), (5, 7), (7, 3), (7, 1);

INSERT INTO Feedback (feedback_id, customer_id, movie_id, rating, comment_text, feedback_date) VALUES
(1,  1,  1, 5, 'Film i shkëlqyer, skenar shumë i mirë.',        '2026-09-14'),
(2,  2,  2, 5, 'Muzika dhe pamjet janë të jashtëzakonshme.',    '2026-09-20'),
(3,  3,  4, 5, 'Një nga filmat më të mirë që kam parë.',        '2026-10-02'),
(4,  4,  3, 4, 'Interpretim shumë i mirë i aktorëve.',          '2026-10-05'),
(5,  5,  5, 3, 'Interesant, por disi i rëndë.',                 '2026-10-09'),
(6,  6,  1, 4, 'Ide shumë origjinale.',                         '2026-10-12'),
(7,  7,  2, 4, 'Më pëlqeu, por ishte pak i gjatë.',             '2026-10-18'),
(8,  8,  6, 3, 'Shumë dialog, ritëm i ngadaltë.',               '2026-10-25'),
(9,  9,  9, 5, 'Histori që të prek, e rekomandoj.',             '2026-11-01'),
(10, 10, 1, 3, 'Pjesa e mesit ishte e ngatërruar.',             '2026-11-03');

INSERT INTO Equipment (equipment_id, hall_id, type, name, last_maintenance, next_maintenance) VALUES
(1, 1, 'Projektor', 'Projektori i Sallës 1',      '2026-06-10', '2026-12-10'),
(2, 1, 'Zë',        'Sistemi i zërit i Sallës 1', '2026-06-10', '2026-12-10'),
(3, 2, 'Projektor', 'Projektori i Sallës 2',      '2026-07-02', '2027-01-02'),
(4, 2, 'Zë',        'Sistemi i zërit i Sallës 2', '2026-07-02', '2027-01-02'),
(5, 3, 'Projektor', 'Projektori i Sallës VIP',    '2026-05-20', '2026-11-30'),
(6, 3, 'Zë',        'Sistemi i zërit i Sallës VIP','2026-05-20', '2026-11-30'),
(7, 4, 'Projektor', 'Projektori i Sallës Premium','2026-08-15', '2027-02-15'),
(8, 4, 'Zë',        'Sistemi i zërit i Sallës Premium','2026-08-15', '2027-02-15');

INSERT INTO EquipmentIssue (issue_id, equipment_id, reported_date, description, status) VALUES
(1, 1, '2026-10-12', 'Ngjyra e zbehtë në imazhin e projektorit',   'Resolved'),
(2, 4, '2026-11-02', 'Zhurmë në altoparlantin e majtë',            'Open'),
(3, 5, '2026-11-10', 'Projektori mbinxehet pas dy orësh',          'Open'),
(4, 2, '2026-09-21', 'Shkëputje e sinjalit audio',                 'Resolved'),
(5, 7, '2026-11-15', 'Imazh i prerë në skajin e ekranit',          'Open'),
(6, 3, '2026-08-30', 'Zëvendësim i llambës së projektorit',        'Resolved');

-- ---------------------------------------------------------------------
-- PJESA 4: ALTER / UPDATE / DELETE
-- ---------------------------------------------------------------------

-- (a) shtimi i nje fushe ne tabelen Movie
ALTER TABLE Movie ADD COLUMN language VARCHAR(30) NOT NULL DEFAULT 'Anglisht';

-- (b) perditesimi i te dhenave
UPDATE Movie     SET language = 'Koreanisht' WHERE movie_id = 4;     -- Parasite
UPDATE Screening SET ticket_price = 6.50     WHERE screening_id = 8; -- cmim i ri matine

-- (c) fshirja e nje rreshti
DELETE FROM EquipmentIssue WHERE issue_id = 6;
