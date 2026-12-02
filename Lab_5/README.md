# Лабораторна робота № 5 — Stored programs in MySQL

Тригери, збережені процедури, користувацька функція та курсор для бази даних `rental_platform`
(платформа оренди житла, варіант 66). Процедури викликаються через контролери бекенду на Flask.

## Файли

| Файл | Зміст |
|---|---|
| `Lab_5.sql` | таблиця `maintenance_requests`, тригери, процедури, функція, курсор |
| `app/` | Flask-застосунок із лабораторної № 4, доповнений викликом процедур |
| `postman/` | колекція запитів Postman |
| `load_sql.py` | запуск `Lab_5.sql` без Workbench |

## Що реалізовано

| Завдання | Об'єкт бази даних |
|---|---|
| 1. Таблиця 1:M без зовнішнього ключа | `maintenance_requests` → `properties`, тригери `trg_maintenance_before_insert`, `trg_maintenance_before_update`, `trg_properties_before_delete`, `trg_properties_before_update` |
| 2a. Параметризована вставка | `sp_insert_user` |
| 2b. Зв'язок M:M за реальними значеннями | `sp_add_amenity_to_property` |
| 2c. Пакет із 10 рядків Noname+№ | `sp_insert_noname_amenities` |
| 2d. Функція Max/Min/Sum/Avg і процедура з SELECT | `fn_property_price_stat`, `sp_show_price_stats` |
| 2e. Процедура з курсором (варіант i) | `sp_split_cities_randomly` |
| 3. Телефон не закінчується на 00 | `trg_users_phone_before_insert`, `trg_users_phone_before_update` |
| 3. Заборона видалення | `trg_property_types_before_delete` |
| 3. Журнал видалень зі штампом часу | `trg_users_after_delete`, таблиця `users_delete_log` |

## Запуск

1. Виконати `Lab_3/Lab_3.sql`, потім `Lab_5/Lab_5.sql` у MySQL Workbench.
2. У терміналі в каталозі `Lab_5`:

```bash
python3 -m venv .venv
source .venv/bin/activate        # Windows: .venv\Scripts\activate
pip install -r requirements.txt
cp .env.example .env             # у .env вписати свій пароль MySQL
python run.py
```

## Виклик процедур через API

| Метод | Адреса | Процедура |
|---|---|---|
| POST | `/api/procedures/insert-user` | `sp_insert_user` |
| POST | `/api/procedures/add-amenity-to-property` | `sp_add_amenity_to_property` |
| POST | `/api/procedures/insert-noname-amenities` | `sp_insert_noname_amenities` |
| GET | `/api/procedures/price-stats` | `sp_show_price_stats` |
| POST | `/api/procedures/split-cities` | `sp_split_cities_randomly` |

Нова таблиця доступна через звичайні CRUD-маршрути: `/api/maintenance-requests`.
Помилки, які піднімають тригери та процедури (`SIGNAL`), повертаються зі статусом `400`.
