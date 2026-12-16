-- =====================================================================
-- Rregullat_shtese.sql  |  Projekti 10: Cinema Ticket Booking System
-- SKEDAR SHTESE: nuk eshte njera nga 10 pikat e seminarit, por zbaton kerkesat e
-- Projektit 10 qe nuk shprehen vetem me tabela/kolona. Kerkesat e tjera mbulohen te
-- Skripta.sql (tabelat, #22 UNIQUE + trigger), Pyetesoret.sql (#9, #15, #20)
-- dhe Procedurat.txt (#7 fn_available_seats).
-- Kerkesat e mbuluara ketu:
--   #4  bileta me klientin dhe ulesen (v_booking_history)
--   #7  ulëset e lira te nje shfaqjeje (sp_free_seats)
--   #8  anulimi i biletave deri 2 ore para shfaqjes (sp_cancel_ticket)
--   #9, #15  filmat me te shitur dhe te ardhurat per çdo film (v_revenue_by_movie)
--   #10, #11, #19, #22  blerja e biletes: fatura, zbritja per grupe, çmimi i shfaqjes,
--             kontrolli i ulese se zene (sp_book_ticket)
--   #17 historiku i rezervimeve (v_booking_history)
--   #21 perditesimi i profilit (sp_update_customer_profile)
--   #24 kujtesat per mirembajtje (v_maintenance_reminders)
--   #25 njoftimet me email per zhanret e preferuara
-- =====================================================================

USE cinema_db;

-- fshirja e objekteve ekzistuese, qe skedari te ekzekutohet disa here
DROP VIEW IF EXISTS v_booking_history;
DROP VIEW IF EXISTS v_revenue_by_movie;
DROP VIEW IF EXISTS v_maintenance_reminders;
DROP FUNCTION IF EXISTS fn_group_discount;
DROP PROCEDURE IF EXISTS sp_recalc_invoice;
DROP PROCEDURE IF EXISTS sp_free_seats;
DROP PROCEDURE IF EXISTS sp_book_ticket;
DROP PROCEDURE IF EXISTS sp_cancel_ticket;
DROP PROCEDURE IF EXISTS sp_update_customer_profile;

-- ---------------------------------------------------------------------
-- #4 dhe #17: Bileta me klientin, shfaqjen, ulesen dhe çmimin;
-- klienti sheh historikun e rezervimeve.
-- Klienti merret nga fatura, ulesja nga tabela Seat (p.sh. 'A5').
-- Perdorimi:  SELECT * FROM v_booking_history WHERE customer_id = 1;
-- ---------------------------------------------------------------------
CREATE VIEW v_booking_history AS
SELECT t.ticket_id,
       t.screening_id,
       c.customer_id,
       c.name                           AS customer,
       m.title,
       h.name                           AS hall,
       s.screening_date,
       s.start_time,
       CONCAT(se.seat_row, se.seat_no)  AS seat,
       t.price,
       t.invoice_id
FROM Ticket t
JOIN Invoice i   ON i.invoice_id   = t.invoice_id
JOIN Customer c  ON c.customer_id  = i.customer_id
JOIN Screening s ON s.screening_id = t.screening_id
JOIN Movie m     ON m.movie_id     = s.movie_id
JOIN Hall h      ON h.hall_id      = s.hall_id
JOIN Seat se     ON se.seat_id     = t.seat_id;

-- ---------------------------------------------------------------------
-- #9 dhe #15: Te gjithe filmat me biletat e shitura dhe te ardhurat.
-- gross_revenue = shuma e çmimeve te biletave;
-- net_revenue   = pas zbritjes per grupe te fatures.
-- Filmat pa bileta shfaqen me 0 (LEFT JOIN).
-- ---------------------------------------------------------------------
CREATE VIEW v_revenue_by_movie AS
SELECT m.movie_id,
       m.title,
       COUNT(t.ticket_id)                                          AS tickets_sold,
       COALESCE(SUM(t.price), 0)                                   AS gross_revenue,
       COALESCE(ROUND(SUM(t.price * (1 - i.discount_percent / 100)), 2), 0) AS net_revenue
FROM Movie m
LEFT JOIN Screening s ON s.movie_id     = m.movie_id
LEFT JOIN Ticket t    ON t.screening_id = s.screening_id
LEFT JOIN Invoice i   ON i.invoice_id   = t.invoice_id
GROUP BY m.movie_id, m.title;

-- ---------------------------------------------------------------------
-- #24: Kujtesa per mirembajtjen e pajisjeve:
-- pajisjet me afat te kaluar dhe ato qe skadojne brenda 30 diteve.
-- ---------------------------------------------------------------------
CREATE VIEW v_maintenance_reminders AS
SELECT e.equipment_id,
       h.name                                   AS hall,
       e.type,
       e.name,
       e.next_maintenance,
       DATEDIFF(e.next_maintenance, CURDATE())  AS days_left,
       IF(e.next_maintenance < CURDATE(), 'Me vonese', 'Se shpejti') AS reminder
FROM Equipment e
JOIN Hall h ON h.hall_id = e.hall_id
WHERE e.next_maintenance <= DATE_ADD(CURDATE(), INTERVAL 30 DAY);

SELECT * FROM v_maintenance_reminders ORDER BY next_maintenance;

-- ---------------------------------------------------------------------
-- #25: Marresit e email-it per shfaqjet e ardhshme te zhanreve te preferuara
-- Te dhenat e demonstrimit jane shfaqje nga 25-29.11.2026, prandaj data
-- referuese fiksohet. Ne perdorim real: SET @data_referuese = CURDATE();
-- ---------------------------------------------------------------------
SET @data_referuese = '2026-11-26';

SELECT c.name, c.email, m.title, s.screening_date, s.start_time
FROM Customer c
JOIN FavoriteGenre fg ON fg.customer_id = c.customer_id
JOIN Movie m          ON m.genre_id     = fg.genre_id
JOIN Screening s      ON s.movie_id     = m.movie_id
WHERE s.screening_date >= @data_referuese
ORDER BY c.name, s.screening_date, s.start_time;

DELIMITER //

-- ---------------------------------------------------------------------
-- #11: Zbritja per grupe: 10% kur blihen te pakten 4 bileta me nje fature
-- ---------------------------------------------------------------------
CREATE FUNCTION fn_group_discount (p_num_tickets INT)
RETURNS DECIMAL(5,2)
DETERMINISTIC
BEGIN
    RETURN IF(p_num_tickets >= 4, 10.00, 0.00);
END //

-- ---------------------------------------------------------------------
-- #10, #11: Rillogaritja e fatures nga biletat e saj:
-- zbritja varet nga numri i biletave, totali = shuma e biletave minus zbritja.
-- Perdoret nga sp_book_ticket dhe sp_cancel_ticket.
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_recalc_invoice (IN p_invoice_id INT)
BEGIN
    DECLARE v_count INT;
    DECLARE v_sum   DECIMAL(8,2);

    SELECT COUNT(*), COALESCE(SUM(price), 0)
      INTO v_count, v_sum
      FROM Ticket
     WHERE invoice_id = p_invoice_id;

    UPDATE Invoice
       SET discount_percent = fn_group_discount(v_count),
           total_amount     = ROUND(v_sum * (1 - fn_group_discount(v_count) / 100), 2)
     WHERE invoice_id = p_invoice_id;
END //

-- ---------------------------------------------------------------------
-- #7: Ulëset e lira te nje shfaqjeje (ulëset e salles pa bilete per ate shfaqje)
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_free_seats (IN p_screening_id INT)
BEGIN
    SELECT se.seat_id, se.seat_row, se.seat_no
      FROM Screening s
      JOIN Seat se ON se.hall_id = s.hall_id
     WHERE s.screening_id = p_screening_id
       AND NOT EXISTS (SELECT 1
                         FROM Ticket t
                        WHERE t.screening_id = s.screening_id
                          AND t.seat_id      = se.seat_id)
     ORDER BY se.seat_row, se.seat_no;
END //

-- ---------------------------------------------------------------------
-- #10, #11, #19, #22: Blerja e nje bilete
--   p_invoice_id = NULL  -> krijohet fature e re dhe kthehet numri i saj
--   p_invoice_id = numer -> bileta shtohet ne te njejten fature (blerje ne grup)
-- Çmimi merret nga shfaqja (çmimi sipas ores, #19); ulesja duhet te jete
-- ne sallen e shfaqjes dhe e lire (#22); fatura rillogaritet me zbritjen (#11).
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_book_ticket (INOUT p_invoice_id   INT,
                                 IN    p_customer_id  INT,
                                 IN    p_screening_id INT,
                                 IN    p_seat_row     CHAR(1),
                                 IN    p_seat_no      INT)
BEGIN
    DECLARE v_start  DATETIME;
    DECLARE v_hall   INT;
    DECLARE v_price  DECIMAL(6,2);
    DECLARE v_seat   INT;
    DECLARE v_ticket INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SELECT TIMESTAMP(screening_date, start_time), hall_id, ticket_price
      INTO v_start, v_hall, v_price
      FROM Screening
     WHERE screening_id = p_screening_id;

    SELECT seat_id
      INTO v_seat
      FROM Seat
     WHERE hall_id = v_hall AND seat_row = p_seat_row AND seat_no = p_seat_no;

    IF NOT EXISTS (SELECT 1 FROM Customer WHERE customer_id = p_customer_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Klienti nuk ekziston';
    ELSEIF v_start IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Shfaqja nuk ekziston';
    ELSEIF NOW() >= v_start THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Shfaqja ka filluar ose ka kaluar';
    ELSEIF v_seat IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ulesja nuk ekziston ne sallen e shfaqjes';
    ELSEIF EXISTS (SELECT 1 FROM Ticket
                    WHERE screening_id = p_screening_id AND seat_id = v_seat) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ulesja eshte e zene per kete shfaqje';
    ELSEIF p_invoice_id IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM Invoice
                        WHERE invoice_id = p_invoice_id AND customer_id = p_customer_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Fatura nuk i perket ketij klienti';
    END IF;

    START TRANSACTION;

    IF p_invoice_id IS NULL THEN
        INSERT INTO Invoice (customer_id, invoice_date, discount_percent, total_amount)
        VALUES (p_customer_id, NOW(), 0, 0);
        SET p_invoice_id = LAST_INSERT_ID();
    END IF;

    INSERT INTO Ticket (screening_id, invoice_id, seat_id, price)
    VALUES (p_screening_id, p_invoice_id, v_seat, v_price);
    SET v_ticket = LAST_INSERT_ID();

    CALL sp_recalc_invoice(p_invoice_id);

    COMMIT;

    SELECT * FROM v_booking_history WHERE ticket_id = v_ticket;
END //

-- ---------------------------------------------------------------------
-- #8: Anulimi i biletes lejohet vetem deri 2 ore para fillimit te shfaqjes
-- Fshin biletën dhe rillogarit faturën: zbritja per grupe (#11) rivlerësohet sipas
-- numrit te biletave qe mbeten, dhe totali = shuma e biletave minus zbritja.
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_cancel_ticket (IN p_ticket_id INT)
BEGIN
    DECLARE v_start   DATETIME;
    DECLARE v_invoice INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SELECT TIMESTAMP(s.screening_date, s.start_time), t.invoice_id
      INTO v_start, v_invoice
      FROM Ticket t
      JOIN Screening s ON s.screening_id = t.screening_id
     WHERE t.ticket_id = p_ticket_id;

    IF v_start IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Bileta nuk ekziston';
    ELSEIF NOW() > DATE_SUB(v_start, INTERVAL 2 HOUR) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Anulimi lejohet deri 2 ore para shfaqjes';
    ELSE
        START TRANSACTION;

        DELETE FROM Ticket WHERE ticket_id = p_ticket_id;
        CALL sp_recalc_invoice(v_invoice);

        COMMIT;
    END IF;
END //

-- ---------------------------------------------------------------------
-- #21: Klienti perditeson profilin (telefonin dhe/ose email-in)
-- NULL = fusha nuk ndryshon
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_update_customer_profile (IN p_customer_id INT,
                                             IN p_phone       VARCHAR(20),
                                             IN p_email       VARCHAR(100))
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Customer WHERE customer_id = p_customer_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Klienti nuk ekziston';
    END IF;

    UPDATE Customer
       SET phone = COALESCE(p_phone, phone),
           email = COALESCE(p_email, email)
     WHERE customer_id = p_customer_id;
END //

DELIMITER ;

-- ---------------------------------------------------------------------
-- Thirrjet per demonstrim
-- ---------------------------------------------------------------------
-- SELECT * FROM v_booking_history WHERE customer_id = 1;
-- SELECT * FROM v_revenue_by_movie ORDER BY tickets_sold DESC, net_revenue DESC;
-- CALL sp_free_seats(5);                    -- Salla VIP: 39 ulese te lira (D7 e zene)
-- SELECT fn_group_discount(4);              -- 10.00
-- CALL sp_update_customer_profile(1, '+383 44 999 999', NULL);
-- CALL sp_cancel_ticket(10);                -- gabim: shfaqja e 26.11.2026 ka kaluar
--
-- Blerja dhe anulimi. Shfaqjet e te dhenave jane ne nentor 2026, prandaj per
-- demonstrim shfaqja 10 (Shrek, Salla Premium) zhvendoset ne te ardhmen:
-- UPDATE Screening SET screening_date = CURDATE() + INTERVAL 7 DAY WHERE screening_id = 10;
-- SET @fatura = NULL;
-- CALL sp_book_ticket(@fatura, 8, 10, 'C', 4);   -- krijohet fatura e re
-- CALL sp_book_ticket(@fatura, 8, 10, 'C', 5);
-- CALL sp_book_ticket(@fatura, 8, 10, 'C', 6);
-- CALL sp_book_ticket(@fatura, 8, 10, 'C', 7);   -- 4 bileta: zbritje 10%
-- SELECT * FROM Invoice WHERE invoice_id = @fatura;   -- 4 x 5.00 - 10% = 18.00
-- CALL sp_book_ticket(@fatura, 8, 10, 'C', 7);   -- gabim: ulesja eshte e zene
-- CALL sp_book_ticket(@fatura, 8, 10, 'K', 1);   -- gabim: Salla Premium ka rreshtat A-F
-- CALL sp_cancel_ticket(14);                     -- mbeten 3 bileta: zbritja hiqet
-- SELECT * FROM Invoice WHERE invoice_id = @fatura;   -- 3 x 5.00 = 15.00
