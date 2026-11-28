# Лабораторна робота №4 — Flask REST API + MySQL

## Тема
Реалізація Back-End проєкту для бази даних `rental_platform` з використанням Flask, Python та MySQL.

> У формулюванні завдання заголовок згадує Spring Boot, але пункт 1 прямо вимагає Flask + Python. Цей проєкт реалізовано за конкретною вимогою пункту 1.

## Структура

```
Lab_4/
├── app.py
├── requirements.txt
├── .env.example
├── config/
│   └── database.py
├── controllers/
│   ├── api_controller.py
│   └── relationship_controller.py
├── services/
│   ├── rental_service.py
│   └── errors.py
├── dao/
│   ├── base_dao.py
│   └── rental_dao.py
├── dto/
│   └── serializers.py
└── postman/
    └── Rental_Platform_API.postman_collection.json
```

## 1. Підготовка бази даних

1. Запусти MySQL Server.
2. Відкрий MySQL Workbench.
3. Виконай SQL-скрипт з лабораторної №3: `Lab_3/Lab_3.sql`.
4. Переконайся, що створена схема `rental_platform`.

Увага: SQL-скрипт лабораторної №3 видаляє та створює таблиці повторно. Не запускай його, якщо в схемі є важливі дані без резервної копії.

## 2. Налаштування Python

Відкрий термінал у папці `Lab_4` та виконай:

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
```

Відредагуй файл `.env`: вкажи свій MySQL пароль у `DB_PASSWORD`. За потреби зміни користувача та порт.

## 3. Запуск

```bash
python3 app.py
```

API буде доступне за адресою `http://127.0.0.1:5000`.

Перевірка роботи: `GET http://127.0.0.1:5000/api/health`.

## 4. REST API та CRUD

Усі таблиці бази доступні через універсальні CRUD-маршрути. Назви таблиць перевіряються за білим списком, а значення передаються параметризовано.

| Метод | Endpoint | Призначення |
|---|---|---|
| GET | `/api/tables` | Список доступних таблиць |
| GET | `/api/{table}` | Вивести записи таблиці |
| GET | `/api/{table}/{id}` | Отримати один запис |
| POST | `/api/{table}` | Додати запис |
| PUT | `/api/{table}/{id}` | Оновити запис |
| DELETE | `/api/{table}/{id}` | Видалити запис |

Для таблиці зі складеним первинним ключем значення передаються через кому. Наприклад: `GET /api/property_amenities/1,3`.

Підтримувані таблиці: users, property_types, amenities, accounts, properties, property_amenities, property_photos, bookings, reviews, payments, payouts, transactions, property_availability.

## 5. Запити зі зв'язками

### M:1 — нерухомість та її власник

- `GET /api/properties/with-owners` — кожен об'єкт разом з даними його власника.
- `GET /api/owners/1/properties` — усі об'єкти конкретного власника.

### M:M — нерухомість та зручності

- `GET /api/properties/1/amenities` — зручності конкретного об'єкта через таблицю-зв'язку `property_amenities`.
- `GET /api/properties/with-amenities` — усі об'єкти та приєднані до них зручності.

## 6. Приклади CRUD у Postman

Базова адреса: `http://127.0.0.1:5000`.

**Вивід користувачів**
```http
GET /api/users
```

**Додавання користувача**
```http
POST /api/users
Content-Type: application/json

{
  "full_name": "Test User",
  "email": "test.user@example.com",
  "phone": "+380991234567",
  "role": "tenant"
}
```

**Оновлення користувача**
```http
PUT /api/users/11
Content-Type: application/json

{
  "phone": "+380991112233"
}
```

**Видалення користувача**
```http
DELETE /api/users/11
```

Цей приклад передбачає, що ID 11 вільний для тестового запису. Для фактичного ID перевір результат POST.

**Отримання зв'язку M:1**
```http
GET /api/properties/with-owners
```

**Отримання зв'язку M:M**
```http
GET /api/properties/1/amenities
```

Готова колекція запитів розташована у `postman/Rental_Platform_API.postman_collection.json`. Імпортуй її через Postman → Import.

## 7. Архітектура

- **Controllers** приймають HTTP-запити, читають параметри та повертають JSON DTO.
- **Services** містять правила перевірки параметрів і координують бізнес-операції.
- **DAO** виконує SQL-запити до MySQL; CRUD реалізований універсально для всіх таблиць.
- **DTO** перетворює типи MySQL (DATE, DATETIME, DECIMAL) у JSON-сумісні значення.
- **Config** містить налаштування підключення до БД.

## 8. Примітки

- Не передавай пароль MySQL у GitHub. Файл `.env` не додається до репозиторію; використовуй `.env.example`.
- API повертає JSON і HTTP-статуси 200, 201, 400, 404 або 500.
- Видалення може бути відхилене зовнішніми ключами, якщо запис використовується в інших таблицях.
- Перед демонстрацією CRUD у Postman переконайся, що тестовий запис не порушує UNIQUE, CHECK та FOREIGN KEY обмеження.
