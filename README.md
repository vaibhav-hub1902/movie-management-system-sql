  # Movie Management System (MySQL)

A relational database project for managing a movie club: movies, directors,
actors, genres, users, personal watch lists and reviews. It started as a
small Python + SQLite movie list and was expanded into a full multi-table
MySQL design.

## Features

- **10 related tables** with primary keys, foreign keys, `CHECK` and `UNIQUE` constraints
- **Many-to-many relationships** (movies-genres, movies-actors, users-movies)
- **Indexes** on frequently searched columns
- **5 views**, **2 functions** and **7 stored procedures**
- **6 triggers** for audit logging and data rules
- **Queries**: joins, aggregates, `GROUP BY` / `HAVING`, subqueries, CTEs,
  window functions, `UNION`, `ROLLUP`
- **Transactions** with `COMMIT`, `ROLLBACK` and `SAVEPOINT`
- Sample data included

## Database design

| Table          | Purpose                                      |
|----------------|----------------------------------------------|
| `directors`    | Movie directors                              |
| `genres`       | Genre list                                   |
| `movies`       | Movies, linked to a director                 |
| `movie_genres` | Links movies and genres (many-to-many)       |
| `actors`       | Actors                                       |
| `movie_cast`   | Links movies and actors, with role played    |
| `users`        | Club members                                 |
| `user_movies`  | Each user's list: watched or not, own rating |
| `reviews`      | Written reviews (one per user per movie)     |
| `audit_log`    | Automatic change history (filled by triggers)|

## Requirements

- MySQL 8.0 or later (window functions and CTEs need 8.0+)

## How to run

```bash
mysql -u root -p < movie_management_system.sql
```

This creates the `movie_project` database, builds all objects, loads the
sample data and runs the demo queries.

To explore afterwards:

```sql
USE movie_project;
SELECT * FROM v_movie_details;
CALL sp_search_movies('nolan');
SELECT * FROM audit_log;
```

## What I learned / skills shown

Database normalization, keys and constraints, joins, aggregation,
subqueries, CTEs, window functions, views, stored routines, triggers,
transactions, indexing and user privileges.

## Project structure

```
.
├── movie_management_system.sql   # full database project
└── README.md
