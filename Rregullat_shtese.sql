-- =====================================================================
-- Rregullat_shtese.sql  |  Projekti 10: Cinema Ticket Booking System
-- SKEDAR SHTESE: nuk eshte njera nga 10 pikat e seminarit, por zbaton kerkesat e
-- Projektit 10 qe nuk shprehen me tabela/kolona. Kerkesat e tjera mbulohen te
-- Pyetesoret.sql (#9, #15, #20), Procedurat.txt (#7) dhe Skripta.sql (tabelat).
-- Kerkesat e mbuluara ketu:
--   #8 anulimi i biletave, #11 zbritja per grupe, #17 historiku i rezervimeve,
--   #21 perditesimi i profilit, #24 kujtesat per mirembajtje,
--   #25 njoftimet me email per zhanret e preferuara.
-- =====================================================================

USE cinema_db;

-- fshirja e objekteve ekzistuese, qe skedari te ekzekutohet disa here
DROP VIEW IF EXISTS v_booking_history;
DROP FUNCTION IF EXISTS fn_group_discount;
DROP PROCEDURE IF EXISTS sp_cancel_ticket;
DROP PROCEDURE IF EXISTS sp_update_customer_profile;

-- ---------------------------------------------------------------------
-- #17: Klientet shohin historikun e rezervimeve (pamje / VIEW)
-- Perdorimi:  SELECT * FROM v_booking_history WHERE customer_id = 1;
-- ---------------------------------------------------------------------
CREATE VIEW v_booking_history AS
SELECT c.customer_id,
       c.name AS customer,
       t.ticket_id,
       m.title,
       h.name AS hall,
       s.screening_date,
       s.start_time,
       t.seat_number,
       t.price,
       t.invoice_id
FROM Ticket t
JOIN Customer c  ON c.customer_id  = t.customer_id
JOIN Screening s ON s.screening_id = t.screening_id
JOIN Movie m     ON m.movie_id     = s.movie_id
JOIN Hall h      ON h.hall_id      = s.hall_id;

-- ---------------------------------------------------------------------
-- #24: Kujtesa per mirembajtjen e pajisjeve (brenda 30 diteve)
-- ---------------------------------------------------------------------
SELECT e.equipment_id, h.name AS hall, e.type, e.name, e.next_maintenance,
       DATEDIFF(e.next_maintenance, CURDATE()) AS days_left
FROM Equipment e
JOIN Hall h ON h.hall_id = e.hall_id
WHERE e.next_maintenance BETWEEN CURDATE() AND DATE_ADD(CURDATE(), INTERVAL 30 DAY)
ORDER BY e.next_maintenance;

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
-- #11: Zbritja per grupe: 10% kur blihen te pakten 4 bileta
-- ---------------------------------------------------------------------
CREATE FUNCTION fn_group_discount (p_num_tickets INT)
RETURNS DECIMAL(5,2)
DETERMINISTIC
BEGIN
    RETURN IF(p_num_tickets >= 4, 10.00, 0.00);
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
    DECLARE v_left    INT;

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

        SELECT COUNT(*) INTO v_left FROM Ticket WHERE invoice_id = v_invoice;

        -- zbritja per grupe rivlerësohet; totali rillogaritet nga biletat qe mbeten
        UPDATE Invoice
           SET discount_percent = fn_group_discount(v_left),
               total_amount     = ROUND(
                   COALESCE((SELECT SUM(price) FROM Ticket WHERE invoice_id = v_invoice), 0)
                   * (1 - fn_group_discount(v_left) / 100), 2)
         WHERE invoice_id = v_invoice;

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

-- Thirrja per demonstrim:
-- SELECT * FROM v_booking_history WHERE customer_id = 1;
-- SELECT fn_group_discount(4);        -- 10.00
-- CALL sp_cancel_ticket(10);
-- CALL sp_update_customer_profile(1, '+383 44 999 999', NULL);
