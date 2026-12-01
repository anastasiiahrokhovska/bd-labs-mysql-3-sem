-- ============================================================================
-- Лабораторна робота № 3. Варіант 66: платформа оренди житла
-- База даних: rental_platform | MySQL 8.0+
-- Схема у 3НФ, первинні й зовнішні ключі, тестові дані, додаткові індекси.
-- Скрипт можна запускати повторно: таблиці видаляються і створюються заново.
-- ============================================================================

CREATE DATABASE IF NOT EXISTS rental_platform
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE rental_platform;

SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS transactions, payouts, payments, reviews, bookings,
  property_availability, property_photos, property_amenities, properties,
  accounts, amenities, property_types, cities, users;
SET FOREIGN_KEY_CHECKS = 1;

-- 1. Учасники платформи: орендарі, власники житла, адміністратори.
CREATE TABLE users (
  user_id    BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  full_name  VARCHAR(120) NOT NULL,
  email      VARCHAR(190) NOT NULL UNIQUE,
  phone      VARCHAR(30),
  role       ENUM('tenant','landlord','both','admin') NOT NULL DEFAULT 'tenant',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- 2. Довідник міст (країна залежить від міста, тому зберігається тут).
CREATE TABLE cities (
  city_id   INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  city_name VARCHAR(100) NOT NULL,
  country   VARCHAR(80)  NOT NULL DEFAULT 'Ukraine',
  UNIQUE KEY uq_cities_name_country (city_name, country)
) ENGINE=InnoDB;

-- 3. Довідник типів житла.
CREATE TABLE property_types (
  property_type_id SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  type_name        VARCHAR(60) NOT NULL UNIQUE,
  description      VARCHAR(255)
) ENGINE=InnoDB;

-- 4. Довідник зручностей.
CREATE TABLE amenities (
  amenity_id   SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  amenity_name VARCHAR(80) NOT NULL UNIQUE
) ENGINE=InnoDB;

-- 5. Рахунки користувачів і службовий рахунок сервісу (user_id = NULL).
CREATE TABLE accounts (
  account_id   BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id      BIGINT UNSIGNED NULL,
  account_name VARCHAR(120) NOT NULL,
  account_type ENUM('user','service') NOT NULL,
  currency     CHAR(3) NOT NULL DEFAULT 'UAH',
  balance      DECIMAL(12,2) NOT NULL DEFAULT 0,
  CONSTRAINT fk_accounts_user FOREIGN KEY (user_id) REFERENCES users(user_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT chk_accounts_balance CHECK (balance >= 0)
) ENGINE=InnoDB;

-- 6. Житло та його параметри.
CREATE TABLE properties (
  property_id      BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  owner_id         BIGINT UNSIGNED NOT NULL,
  property_type_id SMALLINT UNSIGNED NOT NULL,
  city_id          INT UNSIGNED NOT NULL,
  title            VARCHAR(160) NOT NULL,
  description      TEXT,
  address_line     VARCHAR(190) NOT NULL,
  bedrooms         TINYINT UNSIGNED NOT NULL DEFAULT 1,
  bathrooms        TINYINT UNSIGNED NOT NULL DEFAULT 1,
  max_guests       TINYINT UNSIGNED NOT NULL DEFAULT 2,
  area_sqm         DECIMAL(7,2),
  price_per_night  DECIMAL(10,2) NOT NULL,
  currency         CHAR(3) NOT NULL DEFAULT 'UAH',
  is_active        BOOLEAN NOT NULL DEFAULT TRUE,
  created_at       TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_properties_owner FOREIGN KEY (owner_id) REFERENCES users(user_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_properties_type FOREIGN KEY (property_type_id) REFERENCES property_types(property_type_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_properties_city FOREIGN KEY (city_id) REFERENCES cities(city_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT chk_properties_price  CHECK (price_per_night > 0),
  CONSTRAINT chk_properties_guests CHECK (max_guests > 0),
  CONSTRAINT chk_properties_area   CHECK (area_sqm IS NULL OR area_sqm > 0)
) ENGINE=InnoDB;

-- 7. Стикувальна таблиця зв'язку M:M «житло — зручності».
CREATE TABLE property_amenities (
  property_id BIGINT UNSIGNED NOT NULL,
  amenity_id  SMALLINT UNSIGNED NOT NULL,
  PRIMARY KEY (property_id, amenity_id),
  CONSTRAINT fk_pa_property FOREIGN KEY (property_id) REFERENCES properties(property_id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_pa_amenity FOREIGN KEY (amenity_id) REFERENCES amenities(amenity_id)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 8. Фотографії житла.
CREATE TABLE property_photos (
  photo_id    BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  property_id BIGINT UNSIGNED NOT NULL,
  photo_url   VARCHAR(500) NOT NULL,
  caption     VARCHAR(160),
  is_cover    BOOLEAN NOT NULL DEFAULT FALSE,
  uploaded_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_photos_property FOREIGN KEY (property_id) REFERENCES properties(property_id)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

-- 9. Періоди, коли житло відкрите або закрите для резервування.
CREATE TABLE property_availability (
  availability_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  property_id     BIGINT UNSIGNED NOT NULL,
  available_from  DATE NOT NULL,
  available_to    DATE NOT NULL,
  is_available    BOOLEAN NOT NULL DEFAULT TRUE,
  CONSTRAINT fk_availability_property FOREIGN KEY (property_id) REFERENCES properties(property_id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT chk_availability_dates CHECK (available_to > available_from)
) ENGINE=InnoDB;

-- 10. Заявки на резервування та рішення власника щодо них.
CREATE TABLE bookings (
  booking_id   BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  property_id  BIGINT UNSIGNED NOT NULL,
  tenant_id    BIGINT UNSIGNED NOT NULL,
  check_in     DATE NOT NULL,
  check_out    DATE NOT NULL,
  guests_count TINYINT UNSIGNED NOT NULL DEFAULT 1,
  total_amount DECIMAL(10,2) NOT NULL,
  currency     CHAR(3) NOT NULL DEFAULT 'UAH',
  status       ENUM('pending','confirmed','rejected','cancelled','completed') NOT NULL DEFAULT 'pending',
  requested_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  decided_at   DATETIME,
  CONSTRAINT fk_bookings_property FOREIGN KEY (property_id) REFERENCES properties(property_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_bookings_tenant FOREIGN KEY (tenant_id) REFERENCES users(user_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT chk_bookings_dates  CHECK (check_out > check_in),
  CONSTRAINT chk_bookings_guests CHECK (guests_count > 0),
  CONSTRAINT chk_bookings_amount CHECK (total_amount > 0)
) ENGINE=InnoDB;

-- 11. Відгуки та оцінки. Один відгук на одне бронювання;
--     автор відгуку — орендар із цього бронювання.
CREATE TABLE reviews (
  review_id   BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  booking_id  BIGINT UNSIGNED NOT NULL UNIQUE,
  rating      TINYINT UNSIGNED NOT NULL,
  review_text TEXT,
  created_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_reviews_booking FOREIGN KEY (booking_id) REFERENCES bookings(booking_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT chk_reviews_rating CHECK (rating BETWEEN 1 AND 5)
) ENGINE=InnoDB;

-- 12. Списання коштів з рахунку орендаря на рахунок сервісу.
CREATE TABLE payments (
  payment_id         BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  booking_id         BIGINT UNSIGNED NOT NULL,
  payer_account_id   BIGINT UNSIGNED NOT NULL,
  service_account_id BIGINT UNSIGNED NOT NULL,
  amount             DECIMAL(12,2) NOT NULL,
  currency           CHAR(3) NOT NULL DEFAULT 'UAH',
  status             ENUM('pending','paid','failed','refunded') NOT NULL DEFAULT 'pending',
  paid_at            DATETIME,
  created_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_payments_booking FOREIGN KEY (booking_id) REFERENCES bookings(booking_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_payments_payer FOREIGN KEY (payer_account_id) REFERENCES accounts(account_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_payments_service FOREIGN KEY (service_account_id) REFERENCES accounts(account_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT chk_payments_amount CHECK (amount > 0)
) ENGINE=InnoDB;

-- 13. Переказ коштів із рахунку сервісу власнику житла (за вирахуванням комісії).
CREATE TABLE payouts (
  payout_id          BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  booking_id         BIGINT UNSIGNED NOT NULL UNIQUE,
  service_account_id BIGINT UNSIGNED NOT NULL,
  owner_account_id   BIGINT UNSIGNED NOT NULL,
  gross_amount       DECIMAL(12,2) NOT NULL,
  service_fee        DECIMAL(12,2) NOT NULL DEFAULT 0,
  net_amount         DECIMAL(12,2) NOT NULL,
  currency           CHAR(3) NOT NULL DEFAULT 'UAH',
  status             ENUM('pending','paid','failed') NOT NULL DEFAULT 'pending',
  paid_at            DATETIME,
  created_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_payouts_booking FOREIGN KEY (booking_id) REFERENCES bookings(booking_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_payouts_service FOREIGN KEY (service_account_id) REFERENCES accounts(account_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_payouts_owner FOREIGN KEY (owner_account_id) REFERENCES accounts(account_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT chk_payouts_amounts CHECK (
    gross_amount > 0 AND service_fee >= 0 AND net_amount >= 0
    AND gross_amount = service_fee + net_amount)
) ENGINE=InnoDB;

-- 14. Журнал руху коштів між рахунками.
--     from_account_id = NULL означає поповнення рахунку ззовні.
CREATE TABLE transactions (
  transaction_id   BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  from_account_id  BIGINT UNSIGNED NULL,
  to_account_id    BIGINT UNSIGNED NOT NULL,
  payment_id       BIGINT UNSIGNED NULL,
  payout_id        BIGINT UNSIGNED NULL,
  amount           DECIMAL(12,2) NOT NULL,
  currency         CHAR(3) NOT NULL DEFAULT 'UAH',
  transaction_type ENUM('deposit','booking_payment','owner_payout','refund') NOT NULL,
  status           ENUM('pending','completed','failed') NOT NULL DEFAULT 'pending',
  description      VARCHAR(255),
  created_at       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_transactions_from FOREIGN KEY (from_account_id) REFERENCES accounts(account_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_transactions_to FOREIGN KEY (to_account_id) REFERENCES accounts(account_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_transactions_payment FOREIGN KEY (payment_id) REFERENCES payments(payment_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_transactions_payout FOREIGN KEY (payout_id) REFERENCES payouts(payout_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT chk_transactions_amount CHECK (amount > 0)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------------
-- Тестові дані. Порядок вставки відповідає залежностям зовнішніх ключів.
-- ---------------------------------------------------------------------------
INSERT INTO users (user_id, full_name, email, phone, role) VALUES
  (1, 'Anna Kovalenko', 'anna.k@example.com', '+380501110101', 'landlord'),
  (2, 'Mark Petrenko', 'mark.p@example.com', '+380501110102', 'both'),
  (3, 'Sofia Melnyk', 'sofia.m@example.com', '+380501110103', 'tenant'),
  (4, 'Danylo Shevchenko', 'danylo.s@example.com', '+380501110104', 'tenant'),
  (5, 'Iryna Bondar', 'iryna.b@example.com', '+380501110105', 'landlord'),
  (6, 'Oleh Tkachenko', 'oleh.t@example.com', '+380501110106', 'tenant'),
  (7, 'Maria Savchuk', 'maria.s@example.com', '+380501110107', 'both'),
  (8, 'Andrii Koval', 'andrii.k@example.com', '+380501110108', 'landlord'),
  (9, 'Olena Marchenko', 'olena.m@example.com', '+380501110109', 'tenant'),
  (10, 'Taras Hnatiuk', 'taras.h@example.com', '+380501110110', 'landlord');

INSERT INTO cities (city_id, city_name, country) VALUES
  (1, 'Lviv', 'Ukraine'),
  (2, 'Kyiv', 'Ukraine'),
  (3, 'Odesa', 'Ukraine'),
  (4, 'Yaremche', 'Ukraine'),
  (5, 'Dnipro', 'Ukraine'),
  (6, 'Brovary', 'Ukraine'),
  (7, 'Slavske', 'Ukraine'),
  (8, 'Kharkiv', 'Ukraine'),
  (9, 'Uzhhorod', 'Ukraine'),
  (10, 'Ternopil', 'Ukraine');

INSERT INTO property_types (property_type_id, type_name, description) VALUES
  (1, 'Apartment', 'Apartment in a residential building'),
  (2, 'House', 'Detached house'),
  (3, 'Studio', 'Studio flat'),
  (4, 'Cottage', 'Holiday cottage'),
  (5, 'Room', 'Private room in a shared flat'),
  (6, 'Villa', 'Large villa'),
  (7, 'Townhouse', 'Attached house'),
  (8, 'Guesthouse', 'Guest accommodation'),
  (9, 'Loft', 'Converted open space'),
  (10, 'Chalet', 'Mountain house');

INSERT INTO amenities (amenity_id, amenity_name) VALUES
  (1, 'Wi-Fi'),
  (2, 'Air conditioning'),
  (3, 'Kitchen'),
  (4, 'Parking'),
  (5, 'Washer'),
  (6, 'Workspace'),
  (7, 'Pet friendly'),
  (8, 'Balcony'),
  (9, 'Swimming pool'),
  (10, 'Heating');

-- Баланси відповідають журналу transactions: поповнення − оплати + повернення + виплати.
INSERT INTO accounts (account_id, user_id, account_name, account_type, balance) VALUES
  (1, 1, 'Anna account', 'user', 8730),
  (2, 2, 'Mark account', 'user', 6750),
  (3, 3, 'Sofia account', 'user', 11800),
  (4, 4, 'Danylo account', 'user', 15900),
  (5, 5, 'Iryna account', 'user', 8640),
  (6, 6, 'Oleh account', 'user', 19200),
  (7, 7, 'Maria account', 'user', 12600),
  (8, 8, 'Andrii account', 'user', 10080),
  (9, 9, 'Olena account', 'user', 19600),
  (10, 10, 'Taras account', 'user', 0),
  (11, NULL, 'Platform service account', 'service', 26700);

INSERT INTO properties (property_id, owner_id, property_type_id, city_id, title, description, address_line, bedrooms, bathrooms, max_guests, area_sqm, price_per_night, is_active) VALUES
  (1, 1, 1, 1, 'Lviv Apartment', 'Near the city centre', '12 Shevchenka St', 2, 1, 4, 58, 1800, 1),
  (2, 2, 3, 2, 'Kyiv Studio', 'Modern studio with a workspace', '8 Khreshchatyk St', 1, 1, 2, 34, 1500, 1),
  (3, 5, 2, 3, 'Odesa House', 'Family holiday home', '21 Dacha Kovalevskoho St', 3, 2, 6, 110, 3200, 1),
  (4, 7, 4, 4, 'Carpathian Cottage', 'Mountain views', '5 Hutsulska St', 2, 1, 5, 75, 2800, 1),
  (5, 8, 1, 5, 'Dnipro Flat', 'River view', '17 Naberezhna St', 2, 1, 4, 62, 2000, 1),
  (6, 1, 5, 1, 'Lviv Room', 'Room in a shared apartment', '44 Franka St', 1, 1, 1, 18, 700, 1),
  (7, 5, 3, 3, 'Odesa Studio', 'Near the sea, closed for renovation', '9 Lanzheronivska St', 1, 1, 2, 29, 1300, 0),
  (8, 2, 2, 6, 'Brovary House', 'House with a small garden', '3 Lisova St', 3, 2, 6, 125, 2500, 1),
  (9, 10, 3, 1, 'Lviv Studio', 'Compact studio near the railway station', '7 Horodotska St', 1, 1, 2, 27, 1200, 1),
  (10, 8, 10, 7, 'Mountain Chalet', 'Wooden chalet', '2 Hirska St', 3, 2, 6, 105, 3600, 1);

INSERT INTO property_amenities (property_id, amenity_id) VALUES
  (1, 1),
  (1, 3),
  (1, 5),
  (1, 10),
  (2, 1),
  (2, 2),
  (2, 6),
  (3, 1),
  (3, 3),
  (3, 4),
  (3, 9),
  (4, 1),
  (4, 4),
  (4, 7),
  (4, 10),
  (5, 1),
  (5, 8),
  (6, 1),
  (6, 3),
  (7, 1),
  (7, 2),
  (8, 3),
  (8, 4),
  (8, 7),
  (9, 1),
  (9, 6),
  (9, 10),
  (10, 4),
  (10, 9),
  (10, 10);

INSERT INTO property_photos (photo_id, property_id, photo_url, caption, is_cover) VALUES
  (1, 1, 'https://example.com/photos/1/living-room.jpg', 'Living room', 1),
  (2, 1, 'https://example.com/photos/1/kitchen.jpg', 'Kitchen', 0),
  (3, 2, 'https://example.com/photos/2/studio.jpg', 'Studio', 1),
  (4, 3, 'https://example.com/photos/3/exterior.jpg', 'Exterior', 1),
  (5, 3, 'https://example.com/photos/3/pool.jpg', 'Swimming pool', 0),
  (6, 4, 'https://example.com/photos/4/mountain-view.jpg', 'Mountain view', 1),
  (7, 5, 'https://example.com/photos/5/river-view.jpg', 'River view', 1),
  (8, 6, 'https://example.com/photos/6/room.jpg', 'Room', 1),
  (9, 7, 'https://example.com/photos/7/studio.jpg', 'Studio', 1),
  (10, 8, 'https://example.com/photos/8/garden.jpg', 'Garden', 1),
  (11, 9, 'https://example.com/photos/9/studio.jpg', 'Studio', 1),
  (12, 10, 'https://example.com/photos/10/chalet.jpg', 'Chalet', 1);

INSERT INTO property_availability (availability_id, property_id, available_from, available_to, is_available) VALUES
  (1, 1, '2026-08-01', '2027-01-31', 1),
  (2, 2, '2026-08-01', '2027-01-31', 1),
  (3, 3, '2026-08-01', '2027-01-31', 1),
  (4, 4, '2026-08-01', '2027-01-31', 1),
  (5, 5, '2026-08-01', '2027-01-31', 1),
  (6, 6, '2026-08-01', '2027-01-31', 1),
  (7, 8, '2026-08-01', '2027-01-31', 1),
  (8, 9, '2026-08-01', '2027-01-31', 1),
  (9, 10, '2026-08-01', '2027-01-31', 1),
  (10, 7, '2026-08-01', '2026-11-30', 1),
  (11, 7, '2026-12-01', '2027-03-31', 0),
  (12, 3, '2027-02-01', '2027-02-28', 0);

-- total_amount = ціна за добу × кількість ночей на момент бронювання.
INSERT INTO bookings (booking_id, property_id, tenant_id, check_in, check_out, guests_count, total_amount, status, requested_at, decided_at) VALUES
  (1, 3, 9, '2026-08-10', '2026-08-13', 4, 9600, 'completed', '2026-07-29 12:00:00', '2026-07-30 09:00:00'),
  (2, 1, 3, '2026-09-05', '2026-09-08', 2, 5400, 'completed', '2026-08-24 12:00:00', '2026-08-25 09:00:00'),
  (3, 2, 4, '2026-09-15', '2026-09-17', 1, 3000, 'completed', '2026-09-03 12:00:00', '2026-09-04 09:00:00'),
  (4, 5, 9, '2026-09-20', '2026-09-22', 2, 4000, 'completed', '2026-09-08 12:00:00', '2026-09-09 09:00:00'),
  (5, 4, 3, '2026-10-01', '2026-10-03', 3, 5600, 'completed', '2026-09-19 12:00:00', '2026-09-20 09:00:00'),
  (6, 10, 3, '2026-10-05', '2026-10-07', 3, 7200, 'completed', '2026-09-23 12:00:00', '2026-09-24 09:00:00'),
  (7, 1, 4, '2026-10-10', '2026-10-12', 2, 3600, 'completed', '2026-09-28 12:00:00', '2026-09-29 09:00:00'),
  (8, 2, 6, '2026-10-20', '2026-10-23', 2, 4500, 'completed', '2026-10-08 12:00:00', '2026-10-09 09:00:00'),
  (9, 6, 6, '2026-11-03', '2026-11-04', 1, 700, 'completed', '2026-10-22 12:00:00', '2026-10-23 09:00:00'),
  (10, 4, 6, '2026-11-05', '2026-11-08', 2, 8400, 'completed', '2026-10-24 12:00:00', '2026-10-25 09:00:00'),
  (11, 6, 9, '2026-11-10', '2026-11-12', 1, 1400, 'completed', '2026-10-29 12:00:00', '2026-10-30 09:00:00'),
  (12, 5, 4, '2026-11-15', '2026-11-17', 2, 4000, 'cancelled', '2026-11-03 12:00:00', '2026-11-04 09:00:00'),
  (13, 7, 3, '2026-11-20', '2026-11-22', 2, 2600, 'rejected', '2026-11-08 12:00:00', '2026-11-09 09:00:00'),
  (14, 8, 4, '2026-12-10', '2026-12-13', 5, 7500, 'confirmed', '2026-11-28 12:00:00', '2026-11-29 09:00:00'),
  (15, 9, 9, '2026-12-15', '2026-12-17', 2, 2400, 'pending', '2026-12-03 12:00:00', NULL),
  (16, 10, 6, '2026-12-22', '2026-12-24', 3, 7200, 'confirmed', '2026-12-10 12:00:00', '2026-12-11 09:00:00'),
  (17, 1, 9, '2026-12-27', '2026-12-30', 2, 5400, 'confirmed', '2026-12-15 12:00:00', '2026-12-16 09:00:00'),
  (18, 3, 6, '2027-01-04', '2027-01-07', 4, 9600, 'pending', '2026-12-23 12:00:00', NULL);

-- Відгуки є тільки для завершених проживань.
INSERT INTO reviews (review_id, booking_id, rating, review_text, created_at) VALUES
  (1, 1, 3, 'Nice house, but far from the beach.', '2026-08-14 18:00:00'),
  (2, 2, 5, 'Clean and comfortable.', '2026-09-09 18:00:00'),
  (3, 3, 4, 'Convenient studio.', '2026-09-18 18:00:00'),
  (4, 4, 4, 'Good flat with a nice view.', '2026-09-23 18:00:00'),
  (5, 5, 5, 'Beautiful cottage.', '2026-10-04 18:00:00'),
  (6, 7, 4, 'Good location, a bit noisy.', '2026-10-13 18:00:00'),
  (7, 8, 3, 'Small, but fine for a short stay.', '2026-10-24 18:00:00'),
  (8, 9, 4, 'Good value.', '2026-11-05 18:00:00'),
  (9, 10, 5, 'Great host and quiet place.', '2026-11-09 18:00:00'),
  (10, 11, 5, 'Cosy room, friendly owner.', '2026-11-13 18:00:00');

-- Кошти списуються в момент підтвердження заявки; скасоване бронювання — refunded.
INSERT INTO payments (payment_id, booking_id, payer_account_id, service_account_id, amount, status, paid_at, created_at) VALUES
  (1, 1, 9, 11, 9600, 'paid', '2026-07-30 09:00:00', '2026-07-30 09:00:00'),
  (2, 2, 3, 11, 5400, 'paid', '2026-08-25 09:00:00', '2026-08-25 09:00:00'),
  (3, 3, 4, 11, 3000, 'paid', '2026-09-04 09:00:00', '2026-09-04 09:00:00'),
  (4, 4, 9, 11, 4000, 'paid', '2026-09-09 09:00:00', '2026-09-09 09:00:00'),
  (5, 5, 3, 11, 5600, 'paid', '2026-09-20 09:00:00', '2026-09-20 09:00:00'),
  (6, 6, 3, 11, 7200, 'paid', '2026-09-24 09:00:00', '2026-09-24 09:00:00'),
  (7, 7, 4, 11, 3600, 'paid', '2026-09-29 09:00:00', '2026-09-29 09:00:00'),
  (8, 8, 6, 11, 4500, 'paid', '2026-10-09 09:00:00', '2026-10-09 09:00:00'),
  (9, 9, 6, 11, 700, 'paid', '2026-10-23 09:00:00', '2026-10-23 09:00:00'),
  (10, 10, 6, 11, 8400, 'paid', '2026-10-25 09:00:00', '2026-10-25 09:00:00'),
  (11, 11, 9, 11, 1400, 'paid', '2026-10-30 09:00:00', '2026-10-30 09:00:00'),
  (12, 12, 4, 11, 4000, 'refunded', '2026-11-04 09:00:00', '2026-11-04 09:00:00'),
  (13, 14, 4, 11, 7500, 'paid', '2026-11-29 09:00:00', '2026-11-29 09:00:00'),
  (14, 16, 6, 11, 7200, 'paid', '2026-12-11 09:00:00', '2026-12-11 09:00:00'),
  (15, 17, 9, 11, 5400, 'paid', '2026-12-16 09:00:00', '2026-12-16 09:00:00');

-- Виплата власнику після завершення проживання, комісія сервісу 10 %.
INSERT INTO payouts (payout_id, booking_id, service_account_id, owner_account_id, gross_amount, service_fee, net_amount, status, paid_at, created_at) VALUES
  (1, 1, 11, 5, 9600, 960, 8640, 'paid', '2026-08-14 12:00:00', '2026-08-13 12:00:00'),
  (2, 2, 11, 1, 5400, 540, 4860, 'paid', '2026-09-09 12:00:00', '2026-09-08 12:00:00'),
  (3, 3, 11, 2, 3000, 300, 2700, 'paid', '2026-09-18 12:00:00', '2026-09-17 12:00:00'),
  (4, 4, 11, 8, 4000, 400, 3600, 'paid', '2026-09-23 12:00:00', '2026-09-22 12:00:00'),
  (5, 5, 11, 7, 5600, 560, 5040, 'paid', '2026-10-04 12:00:00', '2026-10-03 12:00:00'),
  (6, 6, 11, 8, 7200, 720, 6480, 'paid', '2026-10-08 12:00:00', '2026-10-07 12:00:00'),
  (7, 7, 11, 1, 3600, 360, 3240, 'paid', '2026-10-13 12:00:00', '2026-10-12 12:00:00'),
  (8, 8, 11, 2, 4500, 450, 4050, 'paid', '2026-10-24 12:00:00', '2026-10-23 12:00:00'),
  (9, 9, 11, 1, 700, 70, 630, 'paid', '2026-11-05 12:00:00', '2026-11-04 12:00:00'),
  (10, 10, 11, 7, 8400, 840, 7560, 'paid', '2026-11-09 12:00:00', '2026-11-08 12:00:00'),
  (11, 11, 11, 1, 1400, 140, 1260, 'pending', NULL, '2026-11-12 12:00:00');

INSERT INTO transactions (transaction_id, from_account_id, to_account_id, payment_id, payout_id, amount, transaction_type, status, description, created_at) VALUES
  (1, NULL, 3, NULL, NULL, 30000, 'deposit', 'completed', 'Account top-up', '2026-08-01 09:00:00'),
  (2, NULL, 4, NULL, NULL, 30000, 'deposit', 'completed', 'Account top-up', '2026-08-01 09:00:00'),
  (3, NULL, 6, NULL, NULL, 40000, 'deposit', 'completed', 'Account top-up', '2026-08-01 09:00:00'),
  (4, NULL, 9, NULL, NULL, 40000, 'deposit', 'completed', 'Account top-up', '2026-08-01 09:00:00'),
  (5, 9, 11, 1, NULL, 9600, 'booking_payment', 'completed', 'Payment for booking 1', '2026-07-30 09:00:00'),
  (6, 11, 5, NULL, 1, 8640, 'owner_payout', 'completed', 'Payout for booking 1', '2026-08-14 12:00:00'),
  (7, 3, 11, 2, NULL, 5400, 'booking_payment', 'completed', 'Payment for booking 2', '2026-08-25 09:00:00'),
  (8, 4, 11, 3, NULL, 3000, 'booking_payment', 'completed', 'Payment for booking 3', '2026-09-04 09:00:00'),
  (9, 9, 11, 4, NULL, 4000, 'booking_payment', 'completed', 'Payment for booking 4', '2026-09-09 09:00:00'),
  (10, 11, 1, NULL, 2, 4860, 'owner_payout', 'completed', 'Payout for booking 2', '2026-09-09 12:00:00'),
  (11, 11, 2, NULL, 3, 2700, 'owner_payout', 'completed', 'Payout for booking 3', '2026-09-18 12:00:00'),
  (12, 3, 11, 5, NULL, 5600, 'booking_payment', 'completed', 'Payment for booking 5', '2026-09-20 09:00:00'),
  (13, 11, 8, NULL, 4, 3600, 'owner_payout', 'completed', 'Payout for booking 4', '2026-09-23 12:00:00'),
  (14, 3, 11, 6, NULL, 7200, 'booking_payment', 'completed', 'Payment for booking 6', '2026-09-24 09:00:00'),
  (15, 4, 11, 7, NULL, 3600, 'booking_payment', 'completed', 'Payment for booking 7', '2026-09-29 09:00:00'),
  (16, 11, 7, NULL, 5, 5040, 'owner_payout', 'completed', 'Payout for booking 5', '2026-10-04 12:00:00'),
  (17, 11, 8, NULL, 6, 6480, 'owner_payout', 'completed', 'Payout for booking 6', '2026-10-08 12:00:00'),
  (18, 6, 11, 8, NULL, 4500, 'booking_payment', 'completed', 'Payment for booking 8', '2026-10-09 09:00:00'),
  (19, 11, 1, NULL, 7, 3240, 'owner_payout', 'completed', 'Payout for booking 7', '2026-10-13 12:00:00'),
  (20, 6, 11, 9, NULL, 700, 'booking_payment', 'completed', 'Payment for booking 9', '2026-10-23 09:00:00'),
  (21, 11, 2, NULL, 8, 4050, 'owner_payout', 'completed', 'Payout for booking 8', '2026-10-24 12:00:00'),
  (22, 6, 11, 10, NULL, 8400, 'booking_payment', 'completed', 'Payment for booking 10', '2026-10-25 09:00:00'),
  (23, 9, 11, 11, NULL, 1400, 'booking_payment', 'completed', 'Payment for booking 11', '2026-10-30 09:00:00'),
  (24, 4, 11, 12, NULL, 4000, 'booking_payment', 'completed', 'Payment for booking 12', '2026-11-04 09:00:00'),
  (25, 11, 1, NULL, 9, 630, 'owner_payout', 'completed', 'Payout for booking 9', '2026-11-05 12:00:00'),
  (26, 11, 4, 12, NULL, 4000, 'refund', 'completed', 'Refund for cancelled booking 12', '2026-11-07 15:00:00'),
  (27, 11, 7, NULL, 10, 7560, 'owner_payout', 'completed', 'Payout for booking 10', '2026-11-09 12:00:00'),
  (28, 4, 11, 13, NULL, 7500, 'booking_payment', 'completed', 'Payment for booking 14', '2026-11-29 09:00:00'),
  (29, 6, 11, 14, NULL, 7200, 'booking_payment', 'completed', 'Payment for booking 16', '2026-12-11 09:00:00'),
  (30, 9, 11, 15, NULL, 5400, 'booking_payment', 'completed', 'Payment for booking 17', '2026-12-16 09:00:00');

-- ---------------------------------------------------------------------------
-- Додаткові індекси під типові запити платформи.
-- (Індекси для PRIMARY KEY, UNIQUE та зовнішніх ключів MySQL створює сам.)
-- ---------------------------------------------------------------------------
-- пошук житла у місті з обмеженням ціни
CREATE INDEX idx_properties_city_price ON properties (city_id, price_per_night);
-- активне житло конкретного власника
CREATE INDEX idx_properties_owner_active ON properties (owner_id, is_active);
-- бронювання за статусом і датою заїзду
CREATE INDEX idx_bookings_status_checkin ON bookings (status, check_in);
-- перевірка, чи вільне житло на потрібні дати
CREATE INDEX idx_bookings_property_dates ON bookings (property_id, check_in, check_out);
-- історія заявок орендаря
CREATE INDEX idx_bookings_tenant_requested ON bookings (tenant_id, requested_at);
-- відбір відгуків за оцінкою
CREATE INDEX idx_reviews_rating ON reviews (rating);
-- вибір учасників за роллю та пошук за іменем
CREATE INDEX idx_users_role ON users (role);
CREATE INDEX idx_users_full_name ON users (full_name);
-- міста певної країни
CREATE INDEX idx_cities_country ON cities (country);
-- обкладинка житла
CREATE INDEX idx_photos_property_cover ON property_photos (property_id, is_cover);
-- періоди доступності житла
CREATE INDEX idx_availability_property_dates ON property_availability (property_id, available_from, available_to);
-- житло, яке має певну зручність (зворотний напрямок зв'язку M:M)
CREATE INDEX idx_pa_amenity_property ON property_amenities (amenity_id, property_id);
-- платежі та виплати за статусом і датою
CREATE INDEX idx_payments_status_paid ON payments (status, paid_at);
CREATE INDEX idx_payouts_status_paid ON payouts (status, paid_at);
-- виписка за типом операції та часом
CREATE INDEX idx_transactions_type_created ON transactions (transaction_type, created_at);
-- рахунок сервісу серед усіх рахунків
CREATE INDEX idx_accounts_type ON accounts (account_type);

-- ---------------------------------------------------------------------------
-- Перевірка: список таблиць і кількість записів у кожній.
-- ---------------------------------------------------------------------------
SHOW TABLES;

SELECT 'users' AS table_name, COUNT(*) AS row_count FROM users
UNION ALL SELECT 'cities', COUNT(*) FROM cities
UNION ALL SELECT 'property_types', COUNT(*) FROM property_types
UNION ALL SELECT 'amenities', COUNT(*) FROM amenities
UNION ALL SELECT 'accounts', COUNT(*) FROM accounts
UNION ALL SELECT 'properties', COUNT(*) FROM properties
UNION ALL SELECT 'property_amenities', COUNT(*) FROM property_amenities
UNION ALL SELECT 'property_photos', COUNT(*) FROM property_photos
UNION ALL SELECT 'property_availability', COUNT(*) FROM property_availability
UNION ALL SELECT 'bookings', COUNT(*) FROM bookings
UNION ALL SELECT 'reviews', COUNT(*) FROM reviews
UNION ALL SELECT 'payments', COUNT(*) FROM payments
UNION ALL SELECT 'payouts', COUNT(*) FROM payouts
UNION ALL SELECT 'transactions', COUNT(*) FROM transactions;
