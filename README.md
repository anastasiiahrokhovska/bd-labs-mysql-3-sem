# Бази даних — 3 семестр

Репозиторій для лабораторних робіт з дисципліни «Бази даних» (MySQL).

## Структура

- [Lab_3/Lab_3.sql](Lab_3/Lab_3.sql) — SQL-скрипт створення та заповнення БД `rental_platform`.
- [Lab_3/Report.md](Lab_3/Report.md) — нормалізація до 3НФ, ключі та індекси.
- [Lab_4/README.md](Lab_4/README.md) — опис і запуск Flask Back-End проєкту.
- [Lab_4/app/](Lab_4/app/) — Controllers, Services, DAO та DTO.
- [Lab_4/postman/Rental_Platform_API.postman_collection.json](Lab_4/postman/Rental_Platform_API.postman_collection.json) — запити для тестування API через Postman.

## Лабораторна №3

1. Відкрий MySQL Workbench та під'єднайся до MySQL Server.
2. Відкрий `Lab_3/Lab_3.sql` і виконай скрипт.
3. Перевір створення схеми `rental_platform`, таблиць і тестових записів.

**Увага:** скрипт лабораторної №3 перестворює таблиці та видаляє наявні в них дані. За потреби зроби резервну копію.

## Лабораторна №4

Реалізовано REST API на Flask + Python із підключенням до MySQL. Перед запуском API спочатку виконай SQL-скрипт лабораторної №3, потім дотримуйся інструкцій у [Lab_4/README.md](Lab_4/README.md).

Оригінальні файли лабораторних №1 та №2 потрібно додати окремо — вони не підміняються неперевіреними версіями.
