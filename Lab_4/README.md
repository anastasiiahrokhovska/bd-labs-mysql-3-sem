# Лабораторна робота №4 — Flask REST API + MySQL

## Тема
Реалізація Back-End проєкту для бази даних `rental_platform` з використанням Flask, Python та MySQL.

> У заголовку завдання згадується Spring Boot, однак у пункті 1 прямо вимагається Flask + Python. Реалізацію виконано за вимогою пункту 1.

## Структура

```text
Lab_4/
├── app/
│   ├── controllers/
│   │   ├── api_controller.py
│   │   └── web_controller.py
│   ├── dao/
│   │   ├── base_dao.py
│   │   └── property_dao.py
│   ├── dto/
│   │   └── dto.py
│   ├── services/
│   │   ├── generic_service.py
│   │   └── property_service.py
│   ├── __init__.py
│   └── db.py
├── postman/
│   └── Rental_Platform_API.postman_collection.json
├── .env.example
├── .gitignore
├── requirements.txt
└── run.py
```

## 1. Підготовка бази даних

1. Запусти MySQL Server та відкрий MySQL Workbench.
2. Виконай `Lab_3/Lab_3.sql`.
3. Переконайся, що створена схема `rental_platform`.

**Увага:** скрипт лабораторної №3 перестворює таблиці та видаляє наявні дані. Перед запуском зроби резервну копію важливих даних.

## 2. Налаштування та запуск

У терміналі відкрий каталог `Lab_4`:

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
```

У файлі `.env` вкажи власний пароль MySQL у `DB_PASSWORD`.

Запуск:

```bash
python run.py
```

API доступне за адресою `http://127.0.0.1:5000`. Перевірка: `GET /api/health`.

## 3. Архітектура

- **Controllers** — обробляють HTTP-запити та повертають JSON.
- **Services** — координують операції та бізнес-логіку.
- **DAO** — виконують SQL-запити.
- **DTO** — перетворюють дані MySQL на JSON-сумісні об'єкти.
- **db.py** — створює підключення до MySQL.

## 4. CRUD-маршрути

Для підтримуваних ресурсів:

| Метод | Endpoint | Дія |
|---|---|---|
| GET | `/api/{resource}` | Отримати всі записи |
| GET | `/api/{resource}/{id}` | Отримати запис за ID |
| POST | `/api/{resource}` | Створити запис |
| PUT | `/api/{resource}/{id}` | Оновити запис |
| DELETE | `/api/{resource}/{id}` | Видалити запис |

Підтримувані назви ресурсів: `users`, `property-types`, `amenities`, `accounts`, `properties`, `property-photos`, `bookings`, `reviews`, `payments`, `payouts`, `transactions`, `property-availability`.

Таблиця `property_amenities` обробляється спеціальними маршрутами M:M.

## 5. Запити зі зв'язками

### M:1 — власник та його об'єкти нерухомості

- `GET /api/owners/1/properties` — об'єкти власника з ID 1.
- `GET /api/cities/Lviv/properties` — об'єкти, розташовані у Львові.

### M:M — нерухомість та зручності

- `GET /api/properties/1/amenities` — зручності об'єкта з ID 1.
- `POST /api/properties/1/amenities/2` — додати зручність з ID 2 до об'єкта 1.
- `DELETE /api/properties/1/amenities/2` — видалити цей зв'язок.

## 6. Postman

Імпортуй `postman/Rental_Platform_API.postman_collection.json` через **Postman → Import**. Колекція містить CRUD-запити, а також приклади M:1 та M:M.

## 7. Безпека конфігурації

Пароль MySQL зберігається локально у файлі `.env`. У GitHub розміщується лише `.env.example`; не публікуй власний пароль.

## 8. Звіт

Повний текст звіту: [Report.md](Report.md).
