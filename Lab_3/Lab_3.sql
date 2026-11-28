-- LABORATORY WORK 3
-- Database: rental_platform | MySQL 8.0+
-- Re-runnable: drops and recreates tables; existing data in these tables will be lost.

CREATE DATABASE IF NOT EXISTS rental_platform CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE rental_platform;

SET FOREIGN_KEY_CHECKS=0;
DROP TABLE IF EXISTS transactions, payouts, payments, reviews, bookings,
 property_availability, property_photos, property_amenities, properties,
 accounts, amenities, property_types, users;
SET FOREIGN_KEY_CHECKS=1;

CREATE TABLE users (
 user_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 full_name VARCHAR(120) NOT NULL, email VARCHAR(190) NOT NULL UNIQUE,
 phone VARCHAR(30), role ENUM('tenant','landlord','both','admin') NOT NULL DEFAULT 'tenant',
 created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE property_types (
 property_type_id SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 type_name VARCHAR(60) NOT NULL UNIQUE, description VARCHAR(255)
) ENGINE=InnoDB;

CREATE TABLE amenities (
 amenity_id SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 amenity_name VARCHAR(80) NOT NULL UNIQUE
) ENGINE=InnoDB;

CREATE TABLE accounts (
 account_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 user_id BIGINT UNSIGNED NULL, account_name VARCHAR(120) NOT NULL,
 account_type ENUM('user','service') NOT NULL, currency CHAR(3) NOT NULL DEFAULT 'UAH',
 balance DECIMAL(12,2) NOT NULL DEFAULT 0,
 FOREIGN KEY (user_id) REFERENCES users(user_id) ON UPDATE CASCADE ON DELETE RESTRICT,
 CHECK (balance >= 0)
) ENGINE=InnoDB;

CREATE TABLE properties (
 property_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 owner_id BIGINT UNSIGNED NOT NULL, property_type_id SMALLINT UNSIGNED NOT NULL,
 title VARCHAR(160) NOT NULL, description TEXT, country VARCHAR(80) NOT NULL DEFAULT 'Ukraine',
 city VARCHAR(100) NOT NULL, address_line VARCHAR(190) NOT NULL,
 bedrooms TINYINT UNSIGNED NOT NULL DEFAULT 1, bathrooms DECIMAL(3,1) NOT NULL DEFAULT 1,
 max_guests TINYINT UNSIGNED NOT NULL DEFAULT 2, area_sqm DECIMAL(7,2),
 price_per_night DECIMAL(10,2) NOT NULL, currency CHAR(3) NOT NULL DEFAULT 'UAH',
 is_active BOOLEAN NOT NULL DEFAULT TRUE, created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY (owner_id) REFERENCES users(user_id) ON UPDATE CASCADE ON DELETE RESTRICT,
 FOREIGN KEY (property_type_id) REFERENCES property_types(property_type_id) ON UPDATE CASCADE ON DELETE RESTRICT,
 CHECK (price_per_night >= 0), CHECK (max_guests > 0), CHECK (area_sqm IS NULL OR area_sqm > 0)
) ENGINE=InnoDB;

CREATE TABLE property_amenities (
 property_id BIGINT UNSIGNED NOT NULL, amenity_id SMALLINT UNSIGNED NOT NULL,
 PRIMARY KEY(property_id,amenity_id),
 FOREIGN KEY(property_id) REFERENCES properties(property_id) ON UPDATE CASCADE ON DELETE CASCADE,
 FOREIGN KEY(amenity_id) REFERENCES amenities(amenity_id) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE property_photos (
 photo_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, property_id BIGINT UNSIGNED NOT NULL,
 photo_url VARCHAR(500) NOT NULL, caption VARCHAR(160), is_cover BOOLEAN NOT NULL DEFAULT FALSE,
 uploaded_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(property_id) REFERENCES properties(property_id) ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE bookings (
 booking_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, property_id BIGINT UNSIGNED NOT NULL,
 tenant_id BIGINT UNSIGNED NOT NULL, check_in DATE NOT NULL, check_out DATE NOT NULL,
 guests_count TINYINT UNSIGNED NOT NULL DEFAULT 1, total_amount DECIMAL(10,2) NOT NULL,
 currency CHAR(3) NOT NULL DEFAULT 'UAH',
 status ENUM('pending','confirmed','rejected','cancelled','completed') NOT NULL DEFAULT 'pending',
 requested_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, decided_at DATETIME,
 FOREIGN KEY(property_id) REFERENCES properties(property_id) ON UPDATE CASCADE ON DELETE RESTRICT,
 FOREIGN KEY(tenant_id) REFERENCES users(user_id) ON UPDATE CASCADE ON DELETE RESTRICT,
 CHECK(check_out > check_in), CHECK(guests_count > 0), CHECK(total_amount >= 0)
) ENGINE=InnoDB;

CREATE TABLE reviews (
 review_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, booking_id BIGINT UNSIGNED NOT NULL UNIQUE,
 reviewer_id BIGINT UNSIGNED NOT NULL, rating TINYINT UNSIGNED NOT NULL, review_text TEXT,
 created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(booking_id) REFERENCES bookings(booking_id) ON UPDATE CASCADE ON DELETE RESTRICT,
 FOREIGN KEY(reviewer_id) REFERENCES users(user_id) ON UPDATE CASCADE ON DELETE RESTRICT,
 CHECK(rating BETWEEN 1 AND 5)
) ENGINE=InnoDB;

CREATE TABLE payments (
 payment_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, booking_id BIGINT UNSIGNED NOT NULL,
 payer_account_id BIGINT UNSIGNED NOT NULL, service_account_id BIGINT UNSIGNED NOT NULL,
 amount DECIMAL(12,2) NOT NULL, currency CHAR(3) NOT NULL DEFAULT 'UAH',
 status ENUM('pending','paid','failed','refunded') NOT NULL DEFAULT 'pending',
 paid_at DATETIME, created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(booking_id) REFERENCES bookings(booking_id) ON UPDATE CASCADE ON DELETE RESTRICT,
 FOREIGN KEY(payer_account_id) REFERENCES accounts(account_id) ON UPDATE CASCADE ON DELETE RESTRICT,
 FOREIGN KEY(service_account_id) REFERENCES accounts(account_id) ON UPDATE CASCADE ON DELETE RESTRICT,
 CHECK(amount > 0)
) ENGINE=InnoDB;

CREATE TABLE payouts (
 payout_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, booking_id BIGINT UNSIGNED NOT NULL,
 service_account_id BIGINT UNSIGNED NOT NULL, owner_account_id BIGINT UNSIGNED NOT NULL,
 gross_amount DECIMAL(12,2) NOT NULL, service_fee DECIMAL(12,2) NOT NULL DEFAULT 0,
 net_amount DECIMAL(12,2) NOT NULL, currency CHAR(3) NOT NULL DEFAULT 'UAH',
 status ENUM('pending','paid','failed') NOT NULL DEFAULT 'pending',
 paid_at DATETIME, created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(booking_id) REFERENCES bookings(booking_id) ON UPDATE CASCADE ON DELETE RESTRICT,
 FOREIGN KEY(service_account_id) REFERENCES accounts(account_id) ON UPDATE CASCADE ON DELETE RESTRICT,
 FOREIGN KEY(owner_account_id) REFERENCES accounts(account_id) ON UPDATE CASCADE ON DELETE RESTRICT,
 CHECK(gross_amount >= 0 AND service_fee >= 0 AND net_amount >= 0 AND gross_amount = service_fee + net_amount)
) ENGINE=InnoDB;

CREATE TABLE transactions (
 transaction_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, from_account_id BIGINT UNSIGNED,
 to_account_id BIGINT UNSIGNED NOT NULL, payment_id BIGINT UNSIGNED, payout_id BIGINT UNSIGNED,
 amount DECIMAL(12,2) NOT NULL, currency CHAR(3) NOT NULL DEFAULT 'UAH',
 transaction_type ENUM('deposit','booking_payment','service_fee','owner_payout','refund') NOT NULL,
 status ENUM('pending','completed','failed','reversed') NOT NULL DEFAULT 'pending',
 description VARCHAR(255), created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(from_account_id) REFERENCES accounts(account_id) ON UPDATE CASCADE ON DELETE RESTRICT,
 FOREIGN KEY(to_account_id) REFERENCES accounts(account_id) ON UPDATE CASCADE ON DELETE RESTRICT,
 FOREIGN KEY(payment_id) REFERENCES payments(payment_id) ON UPDATE CASCADE ON DELETE RESTRICT,
 FOREIGN KEY(payout_id) REFERENCES payouts(payout_id) ON UPDATE CASCADE ON DELETE RESTRICT,
 CHECK(amount > 0)
) ENGINE=InnoDB;

CREATE TABLE property_availability (
 availability_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, property_id BIGINT UNSIGNED NOT NULL,
 available_from DATE NOT NULL, available_to DATE NOT NULL, is_available BOOLEAN NOT NULL DEFAULT TRUE,
 FOREIGN KEY(property_id) REFERENCES properties(property_id) ON UPDATE CASCADE ON DELETE CASCADE,
 CHECK(available_to > available_from)
) ENGINE=InnoDB;

-- Sample data: 10 rows per entity table, 15 rows in the junction table.
INSERT INTO users(user_id,full_name,email,phone,role) VALUES
(1,'Anna Kovalenko','anna.k@example.com','+380501110101','landlord'),
(2,'Mark Petrenko','mark.p@example.com','+380501110102','both'),
(3,'Sofia Melnyk','sofia.m@example.com','+380501110103','tenant'),
(4,'Danylo Shevchenko','danylo.s@example.com','+380501110104','tenant'),
(5,'Iryna Bondar','iryna.b@example.com','+380501110105','landlord'),
(6,'Oleh Tkachenko','oleh.t@example.com','+380501110106','tenant'),
(7,'Maria Savchuk','maria.s@example.com','+380501110107','both'),
(8,'Andrii Koval','andrii.k@example.com','+380501110108','landlord'),
(9,'Olena Marchenko','olena.m@example.com','+380501110109','tenant'),
(10,'Taras Hnatiuk','taras.h@example.com','+380501110110','landlord');

INSERT INTO property_types(property_type_id,type_name,description) VALUES
(1,'Apartment','Apartment'),(2,'House','Detached house'),(3,'Studio','Studio flat'),
(4,'Cottage','Holiday cottage'),(5,'Room','Private room'),(6,'Villa','Large villa'),
(7,'Townhouse','Attached house'),(8,'Guesthouse','Guest accommodation'),
(9,'Loft','Converted open space'),(10,'Chalet','Mountain house');

INSERT INTO amenities(amenity_id,amenity_name) VALUES
(1,'Wi-Fi'),(2,'Air conditioning'),(3,'Kitchen'),(4,'Parking'),(5,'Washer'),
(6,'Workspace'),(7,'Pet friendly'),(8,'Balcony'),(9,'Swimming pool'),(10,'Heating');

INSERT INTO accounts(account_id,user_id,account_name,account_type,currency,balance) VALUES
(1,1,'Anna account','user','UAH',10000),(2,2,'Mark account','user','UAH',8000),
(3,3,'Sofia account','user','UAH',12000),(4,4,'Danylo account','user','UAH',9000),
(5,5,'Iryna account','user','UAH',15000),(6,6,'Oleh account','user','UAH',6000),
(7,7,'Maria account','user','UAH',7000),(8,8,'Andrii account','user','UAH',11000),
(9,9,'Olena account','user','UAH',5000),(10,10,'Taras account','user','UAH',5000),
(11,NULL,'Platform service account','service','UAH',0);

INSERT INTO properties(property_id,owner_id,property_type_id,title,description,city,address_line,bedrooms,bathrooms,max_guests,area_sqm,price_per_night) VALUES
(1,1,1,'Lviv Apartment','Near city centre','Lviv','12 Shevchenka St',2,1,4,58,1800),
(2,2,3,'Kyiv Studio','Modern workspace','Kyiv','8 Khreshchatyk St',1,1,2,34,1500),
(3,5,2,'Odesa House','Family holiday home','Odesa','21 Dacha Kovalevskoho St',3,2,6,110,3200),
(4,7,4,'Carpathian Cottage','Mountain views','Yaremche','5 Hutsulska St',2,1,5,75,2800),
(5,8,1,'Dnipro Flat','River view','Dnipro','17 Naberezhna St',2,1,4,62,2000),
(6,1,5,'Lviv Room','Shared apartment','Lviv','44 Franka St',1,1,1,18,700),
(7,5,3,'Odesa Studio','Near the sea','Odesa','9 Lanzheronivska St',1,1,2,29,1300),
(8,2,2,'Kyiv House','Small garden','Brovary','3 Lisova St',3,2,6,125,2500),
(9,10,6,'Lviv Villa','Garden property','Lviv','7 Stryiska St',4,2,8,180,4500),
(10,8,10,'Mountain Chalet','Wooden chalet','Slavske','2 Hirska St',3,2,6,105,3600);

INSERT INTO property_amenities(property_id,amenity_id) VALUES
(1,1),(1,3),(2,1),(2,6),(3,3),(3,4),(4,1),(4,10),(5,8),(5,1),
(6,3),(7,2),(8,4),(9,9),(10,10);

INSERT INTO property_photos(photo_id,property_id,photo_url,caption,is_cover) VALUES
(1,1,'https://example.com/1.jpg','Living room',1),(2,2,'https://example.com/2.jpg','Studio',1),
(3,3,'https://example.com/3.jpg','Exterior',1),(4,4,'https://example.com/4.jpg','Mountain',1),
(5,5,'https://example.com/5.jpg','River view',1),(6,6,'https://example.com/6.jpg','Room',1),
(7,7,'https://example.com/7.jpg','Studio',1),(8,8,'https://example.com/8.jpg','Garden',1),
(9,9,'https://example.com/9.jpg','Villa',1),(10,10,'https://example.com/10.jpg','Chalet',1);

INSERT INTO bookings(booking_id,property_id,tenant_id,check_in,check_out,guests_count,total_amount,status) VALUES
(1,1,3,'2026-11-05','2026-11-08',2,5400,'confirmed'),
(2,2,4,'2026-11-10','2026-11-12',1,3000,'confirmed'),
(3,3,6,'2026-12-01','2026-12-04',4,9600,'pending'),
(4,4,3,'2026-12-20','2026-12-22',3,5600,'completed'),
(5,5,4,'2026-11-15','2026-11-17',2,4000,'cancelled'),
(6,6,6,'2026-11-25','2026-11-26',1,700,'completed'),
(7,7,3,'2026-12-05','2026-12-07',2,2600,'rejected'),
(8,8,4,'2026-12-10','2026-12-13',5,7500,'confirmed'),
(9,9,9,'2026-12-15','2026-12-17',4,9000,'pending'),
(10,10,6,'2026-12-22','2026-12-24',3,7200,'confirmed');

INSERT INTO reviews(review_id,booking_id,reviewer_id,rating,review_text) VALUES
(1,1,3,5,'Clean and comfortable.'),(2,2,4,4,'Convenient studio.'),
(3,3,6,5,'Helpful host.'),(4,4,3,5,'Beautiful cottage.'),
(5,5,4,3,'Booking feedback.'),(6,6,6,4,'Good value.'),
(7,7,3,4,'As described.'),(8,8,4,5,'Spacious house.'),
(9,9,9,5,'Wonderful villa.'),(10,10,6,4,'Lovely chalet.');

INSERT INTO payments(payment_id,booking_id,payer_account_id,service_account_id,amount,status) VALUES
(1,1,3,11,5400,'paid'),(2,2,4,11,3000,'paid'),(3,3,6,11,9600,'pending'),
(4,4,3,11,5600,'paid'),(5,5,4,11,4000,'refunded'),(6,6,6,11,700,'paid'),
(7,7,3,11,2600,'failed'),(8,8,4,11,7500,'paid'),(9,9,9,11,9000,'pending'),
(10,10,6,11,7200,'paid');

INSERT INTO payouts(payout_id,booking_id,service_account_id,owner_account_id,gross_amount,service_fee,net_amount,status) VALUES
(1,1,11,1,5400,540,4860,'paid'),(2,2,11,2,3000,300,2700,'paid'),
(3,3,11,5,9600,960,8640,'pending'),(4,4,11,7,5600,560,5040,'paid'),
(5,5,11,8,4000,400,3600,'failed'),(6,6,11,1,700,70,630,'paid'),
(7,7,11,5,2600,260,2340,'failed'),(8,8,11,2,7500,750,6750,'pending'),
(9,9,11,10,9000,900,8100,'pending'),(10,10,11,8,7200,720,6480,'pending');

INSERT INTO transactions(transaction_id,from_account_id,to_account_id,payment_id,payout_id,amount,transaction_type,status,description) VALUES
(1,3,11,1,NULL,5400,'booking_payment','completed','Booking payment 1'),
(2,4,11,2,NULL,3000,'booking_payment','completed','Booking payment 2'),
(3,6,11,3,NULL,9600,'booking_payment','pending','Booking payment 3'),
(4,3,11,4,NULL,5600,'booking_payment','completed','Booking payment 4'),
(5,4,11,5,NULL,4000,'refund','reversed','Refund 5'),
(6,6,11,6,NULL,700,'booking_payment','completed','Booking payment 6'),
(7,11,1,NULL,1,4860,'owner_payout','completed','Owner payout 1'),
(8,11,2,NULL,2,2700,'owner_payout','completed','Owner payout 2'),
(9,11,5,NULL,3,8640,'owner_payout','pending','Owner payout 3'),
(10,11,7,NULL,4,5040,'owner_payout','completed','Owner payout 4');

INSERT INTO property_availability(availability_id,property_id,available_from,available_to,is_available) VALUES
(1,1,'2026-11-01','2026-11-30',1),(2,2,'2026-11-01','2026-11-30',1),
(3,3,'2026-12-01','2026-12-31',1),(4,4,'2026-12-01','2026-12-31',1),
(5,5,'2026-11-01','2026-11-30',1),(6,6,'2026-11-01','2026-11-30',1),
(7,7,'2026-12-01','2026-12-31',1),(8,8,'2026-12-01','2026-12-31',1),
(9,9,'2026-12-01','2026-12-31',1),(10,10,'2026-12-01','2026-12-31',1);

-- Two additional indexes per table.
CREATE INDEX idx_users_role_created ON users(role,created_at);
CREATE INDEX idx_users_phone ON users(phone);
CREATE INDEX idx_types_description ON property_types(description);
CREATE INDEX idx_types_name_description ON property_types(type_name,description);
CREATE INDEX idx_amenities_name_prefix ON amenities(amenity_name(20));
CREATE INDEX idx_amenities_name_id ON amenities(amenity_name,amenity_id);
CREATE INDEX idx_accounts_type_currency ON accounts(account_type,currency);
CREATE INDEX idx_accounts_balance ON accounts(balance);
CREATE INDEX idx_properties_city_price ON properties(city,price_per_night);
CREATE INDEX idx_properties_owner_active ON properties(owner_id,is_active);
CREATE INDEX idx_pa_amenity_property ON property_amenities(amenity_id,property_id);
CREATE INDEX idx_pa_property_amenity ON property_amenities(property_id,amenity_id);
CREATE INDEX idx_photos_property_cover ON property_photos(property_id,is_cover);
CREATE INDEX idx_photos_uploaded_at ON property_photos(uploaded_at);
CREATE INDEX idx_bookings_status_dates ON bookings(status,check_in,check_out);
CREATE INDEX idx_bookings_tenant_requested ON bookings(tenant_id,requested_at);
CREATE INDEX idx_reviews_rating_created ON reviews(rating,created_at);
CREATE INDEX idx_reviews_reviewer_created ON reviews(reviewer_id,created_at);
CREATE INDEX idx_payments_status_created ON payments(status,created_at);
CREATE INDEX idx_payments_payer_created ON payments(payer_account_id,created_at);
CREATE INDEX idx_payouts_status_created ON payouts(status,created_at);
CREATE INDEX idx_payouts_owner_created ON payouts(owner_account_id,created_at);
CREATE INDEX idx_transactions_created_status ON transactions(created_at,status);
CREATE INDEX idx_transactions_type_created ON transactions(transaction_type,created_at);
CREATE INDEX idx_availability_property_dates ON property_availability(property_id,available_from,available_to);
CREATE INDEX idx_availability_dates_flag ON property_availability(available_from,available_to,is_available);

SHOW TABLES;
SELECT 'users' table_name,COUNT(*) row_count FROM users
UNION ALL SELECT 'property_types',COUNT(*) FROM property_types
UNION ALL SELECT 'amenities',COUNT(*) FROM amenities
UNION ALL SELECT 'accounts',COUNT(*) FROM accounts
UNION ALL SELECT 'properties',COUNT(*) FROM properties
UNION ALL SELECT 'property_amenities',COUNT(*) FROM property_amenities
UNION ALL SELECT 'property_photos',COUNT(*) FROM property_photos
UNION ALL SELECT 'bookings',COUNT(*) FROM bookings
UNION ALL SELECT 'reviews',COUNT(*) FROM reviews
UNION ALL SELECT 'payments',COUNT(*) FROM payments
UNION ALL SELECT 'payouts',COUNT(*) FROM payouts
UNION ALL SELECT 'transactions',COUNT(*) FROM transactions
UNION ALL SELECT 'property_availability',COUNT(*) FROM property_availability;
