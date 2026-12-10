-- =====================================================================
-- Pyetesoret.sql  |  Projekti 10: Cinema Ticket Booking System
-- Pjesa 3: pyetesoret (ekzekutohet pasi te jete ekzekutuar Skripta.sql)
-- =====================================================================

USE cinema_db;

-- ---------------------------------------------------------------------
-- Q1: nje tabele
-- Filmat me kohezgjatje mbi 150 minuta
-- ---------------------------------------------------------------------
SELECT movie_id, title, release_date, duration_min
FROM Movie
WHERE duration_min > 150
ORDER BY duration_min DESC;

-- ---------------------------------------------------------------------
-- Q2: dy tabela
-- Lista e filmave me zhanrin perkates
-- ---------------------------------------------------------------------
SELECT m.title, g.name AS genre, m.release_date
FROM Movie m
JOIN Genre g ON m.genre_id = g.genre_id
ORDER BY g.name, m.title;

-- ---------------------------------------------------------------------
-- Q3: dy tabela + GROUP BY, HAVING, COUNT
-- Sallat me te pakten 3 shfaqje te planifikuara
-- ---------------------------------------------------------------------
SELECT h.name AS hall, COUNT(*) AS num_screenings
FROM Hall h
JOIN Screening s ON s.hall_id = h.hall_id
GROUP BY h.hall_id, h.name
HAVING COUNT(*) >= 3
ORDER BY num_screenings DESC, h.name;

-- ---------------------------------------------------------------------
-- Q4: tri tabela + GROUP BY, HAVING, COUNT, SUM
-- Kerkesa #9 (filmat popullore sipas biletave) dhe #15 (te ardhurat per film)
-- Biletat e shitura dhe te ardhurat per film (vetem filmat me >= 2 bileta)
-- ---------------------------------------------------------------------
SELECT m.title,
       COUNT(t.ticket_id) AS tickets_sold,
       SUM(t.price)       AS revenue
FROM Ticket t
JOIN Screening s ON t.screening_id = s.screening_id
JOIN Movie m     ON s.movie_id = m.movie_id
GROUP BY m.movie_id, m.title
HAVING COUNT(t.ticket_id) >= 2
ORDER BY revenue DESC;

-- ---------------------------------------------------------------------
-- Q5: tri tabela + GROUP BY, HAVING, AVG, COUNT
-- Kerkesa #16 (vleresimet e klienteve per filmat)
-- Filmat me vleresim mesatar >= 4 nga te pakten 2 klientë
-- ---------------------------------------------------------------------
SELECT m.title,
       g.name          AS genre,
       COUNT(*)        AS num_reviews,
       AVG(f.rating)   AS avg_rating
FROM Feedback f
JOIN Movie m ON f.movie_id = m.movie_id
JOIN Genre g ON m.genre_id = g.genre_id
GROUP BY m.movie_id, m.title, g.name
HAVING COUNT(*) >= 2 AND AVG(f.rating) >= 4
ORDER BY avg_rating DESC;

-- ---------------------------------------------------------------------
-- Q6: tri tabela + GROUP BY, HAVING, COUNT, SUM
-- Klientet qe kane blere te pakten 2 bileta, me shumen e shpenzuar
-- ---------------------------------------------------------------------
SELECT c.name,
       COUNT(DISTINCT i.invoice_id) AS num_invoices,
       COUNT(t.ticket_id)           AS num_tickets,
       SUM(t.price)                 AS total_spent
FROM Customer c
JOIN Invoice i ON i.customer_id = c.customer_id
JOIN Ticket t  ON t.invoice_id  = i.invoice_id
GROUP BY c.customer_id, c.name
HAVING COUNT(t.ticket_id) >= 2
ORDER BY total_spent DESC;

-- ---------------------------------------------------------------------
-- Q7: me shume se tri tabela (5) + GROUP BY, HAVING, COUNT, SUM
-- Kerkesa #20 (raporti mujor i shitjes se biletave sipas zhanrit)
-- Raporti mujor i shitjes se biletave sipas zhanrit
-- ---------------------------------------------------------------------
SELECT DATE_FORMAT(i.invoice_date, '%Y-%m') AS month,
       g.name                               AS genre,
       COUNT(t.ticket_id)                   AS tickets_sold,
       SUM(t.price)                         AS revenue
FROM Ticket t
JOIN Invoice i   ON t.invoice_id   = i.invoice_id
JOIN Screening s ON t.screening_id = s.screening_id
JOIN Movie m     ON s.movie_id     = m.movie_id
JOIN Genre g     ON m.genre_id     = g.genre_id
GROUP BY DATE_FORMAT(i.invoice_date, '%Y-%m'), g.name
HAVING SUM(t.price) > 5
ORDER BY month, revenue DESC;
