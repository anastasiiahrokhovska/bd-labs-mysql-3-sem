-- ============================================================================
-- Лабораторна робота № 2. Варіант 66: платформа оренди житла
-- База даних: rental_platform | MySQL 8.0+
-- Перед запуском потрібно виконати Lab_1.sql (або Lab_3.sql): запити
-- використовують таблиці й тестові дані з цих скриптів.
-- ============================================================================

USE rental_platform;

-- 1) Вивести список житла у місті Львів, де ціна за добу менша за 1500 грн.
SELECT p.property_id,
       p.title,
       c.city_name,
       p.address_line,
       p.price_per_night
FROM properties p
JOIN cities c ON c.city_id = p.city_id
WHERE c.city_name = 'Lviv'
  AND p.price_per_night < 1500
ORDER BY p.price_per_night;

-- 2) Знайти середню оцінку (рейтинг) для кожного житла,
--    яке має принаймні один відгук.
SELECT p.property_id,
       p.title,
       ROUND(AVG(r.rating), 2) AS avg_rating,
       COUNT(r.review_id)      AS reviews_count
FROM properties p
JOIN bookings b ON b.property_id = p.property_id
JOIN reviews r  ON r.booking_id = b.booking_id
GROUP BY p.property_id, p.title
ORDER BY avg_rating DESC, p.property_id;

-- 3) Вивести список власників, у яких є принаймні 2 житла,
--    активні для оренди.
SELECT u.user_id,
       u.full_name,
       COUNT(*) AS active_properties
FROM users u
JOIN properties p ON p.owner_id = u.user_id
WHERE p.is_active = TRUE
GROUP BY u.user_id, u.full_name
HAVING COUNT(*) >= 2
ORDER BY u.user_id;

-- 4) Показати всі підтверджені бронювання разом із назвою житла,
--    іменем орендаря та власника.
SELECT b.booking_id,
       p.title     AS property_title,
       t.full_name AS tenant_name,
       o.full_name AS owner_name,
       b.check_in,
       b.check_out,
       b.total_amount
FROM bookings b
JOIN properties p ON p.property_id = b.property_id
JOIN users t      ON t.user_id = b.tenant_id
JOIN users o      ON o.user_id = p.owner_id
WHERE b.status = 'confirmed'
ORDER BY b.check_in;

-- 5) Знайти житло, яке має середню оцінку вище середнього рейтингу
--    по всіх об'єктах (середнє з середніх оцінок кожного житла).
SELECT p.property_id,
       p.title,
       ROUND(AVG(r.rating), 2) AS avg_rating
FROM properties p
JOIN bookings b ON b.property_id = p.property_id
JOIN reviews r  ON r.booking_id = b.booking_id
GROUP BY p.property_id, p.title
HAVING AVG(r.rating) > (
    SELECT AVG(x.property_rating)
    FROM (
        SELECT AVG(r2.rating) AS property_rating
        FROM bookings b2
        JOIN reviews r2 ON r2.booking_id = b2.booking_id
        GROUP BY b2.property_id
    ) AS x
)
ORDER BY avg_rating DESC, p.property_id;
