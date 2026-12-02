-- ============================================================================
-- Лабораторна робота № 5. Варіант 66: платформа оренди житла
-- Stored programs in MySQL: тригери, збережені процедури, функція, курсор
-- База даних: rental_platform | MySQL 8.0+
-- Перед запуском потрібно виконати Lab_3/Lab_3.sql (він створює базу й дані).
-- Скрипт можна запускати повторно.
-- ============================================================================

USE rental_platform;

DROP TRIGGER IF EXISTS trg_maintenance_before_insert;
DROP TRIGGER IF EXISTS trg_maintenance_before_update;
DROP TRIGGER IF EXISTS trg_properties_before_delete;
DROP TRIGGER IF EXISTS trg_properties_before_update;
DROP TRIGGER IF EXISTS trg_users_phone_before_insert;
DROP TRIGGER IF EXISTS trg_users_phone_before_update;
DROP TRIGGER IF EXISTS trg_property_types_before_delete;
DROP TRIGGER IF EXISTS trg_users_after_delete;
DROP PROCEDURE IF EXISTS sp_insert_user;
DROP PROCEDURE IF EXISTS sp_add_amenity_to_property;
DROP PROCEDURE IF EXISTS sp_insert_noname_amenities;
DROP PROCEDURE IF EXISTS sp_show_price_stats;
DROP PROCEDURE IF EXISTS sp_split_cities_randomly;
DROP FUNCTION IF EXISTS fn_property_price_stat;
DROP TABLE IF EXISTS maintenance_requests;
DROP TABLE IF EXISTS users_delete_log;

-- ============================================================================
-- ЗАВДАННЯ 1. Додаткова таблиця, зв'язана з properties зв'язком 1:M.
-- Фізичного зовнішнього ключа немає: цілісність забезпечують тригери.
-- ============================================================================

-- Заявки на ремонт і обслуговування житла: одне житло — багато заявок.
CREATE TABLE maintenance_requests (
  request_id  BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  property_id BIGINT UNSIGNED NOT NULL,          -- посилання на properties, без FOREIGN KEY
  title       VARCHAR(160) NOT NULL,
  description VARCHAR(500),
  status      ENUM('new','in_progress','done') NOT NULL DEFAULT 'new',
  created_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_maintenance_property (property_id)
) ENGINE=InnoDB;

DELIMITER //

-- Не можна додати заявку для житла, якого не існує.
CREATE TRIGGER trg_maintenance_before_insert
BEFORE INSERT ON maintenance_requests
FOR EACH ROW
BEGIN
  IF NOT EXISTS (SELECT 1 FROM properties WHERE property_id = NEW.property_id) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Integrity error: property_id does not exist in properties';
  END IF;
END//

-- Не можна перенести заявку на житло, якого не існує.
CREATE TRIGGER trg_maintenance_before_update
BEFORE UPDATE ON maintenance_requests
FOR EACH ROW
BEGIN
  IF NEW.property_id <> OLD.property_id
     AND NOT EXISTS (SELECT 1 FROM properties WHERE property_id = NEW.property_id) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Integrity error: property_id does not exist in properties';
  END IF;
END//

-- Не можна видалити житло, для якого є заявки (аналог ON DELETE RESTRICT).
CREATE TRIGGER trg_properties_before_delete
BEFORE DELETE ON properties
FOR EACH ROW
BEGIN
  IF EXISTS (SELECT 1 FROM maintenance_requests WHERE property_id = OLD.property_id) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Integrity error: property has maintenance requests and cannot be deleted';
  END IF;
END//

-- Не можна змінити property_id житла, на яке посилаються заявки (аналог ON UPDATE RESTRICT).
CREATE TRIGGER trg_properties_before_update
BEFORE UPDATE ON properties
FOR EACH ROW
BEGIN
  IF NEW.property_id <> OLD.property_id
     AND EXISTS (SELECT 1 FROM maintenance_requests WHERE property_id = OLD.property_id) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Integrity error: property_id is used in maintenance_requests and cannot be changed';
  END IF;
END//

DELIMITER ;

INSERT INTO maintenance_requests (property_id, title, description, status, created_at) VALUES
  (1, 'Leaking tap', 'Kitchen tap is dripping', 'done', '2026-09-10 10:00:00'),
  (1, 'Wi-Fi router', 'Router restarts every evening', 'in_progress', '2026-11-20 18:30:00'),
  (2, 'Air conditioner', 'Annual cleaning of the air conditioner', 'done', '2026-08-25 09:00:00'),
  (3, 'Pool filter', 'Replace the pool filter', 'new', '2026-11-28 12:00:00'),
  (4, 'Chimney', 'Chimney cleaning before winter', 'done', '2026-10-15 11:00:00'),
  (5, 'Balcony door', 'Door handle is broken', 'in_progress', '2026-11-18 14:20:00'),
  (6, 'Lamp', 'Replace the ceiling lamp', 'done', '2026-11-06 16:00:00'),
  (7, 'Renovation', 'Bathroom renovation', 'in_progress', '2026-12-01 08:00:00'),
  (8, 'Garden', 'Trim the garden trees', 'new', '2026-11-30 10:00:00'),
  (10, 'Heating', 'Boiler inspection', 'new', '2026-11-29 13:00:00');

-- ============================================================================
-- ЗАВДАННЯ 2. Збережені процедури, функція, курсор
-- ============================================================================

DELIMITER //

-- 2a. Параметризована вставка нового запису в таблицю users.
CREATE PROCEDURE sp_insert_user (
  IN p_full_name VARCHAR(120),
  IN p_email     VARCHAR(190),
  IN p_phone     VARCHAR(30),
  IN p_role      VARCHAR(20)
)
BEGIN
  INSERT INTO users (full_name, email, phone, role)
  VALUES (p_full_name, p_email, p_phone, p_role);

  SELECT user_id, full_name, email, phone, role, created_at
  FROM users
  WHERE user_id = LAST_INSERT_ID();
END//

-- 2b. Зв'язок M:M: вставка рядка в стикувальну таблицю property_amenities
--     за реальними значеннями — назвою житла і назвою зручності.
CREATE PROCEDURE sp_add_amenity_to_property (
  IN p_property_title VARCHAR(160),
  IN p_amenity_name   VARCHAR(80)
)
BEGIN
  DECLARE v_property_id BIGINT UNSIGNED;
  DECLARE v_amenity_id  SMALLINT UNSIGNED;

  SELECT MIN(property_id) INTO v_property_id FROM properties WHERE title = p_property_title;
  SELECT amenity_id INTO v_amenity_id FROM amenities WHERE amenity_name = p_amenity_name;

  IF v_property_id IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Property with this title was not found';
  END IF;
  IF v_amenity_id IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Amenity with this name was not found';
  END IF;
  IF EXISTS (SELECT 1 FROM property_amenities
             WHERE property_id = v_property_id AND amenity_id = v_amenity_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This property already has this amenity';
  END IF;

  INSERT INTO property_amenities (property_id, amenity_id)
  VALUES (v_property_id, v_amenity_id);

  SELECT p.property_id, p.title, a.amenity_id, a.amenity_name
  FROM property_amenities pa
  JOIN properties p ON p.property_id = pa.property_id
  JOIN amenities a  ON a.amenity_id = pa.amenity_id
  WHERE pa.property_id = v_property_id
  ORDER BY a.amenity_id;
END//

-- 2c. Пакет: вставка 10 рядків у таблицю amenities у форматі Noname+№.
--     Нумерація продовжується з останнього наявного номера,
--     тому повторний запуск додає наступні 10 рядків.
CREATE PROCEDURE sp_insert_noname_amenities ()
BEGIN
  DECLARE v_start INT;
  DECLARE v_i INT DEFAULT 1;

  SELECT COALESCE(MAX(CAST(SUBSTRING(amenity_name, 7) AS UNSIGNED)), 0) INTO v_start
  FROM amenities
  WHERE amenity_name REGEXP '^Noname[0-9]+$';

  WHILE v_i <= 10 DO
    INSERT INTO amenities (amenity_name) VALUES (CONCAT('Noname', v_start + v_i));
    SET v_i = v_i + 1;
  END WHILE;

  SELECT amenity_id, amenity_name
  FROM amenities
  WHERE amenity_name REGEXP '^Noname[0-9]+$'
  ORDER BY amenity_id DESC
  LIMIT 10;
END//

-- 2d. Користувацька функція: Max, Min, Sum або Avg для стовпця
--     price_per_night таблиці properties.
CREATE FUNCTION fn_property_price_stat (p_kind VARCHAR(3))
RETURNS DECIMAL(12,2)
READS SQL DATA
BEGIN
  DECLARE v_result DECIMAL(12,2);

  CASE UPPER(p_kind)
    WHEN 'MAX' THEN SELECT MAX(price_per_night) INTO v_result FROM properties;
    WHEN 'MIN' THEN SELECT MIN(price_per_night) INTO v_result FROM properties;
    WHEN 'SUM' THEN SELECT SUM(price_per_night) INTO v_result FROM properties;
    WHEN 'AVG' THEN SELECT AVG(price_per_night) INTO v_result FROM properties;
    ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unknown statistic: use MAX, MIN, SUM or AVG';
  END CASE;

  RETURN v_result;
END//

--     Процедура, яка викликає цю функцію в SELECT.
CREATE PROCEDURE sp_show_price_stats ()
BEGIN
  SELECT fn_property_price_stat('MAX') AS max_price,
         fn_property_price_stat('MIN') AS min_price,
         fn_property_price_stat('SUM') AS sum_price,
         fn_property_price_stat('AVG') AS avg_price;
END//

-- 2e (варіант i). Процедура з курсором: динамічно створює 2 таблиці зі штампом
--     часу в імені, структура яких ідентична таблиці cities, і порядково
--     випадковим чином копіює рядки cities в одну або в іншу таблицю.
CREATE PROCEDURE sp_split_cities_randomly ()
BEGIN
  DECLARE v_done INT DEFAULT 0;
  DECLARE v_city_id INT UNSIGNED;
  DECLARE v_stamp VARCHAR(30);
  DECLARE v_table_a VARCHAR(64);
  DECLARE v_table_b VARCHAR(64);
  DECLARE v_target VARCHAR(64);

  DECLARE cur_cities CURSOR FOR SELECT city_id FROM cities ORDER BY city_id;
  DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

  SET v_stamp   = DATE_FORMAT(NOW(6), '%Y%m%d_%H%i%s_%f');
  SET v_table_a = CONCAT('cities_a_', v_stamp);
  SET v_table_b = CONCAT('cities_b_', v_stamp);

  SET @sql_text = CONCAT('CREATE TABLE ', v_table_a, ' LIKE cities');
  PREPARE stmt FROM @sql_text; EXECUTE stmt; DEALLOCATE PREPARE stmt;
  SET @sql_text = CONCAT('CREATE TABLE ', v_table_b, ' LIKE cities');
  PREPARE stmt FROM @sql_text; EXECUTE stmt; DEALLOCATE PREPARE stmt;

  OPEN cur_cities;
  read_loop: LOOP
    FETCH cur_cities INTO v_city_id;
    IF v_done = 1 THEN
      LEAVE read_loop;
    END IF;

    SET v_target = IF(RAND() < 0.5, v_table_a, v_table_b);
    SET @sql_text = CONCAT('INSERT INTO ', v_target, ' SELECT * FROM cities WHERE city_id = ?');
    SET @row_id = v_city_id;
    PREPARE stmt FROM @sql_text; EXECUTE stmt USING @row_id; DEALLOCATE PREPARE stmt;
  END LOOP;
  CLOSE cur_cities;

  SET @sql_text = CONCAT(
    'SELECT ''', v_table_a, ''' AS table_name, COUNT(*) AS row_count, ',
    'GROUP_CONCAT(city_name ORDER BY city_id SEPARATOR '', '') AS cities FROM ', v_table_a,
    ' UNION ALL ',
    'SELECT ''', v_table_b, ''', COUNT(*), ',
    'GROUP_CONCAT(city_name ORDER BY city_id SEPARATOR '', '') FROM ', v_table_b);
  PREPARE stmt FROM @sql_text; EXECUTE stmt; DEALLOCATE PREPARE stmt;
END//

DELIMITER ;

-- ============================================================================
-- ЗАВДАННЯ 3. Три довільні тригери
-- ============================================================================

-- Таблиця-журнал для тригера 3.3.
CREATE TABLE users_delete_log (
  log_id     BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id    BIGINT UNSIGNED NOT NULL,
  full_name  VARCHAR(120) NOT NULL,
  email      VARCHAR(190) NOT NULL,
  role       VARCHAR(20) NOT NULL,
  deleted_by VARCHAR(120) NOT NULL,
  deleted_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

DELIMITER //

-- 3.1. Значення стовпця users.phone не може закінчуватися двома нулями.
CREATE TRIGGER trg_users_phone_before_insert
BEFORE INSERT ON users
FOR EACH ROW
BEGIN
  IF NEW.phone LIKE '%00' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Phone number cannot end with two zeros';
  END IF;
END//

CREATE TRIGGER trg_users_phone_before_update
BEFORE UPDATE ON users
FOR EACH ROW
BEGIN
  IF NEW.phone LIKE '%00' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Phone number cannot end with two zeros';
  END IF;
END//

-- 3.2. Заборона видалення рядків з довідника property_types.
CREATE TRIGGER trg_property_types_before_delete
BEFORE DELETE ON property_types
FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Deleting rows from property_types is forbidden';
END//

-- 3.3. Журнал зі штампом часу при видаленні даних з таблиці users.
CREATE TRIGGER trg_users_after_delete
AFTER DELETE ON users
FOR EACH ROW
BEGIN
  INSERT INTO users_delete_log (user_id, full_name, email, role, deleted_by, deleted_at)
  VALUES (OLD.user_id, OLD.full_name, OLD.email, OLD.role, CURRENT_USER(), NOW());
END//

DELIMITER ;

-- ============================================================================
-- Перевірка: створені тригери, процедури та функція.
-- ============================================================================
SELECT trigger_name, event_manipulation AS event, event_object_table AS table_name, action_timing AS timing
FROM information_schema.triggers
WHERE trigger_schema = 'rental_platform'
ORDER BY event_object_table, trigger_name;

SELECT routine_name, routine_type
FROM information_schema.routines
WHERE routine_schema = 'rental_platform'
ORDER BY routine_type, routine_name;
