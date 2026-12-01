# Лабораторна робота № 4 — Back-End на Flask + MySQL

REST API для бази даних `rental_platform` (платформа оренди житла, варіант 66).
Стек: Python, Flask, MySQL, драйвер `mysql-connector-python`.

## Структура проєкту

```text
Lab_4/
├── app/
│   ├── routes/         маршрути: URL + HTTP-метод → функція контролера
│   ├── controllers/    обробка запиту, HTTP-статуси, JSON-відповідь
│   ├── services/       логіка: перевірки, групування результатів
│   ├── dao/            SQL-запити до MySQL
│   ├── dto/            перетворення рядків БД на JSON-сумісні об'єкти
│   ├── db.py           підключення до бази даних
│   └── __init__.py     створення Flask-застосунку
├── postman/            колекція запитів для Postman
├── .env.example        приклад налаштувань підключення
├── requirements.txt
└── run.py              запуск сервера
```

## Запуск

1. Створити базу даних: виконати `Lab_3/Lab_3.sql` у MySQL Workbench.
2. У терміналі в каталозі `Lab_4`:

```bash
python3 -m venv .venv
source .venv/bin/activate        # Windows: .venv\Scripts\activate
pip install -r requirements.txt
cp .env.example .env             # у .env вписати свій пароль MySQL
python run.py
```

Сервер працює на `http://127.0.0.1:5000`, перевірка: `GET /api/health`.

## Маршрути

### CRUD

| Метод | Адреса | Дія |
|---|---|---|
| GET | `/api/{resource}` | усі записи |
| GET | `/api/{resource}/{id}` | один запис |
| POST | `/api/{resource}` | створити |
| PUT | `/api/{resource}/{id}` | оновити |
| DELETE | `/api/{resource}/{id}` | видалити |

Ресурси: `users`, `cities`, `property-types`, `amenities`, `accounts`, `properties`,
`property-photos`, `property-availability`, `bookings`, `reviews`, `payments`, `payouts`, `transactions`.

### Зв'язок M:1 (власник — житло)

- `GET /api/owners/properties` — усі власники з переліком їхнього житла
- `GET /api/owners/{id}/properties` — житло одного власника
- `GET /api/cities/{city}/properties` — житло в місті

### Зв'язок M:M (житло — зручності, стикувальна таблиця `property_amenities`)

- `GET /api/properties/amenities` — усе житло з переліком зручностей
- `GET /api/properties/{id}/amenities` — зручності одного житла
- `POST /api/properties/{id}/amenities/{amenity_id}` — додати зв'язок
- `DELETE /api/properties/{id}/amenities/{amenity_id}` — видалити зв'язок

### Коди відповідей

`200` — успішно, `201` — створено, `400` — помилка в даних запиту,
`404` — запис не знайдено, `409` — конфлікт (дублікат або зовнішній ключ).

## Postman

Імпортувати `postman/Rental_Platform_API.postman_collection.json` (Import → файл).
