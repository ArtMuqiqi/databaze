-- =====================================================================
-- Rregullat_shtese.sql  |  Projekti 10: Cinema Ticket Booking System
-- SKEDAR SHTESE (opsional, nuk eshte pjese e 10 pikave te seminarit).
-- Mbulon kerkesat e Projektit 10 qe nuk jane shprehur me tabela/kolona:
--   #8 anulimi i biletave, #11 zbritja per grupe, #17 historiku i rezervimeve,
--   #24 kujtesat per mirembajtje, #25 njoftimet me email per zhanret e preferuara.
-- Ekzekutohet pasi te jete ekzekutuar Skripta.sql.
-- =====================================================================

USE cinema_db;

-- fshirja e objekteve ekzistuese, qe skedari te ekzekutohet disa here
DROP VIEW IF EXISTS v_booking_history;
DROP FUNCTION IF EXISTS fn_group_discount;
DROP PROCEDURE IF EXISTS sp_cancel_ticket;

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
-- ---------------------------------------------------------------------
SELECT c.name, c.email, m.title, s.screening_date, s.start_time
FROM Customer c
JOIN FavoriteGenre fg ON fg.customer_id = c.customer_id
JOIN Movie m          ON m.genre_id     = fg.genre_id
JOIN Screening s      ON s.movie_id     = m.movie_id
WHERE s.screening_date >= CURDATE()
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
-- (fshin biletën; totali i fatures nuk perditesohet automatikisht)
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_cancel_ticket (IN p_ticket_id INT)
BEGIN
    DECLARE v_start DATETIME;

    SELECT TIMESTAMP(s.screening_date, s.start_time)
      INTO v_start
      FROM Ticket t
      JOIN Screening s ON s.screening_id = t.screening_id
     WHERE t.ticket_id = p_ticket_id;

    IF v_start IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Bileta nuk ekziston';
    ELSEIF NOW() > DATE_SUB(v_start, INTERVAL 2 HOUR) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Anulimi lejohet deri 2 ore para shfaqjes';
    ELSE
        DELETE FROM Ticket WHERE ticket_id = p_ticket_id;
    END IF;
END //

DELIMITER ;

-- Thirrje demonstruese:
-- SELECT fn_group_discount(4);        -- 10.00
-- CALL sp_cancel_ticket(10);
