/* =====================================================================
   MOVIE MANAGEMENT SYSTEM  -  Complete SQL Project
   Database : MySQL 8.0+ (MariaDB 10.5+ also works for most parts)
   Run with : mysql -u root -p < movie_management_system.sql

   CONTENTS
     PART 1   Database
     PART 2   Tables (10 tables, primary/foreign keys, constraints)
     PART 3   Indexes
     PART 4   Sample data
     PART 5   Views
     PART 6   Functions
     PART 7   Stored procedures
     PART 8   Triggers
     PART 9   Queries: SELECT, filters, JOINs
     PART 10  Queries: aggregates, GROUP BY, HAVING
     PART 11  Queries: subqueries, CTEs, window functions, UNION
     PART 12  Using procedures, functions, triggers (demo)
     PART 13  Transactions
     PART 14  Security (users and privileges)
     PART 15  Maintenance, backup, cleanup
   ===================================================================== */


/* =====================================================================
   PART 1 : DATABASE
   ===================================================================== */
DROP DATABASE IF EXISTS movie_project;

CREATE DATABASE movie_project
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE movie_project;


/* =====================================================================
   PART 2 : TABLES
   Order matters: a table must exist before another table points to it.

   Relationships
     directors  1 --- N  movies
     movies     N --- N  genres      (through movie_genres)
     movies     N --- N  actors      (through movie_cast)
     users      N --- N  movies      (through user_movies)
     users      1 --- N  reviews  N --- 1  movies
   ===================================================================== */

-- 2.1 Directors -------------------------------------------------------
CREATE TABLE directors (
    director_id   INT AUTO_INCREMENT PRIMARY KEY,
    full_name     VARCHAR(100) NOT NULL,
    birth_year    SMALLINT,
    country       VARCHAR(60),
    CONSTRAINT uq_director_name UNIQUE (full_name),
    CONSTRAINT chk_director_birth CHECK (birth_year IS NULL OR birth_year BETWEEN 1800 AND 2100)
);

-- 2.2 Genres ----------------------------------------------------------
CREATE TABLE genres (
    genre_id      INT AUTO_INCREMENT PRIMARY KEY,
    genre_name    VARCHAR(50) NOT NULL,
    CONSTRAINT uq_genre_name UNIQUE (genre_name)
);

-- 2.3 Movies ----------------------------------------------------------
CREATE TABLE movies (
    movie_id         INT AUTO_INCREMENT PRIMARY KEY,
    title            VARCHAR(200)  NOT NULL,
    director_id      INT           NOT NULL,
    release_year     SMALLINT      NOT NULL,
    duration_min     SMALLINT,
    imdb_rating      DECIMAL(3,1)  NOT NULL,
    movie_language   VARCHAR(40)   NOT NULL DEFAULT 'English',
    box_office_musd  DECIMAL(10,2),
    created_at       TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_movie UNIQUE (title, release_year),
    CONSTRAINT chk_movie_rating   CHECK (imdb_rating BETWEEN 0.0 AND 10.0),
    CONSTRAINT chk_movie_year     CHECK (release_year BETWEEN 1888 AND 2100),
    CONSTRAINT chk_movie_duration CHECK (duration_min IS NULL OR duration_min > 0),
    CONSTRAINT fk_movie_director  FOREIGN KEY (director_id)
        REFERENCES directors (director_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
);

-- 2.4 Movie <-> Genre (many-to-many) ----------------------------------
CREATE TABLE movie_genres (
    movie_id   INT NOT NULL,
    genre_id   INT NOT NULL,
    PRIMARY KEY (movie_id, genre_id),
    CONSTRAINT fk_mg_movie FOREIGN KEY (movie_id) REFERENCES movies (movie_id) ON DELETE CASCADE,
    CONSTRAINT fk_mg_genre FOREIGN KEY (genre_id) REFERENCES genres (genre_id) ON DELETE CASCADE
);

-- 2.5 Actors ----------------------------------------------------------
CREATE TABLE actors (
    actor_id     INT AUTO_INCREMENT PRIMARY KEY,
    full_name    VARCHAR(100) NOT NULL,
    birth_year   SMALLINT,
    country      VARCHAR(60),
    CONSTRAINT uq_actor_name UNIQUE (full_name)
);

-- 2.6 Movie <-> Actor (many-to-many, with the role played) ------------
CREATE TABLE movie_cast (
    movie_id    INT NOT NULL,
    actor_id    INT NOT NULL,
    role_name   VARCHAR(100),
    PRIMARY KEY (movie_id, actor_id),
    CONSTRAINT fk_mc_movie FOREIGN KEY (movie_id) REFERENCES movies (movie_id) ON DELETE CASCADE,
    CONSTRAINT fk_mc_actor FOREIGN KEY (actor_id) REFERENCES actors (actor_id) ON DELETE CASCADE
);

-- 2.7 Users -----------------------------------------------------------
CREATE TABLE users (
    user_id     INT AUTO_INCREMENT PRIMARY KEY,
    username    VARCHAR(50)  NOT NULL,
    email       VARCHAR(120) NOT NULL,
    joined_on   DATE         NOT NULL DEFAULT (CURRENT_DATE),
    is_active   BOOLEAN      NOT NULL DEFAULT 1,
    CONSTRAINT uq_username UNIQUE (username),
    CONSTRAINT uq_email    UNIQUE (email)
);

-- 2.8 Each user's personal movie list (your original "watched" idea) --
CREATE TABLE user_movies (
    user_id      INT           NOT NULL,
    movie_id     INT           NOT NULL,
    watched      BOOLEAN       NOT NULL DEFAULT 0,
    watched_on   DATE,
    user_rating  DECIMAL(3,1),
    PRIMARY KEY (user_id, movie_id),
    CONSTRAINT chk_um_rating CHECK (user_rating IS NULL OR user_rating BETWEEN 0.0 AND 10.0),
    CONSTRAINT fk_um_user  FOREIGN KEY (user_id)  REFERENCES users  (user_id)  ON DELETE CASCADE,
    CONSTRAINT fk_um_movie FOREIGN KEY (movie_id) REFERENCES movies (movie_id) ON DELETE CASCADE
);

-- 2.9 Written reviews (one review per user per movie) -----------------
CREATE TABLE reviews (
    review_id    INT AUTO_INCREMENT PRIMARY KEY,
    user_id      INT           NOT NULL,
    movie_id     INT           NOT NULL,
    rating       DECIMAL(3,1)  NOT NULL,
    review_text  TEXT,
    created_at   TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_one_review UNIQUE (user_id, movie_id),
    CONSTRAINT chk_review_rating CHECK (rating BETWEEN 0.0 AND 10.0),
    CONSTRAINT fk_rev_user  FOREIGN KEY (user_id)  REFERENCES users  (user_id)  ON DELETE CASCADE,
    CONSTRAINT fk_rev_movie FOREIGN KEY (movie_id) REFERENCES movies (movie_id) ON DELETE CASCADE
);

-- 2.10 Audit log (filled automatically by triggers in PART 8) ---------
CREATE TABLE audit_log (
    log_id        INT AUTO_INCREMENT PRIMARY KEY,
    table_name    VARCHAR(50)  NOT NULL,
    action_type   VARCHAR(10)  NOT NULL,
    record_id     INT,
    details       VARCHAR(255),
    changed_at    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
);


/* =====================================================================
   PART 3 : INDEXES  (make searches faster)
   Primary keys, UNIQUE constraints and foreign keys are already indexed.
   ===================================================================== */
CREATE INDEX idx_movies_year     ON movies (release_year);
CREATE INDEX idx_movies_rating   ON movies (imdb_rating);
CREATE INDEX idx_movies_director ON movies (director_id);
CREATE INDEX idx_reviews_movie   ON reviews (movie_id);
CREATE INDEX idx_um_watched      ON user_movies (watched);
CREATE INDEX idx_audit_table     ON audit_log (table_name, changed_at);

-- Check what the indexes look like
SHOW INDEX FROM movies;


/* =====================================================================
   PART 4 : SAMPLE DATA
   (Box office figures and ratings are approximate sample values.)
   ===================================================================== */

-- Directors
INSERT INTO directors (director_id, full_name, birth_year, country) VALUES
    (1, 'Christopher Nolan',     1970, 'United Kingdom'),
    (2, 'Quentin Tarantino',     1963, 'USA'),
    (3, 'Bong Joon-ho',          1969, 'South Korea'),
    (4, 'Francis Ford Coppola',  1939, 'USA'),
    (5, 'Hayao Miyazaki',        1941, 'Japan'),
    (6, 'Steven Spielberg',      1946, 'USA'),
    (7, 'S. S. Rajamouli',       1973, 'India'),
    (8, 'Martin Scorsese',       1942, 'USA');

-- Genres
INSERT INTO genres (genre_id, genre_name) VALUES
    (1, 'Action'), (2, 'Drama'), (3, 'Sci-Fi'), (4, 'Thriller'), (5, 'Crime'),
    (6, 'Animation'), (7, 'Fantasy'), (8, 'Adventure'), (9, 'Comedy');

-- Movies
INSERT INTO movies
    (movie_id, title, director_id, release_year, duration_min, imdb_rating, movie_language, box_office_musd)
VALUES
    ( 1, 'Inception',          1, 2010, 148, 8.8, 'English',  836.80),
    ( 2, 'The Dark Knight',    1, 2008, 152, 9.0, 'English', 1006.00),
    ( 3, 'Interstellar',       1, 2014, 169, 8.7, 'English',  701.80),
    ( 4, 'Pulp Fiction',       2, 1994, 154, 8.9, 'English',  213.90),
    ( 5, 'Django Unchained',   2, 2012, 165, 8.5, 'English',  426.00),
    ( 6, 'Parasite',           3, 2019, 132, 8.5, 'Korean',   262.00),
    ( 7, 'The Godfather',      4, 1972, 175, 9.2, 'English',  250.00),
    ( 8, 'Spirited Away',      5, 2001, 125, 8.6, 'Japanese', 395.80),
    ( 9, 'Jurassic Park',      6, 1993, 127, 8.2, 'English', 1058.00),
    (10, 'Schindler''s List',  6, 1993, 195, 9.0, 'English',  322.20),
    (11, 'RRR',                7, 2022, 187, 7.8, 'Telugu',   160.00),
    (12, 'The Departed',       8, 2006, 151, 8.5, 'English',  291.50);

-- Movie <-> Genre
INSERT INTO movie_genres (movie_id, genre_id) VALUES
    (1,1),(1,3),(1,4),
    (2,1),(2,5),(2,2),
    (3,3),(3,2),(3,8),
    (4,5),(4,2),
    (5,2),(5,1),
    (6,2),(6,4),
    (7,5),(7,2),
    (8,6),(8,7),(8,8),
    (9,8),(9,3),
    (10,2),
    (11,1),(11,2),
    (12,5),(12,4),(12,2);

-- Actors
INSERT INTO actors (actor_id, full_name, birth_year, country) VALUES
    ( 1, 'Leonardo DiCaprio',        1974, 'USA'),
    ( 2, 'Christian Bale',           1974, 'United Kingdom'),
    ( 3, 'Matthew McConaughey',      1969, 'USA'),
    ( 4, 'John Travolta',            1954, 'USA'),
    ( 5, 'Samuel L. Jackson',        1948, 'USA'),
    ( 6, 'Song Kang-ho',             1967, 'South Korea'),
    ( 7, 'Marlon Brando',            1924, 'USA'),
    ( 8, 'Al Pacino',                1940, 'USA'),
    ( 9, 'Sam Neill',                1947, 'New Zealand'),
    (10, 'Liam Neeson',              1952, 'United Kingdom'),
    (11, 'N. T. Rama Rao Jr.',       1983, 'India'),
    (12, 'Ram Charan',               1985, 'India'),
    (13, 'Heath Ledger',             1979, 'Australia'),
    (14, 'Matt Damon',               1970, 'USA'),
    (15, 'Joseph Gordon-Levitt',     1981, 'USA'),
    (16, 'Jamie Foxx',               1967, 'USA');

-- Cast
INSERT INTO movie_cast (movie_id, actor_id, role_name) VALUES
    ( 1,  1, 'Dom Cobb'),
    ( 1, 15, 'Arthur'),
    ( 2,  2, 'Bruce Wayne'),
    ( 2, 13, 'The Joker'),
    ( 3,  3, 'Cooper'),
    ( 4,  4, 'Vincent Vega'),
    ( 4,  5, 'Jules Winnfield'),
    ( 5,  1, 'Calvin Candie'),
    ( 5, 16, 'Django'),
    ( 5,  5, 'Stephen'),
    ( 6,  6, 'Kim Ki-taek'),
    ( 7,  7, 'Vito Corleone'),
    ( 7,  8, 'Michael Corleone'),
    ( 9,  9, 'Dr. Alan Grant'),
    ( 9,  5, 'Ray Arnold'),
    (10, 10, 'Oskar Schindler'),
    (11, 11, 'Komaram Bheem'),
    (11, 12, 'Alluri Sitarama Raju'),
    (12,  1, 'Billy Costigan'),
    (12, 14, 'Colin Sullivan');

-- Users
INSERT INTO users (user_id, username, email, joined_on, is_active) VALUES
    (1, 'asha',  'asha@example.com',  '2023-11-05', 1),
    (2, 'ravi',  'ravi@example.com',  '2023-12-12', 1),
    (3, 'meera', 'meera@example.com', '2024-01-20', 1),
    (4, 'kiran', 'kiran@example.com', '2024-02-08', 1),
    (5, 'sana',  'sana@example.com',  '2024-03-15', 0);

-- Personal movie lists
INSERT INTO user_movies (user_id, movie_id, watched, watched_on, user_rating) VALUES
    (1,  1, 1, '2024-01-10', 9.0),
    (1,  2, 1, '2024-02-14', 9.5),
    (1,  3, 0, NULL,         NULL),
    (1,  6, 1, '2024-03-02', 8.5),
    (2,  1, 1, '2024-01-20', 8.5),
    (2,  4, 1, '2024-04-05', 9.0),
    (2,  7, 0, NULL,         NULL),
    (2, 11, 1, '2024-05-11', 8.0),
    (3,  8, 1, '2024-02-02', 9.0),
    (3,  6, 1, '2024-02-20', 8.0),
    (3,  9, 0, NULL,         NULL),
    (4,  2, 1, '2024-06-01', 9.0),
    (4, 10, 1, '2024-06-15', 9.5),
    (4, 12, 1, '2024-07-01', 8.5),
    (5,  3, 1, '2024-08-10', 8.5),
    (5,  5, 0, NULL,         NULL),
    (5,  7, 1, '2024-09-01', 9.5);

-- Reviews
INSERT INTO reviews (user_id, movie_id, rating, review_text) VALUES
    (1, 1, 9.0, 'Layers of dreams and a perfect ending.'),
    (1, 2, 9.5, 'The Joker alone makes this unforgettable.'),
    (2, 4, 9.0, 'Sharp dialogue and a brilliant structure.'),
    (2, 11, 8.0, 'Pure spectacle and great energy.'),
    (3, 8, 9.0, 'Beautiful animation with real heart.'),
    (3, 6, 8.0, 'Clever, funny and then very dark.'),
    (4, 10, 9.5, 'Heavy, important and very well made.'),
    (4, 12, 8.5, 'A tense crime story with a great cast.'),
    (5, 7, 9.5, 'The standard for crime dramas.');


/* =====================================================================
   PART 5 : VIEWS  (saved queries that act like tables)
   ===================================================================== */

-- 5.1 Every movie with its director and all genres in one row
CREATE OR REPLACE VIEW v_movie_details AS
SELECT
    m.movie_id,
    m.title,
    m.release_year,
    d.full_name AS director,
    GROUP_CONCAT(DISTINCT g.genre_name ORDER BY g.genre_name SEPARATOR ', ') AS genres,
    m.duration_min,
    m.movie_language,
    m.imdb_rating,
    m.box_office_musd
FROM movies m
JOIN directors d        ON d.director_id = m.director_id
LEFT JOIN movie_genres mg ON mg.movie_id = m.movie_id
LEFT JOIN genres g        ON g.genre_id  = mg.genre_id
GROUP BY m.movie_id, m.title, m.release_year, d.full_name,
         m.duration_min, m.movie_language, m.imdb_rating, m.box_office_musd;

-- 5.2 Movies each user still wants to watch
CREATE OR REPLACE VIEW v_user_watchlist AS
SELECT
    u.user_id,
    u.username,
    m.title,
    d.full_name AS director,
    m.imdb_rating
FROM user_movies um
JOIN users u     ON u.user_id     = um.user_id
JOIN movies m    ON m.movie_id    = um.movie_id
JOIN directors d ON d.director_id = m.director_id
WHERE um.watched = 0;

-- 5.3 Director statistics
CREATE OR REPLACE VIEW v_director_stats AS
SELECT
    d.director_id,
    d.full_name,
    COUNT(m.movie_id)            AS total_movies,
    ROUND(AVG(m.imdb_rating), 2) AS avg_rating,
    MAX(m.imdb_rating)           AS best_rating,
    SUM(m.box_office_musd)       AS total_box_office_musd
FROM directors d
LEFT JOIN movies m ON m.director_id = d.director_id
GROUP BY d.director_id, d.full_name;

-- 5.4 Movies ranked by rating
CREATE OR REPLACE VIEW v_top_rated AS
SELECT
    RANK() OVER (ORDER BY imdb_rating DESC) AS position,
    title,
    release_year,
    imdb_rating
FROM movies;

-- 5.5 Per-user viewing summary
CREATE OR REPLACE VIEW v_user_summary AS
SELECT
    u.user_id,
    u.username,
    COUNT(um.movie_id)              AS movies_in_list,
    COALESCE(SUM(um.watched = 1),0) AS watched,
    COALESCE(SUM(um.watched = 0),0) AS to_watch,
    ROUND(AVG(um.user_rating), 2)   AS avg_rating_given
FROM users u
LEFT JOIN user_movies um ON um.user_id = u.user_id
GROUP BY u.user_id, u.username;


/* =====================================================================
   PART 6 : FUNCTIONS  (return one value)
   DELIMITER is changed so MySQL does not stop at the first ';' inside.
   ===================================================================== */
DELIMITER //

-- 6.1 Turns a rating into a text label
CREATE FUNCTION fn_rating_label(p_rating DECIMAL(3,1))
RETURNS VARCHAR(20)
DETERMINISTIC
BEGIN
    RETURN CASE
        WHEN p_rating >= 9.0 THEN 'Masterpiece'
        WHEN p_rating >= 8.5 THEN 'Excellent'
        WHEN p_rating >= 8.0 THEN 'Great'
        WHEN p_rating >= 7.0 THEN 'Good'
        ELSE 'Average'
    END;
END //

-- 6.2 Average rating that our users gave a movie
CREATE FUNCTION fn_movie_user_avg(p_movie_id INT)
RETURNS DECIMAL(4,2)
READS SQL DATA
BEGIN
    DECLARE v_avg DECIMAL(4,2);
    SELECT AVG(user_rating) INTO v_avg
    FROM user_movies
    WHERE movie_id = p_movie_id;
    RETURN v_avg;
END //

DELIMITER ;


/* =====================================================================
   PART 7 : STORED PROCEDURES  (reusable commands, like Python functions)
   ===================================================================== */
DELIMITER //

-- 7.1 Add a movie (creates the director if new). Returns the new id.
CREATE PROCEDURE sp_add_movie(
    IN  p_title     VARCHAR(200),
    IN  p_director  VARCHAR(100),
    IN  p_year      SMALLINT,
    IN  p_duration  SMALLINT,
    IN  p_rating    DECIMAL(3,1),
    IN  p_language  VARCHAR(40),
    OUT p_movie_id  INT
)
BEGIN
    DECLARE v_director_id INT DEFAULT NULL;

    -- If anything fails, undo everything and show the error
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT director_id INTO v_director_id
    FROM directors
    WHERE full_name = p_director
    LIMIT 1;

    IF v_director_id IS NULL THEN
        INSERT INTO directors (full_name) VALUES (p_director);
        SET v_director_id = LAST_INSERT_ID();
    END IF;

    INSERT INTO movies (title, director_id, release_year, duration_min, imdb_rating, movie_language)
    VALUES (p_title, v_director_id, p_year, p_duration, p_rating, p_language);

    SET p_movie_id = LAST_INSERT_ID();

    COMMIT;
END //

-- 7.2 Attach a genre to a movie (creates the genre if it is new)
CREATE PROCEDURE sp_add_genre_to_movie(IN p_movie_id INT, IN p_genre VARCHAR(50))
BEGIN
    INSERT IGNORE INTO genres (genre_name) VALUES (p_genre);

    INSERT IGNORE INTO movie_genres (movie_id, genre_id)
    SELECT p_movie_id, genre_id FROM genres WHERE genre_name = p_genre;
END //

-- 7.3 Mark a movie as watched for a user (adds it to their list if missing)
CREATE PROCEDURE sp_mark_watched(IN p_user_id INT, IN p_movie_id INT, IN p_user_rating DECIMAL(3,1))
BEGIN
    INSERT INTO user_movies (user_id, movie_id, watched, watched_on, user_rating)
    VALUES (p_user_id, p_movie_id, 1, CURRENT_DATE, p_user_rating)
    ON DUPLICATE KEY UPDATE
        watched     = 1,
        watched_on  = COALESCE(watched_on, CURRENT_DATE),
        user_rating = COALESCE(p_user_rating, user_rating);
END //

-- 7.4 Search by title, director or actor name
CREATE PROCEDURE sp_search_movies(IN p_text VARCHAR(100))
BEGIN
    SELECT DISTINCT m.movie_id, m.title, m.release_year, d.full_name AS director, m.imdb_rating
    FROM movies m
    JOIN directors d          ON d.director_id = m.director_id
    LEFT JOIN movie_cast mc   ON mc.movie_id   = m.movie_id
    LEFT JOIN actors a        ON a.actor_id    = mc.actor_id
    WHERE m.title       LIKE CONCAT('%', p_text, '%')
       OR d.full_name   LIKE CONCAT('%', p_text, '%')
       OR a.full_name   LIKE CONCAT('%', p_text, '%')
    ORDER BY m.imdb_rating DESC;
END //

-- 7.5 Full report for one user (two result sets)
CREATE PROCEDURE sp_user_report(IN p_user_id INT)
BEGIN
    SELECT * FROM v_user_summary WHERE user_id = p_user_id;

    SELECT
        m.title,
        IF(um.watched = 1, 'Yes', 'No') AS watched,
        um.watched_on,
        um.user_rating,
        m.imdb_rating
    FROM user_movies um
    JOIN movies m ON m.movie_id = um.movie_id
    WHERE um.user_id = p_user_id
    ORDER BY um.watched DESC, m.title;
END //

-- 7.6 Delete a movie (cast, genres, lists and reviews go with it)
CREATE PROCEDURE sp_delete_movie(IN p_movie_id INT)
BEGIN
    DELETE FROM movies WHERE movie_id = p_movie_id;
    SELECT ROW_COUNT() AS movies_deleted;
END //

-- 7.7 Movies between two years
CREATE PROCEDURE sp_movies_between(IN p_from SMALLINT, IN p_to SMALLINT)
BEGIN
    SELECT title, release_year, imdb_rating
    FROM movies
    WHERE release_year BETWEEN p_from AND p_to
    ORDER BY release_year, title;
END //

DELIMITER ;


/* =====================================================================
   PART 8 : TRIGGERS  (run automatically when data changes)
   Created after the sample data so the audit log starts empty.
   ===================================================================== */
DELIMITER //

-- 8.1 Log every new movie
CREATE TRIGGER trg_movies_after_insert
AFTER INSERT ON movies
FOR EACH ROW
BEGIN
    INSERT INTO audit_log (table_name, action_type, record_id, details)
    VALUES ('movies', 'INSERT', NEW.movie_id, CONCAT('Added movie: ', NEW.title));
END //

-- 8.2 Log title / rating changes
CREATE TRIGGER trg_movies_after_update
AFTER UPDATE ON movies
FOR EACH ROW
BEGIN
    IF OLD.imdb_rating <> NEW.imdb_rating OR OLD.title <> NEW.title THEN
        INSERT INTO audit_log (table_name, action_type, record_id, details)
        VALUES ('movies', 'UPDATE', NEW.movie_id,
                CONCAT('title: ', OLD.title, ' -> ', NEW.title,
                       ' | rating: ', OLD.imdb_rating, ' -> ', NEW.imdb_rating));
    END IF;
END //

-- 8.3 Log deletions
CREATE TRIGGER trg_movies_after_delete
AFTER DELETE ON movies
FOR EACH ROW
BEGIN
    INSERT INTO audit_log (table_name, action_type, record_id, details)
    VALUES ('movies', 'DELETE', OLD.movie_id, CONCAT('Deleted movie: ', OLD.title));
END //

-- 8.4 Fill in watched_on automatically when a movie is added as watched
CREATE TRIGGER trg_um_before_insert
BEFORE INSERT ON user_movies
FOR EACH ROW
BEGIN
    IF NEW.watched = 1 AND NEW.watched_on IS NULL THEN
        SET NEW.watched_on = CURRENT_DATE;
    END IF;
END //

-- 8.5 ...and when an existing entry changes from unwatched to watched
CREATE TRIGGER trg_um_before_update
BEFORE UPDATE ON user_movies
FOR EACH ROW
BEGIN
    IF NEW.watched = 1 AND OLD.watched = 0 AND NEW.watched_on IS NULL THEN
        SET NEW.watched_on = CURRENT_DATE;
    END IF;
END //

-- 8.6 Do not let inactive users write reviews
CREATE TRIGGER trg_reviews_before_insert
BEFORE INSERT ON reviews
FOR EACH ROW
BEGIN
    DECLARE v_active BOOLEAN;
    SELECT is_active INTO v_active FROM users WHERE user_id = NEW.user_id;
    IF v_active = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Inactive users cannot write reviews';
    END IF;
END //

DELIMITER ;


/* =====================================================================
   PART 9 : QUERIES - SELECT, FILTERS, JOINS
   ===================================================================== */

-- 9.1 Everything in a movie table
SELECT * FROM movies;

-- 9.2 Chosen columns, sorted
SELECT title, release_year, imdb_rating
FROM movies
ORDER BY imdb_rating DESC, title ASC;

-- 9.3 Filters
SELECT * FROM movies WHERE release_year = 2010;
SELECT * FROM movies WHERE imdb_rating >= 8.8;
SELECT * FROM movies WHERE release_year BETWEEN 2000 AND 2015;
SELECT * FROM movies WHERE movie_language <> 'English';
SELECT * FROM movies WHERE title LIKE '%the%';
SELECT * FROM movies WHERE release_year IN (1993, 1994, 2008);
SELECT * FROM movies WHERE imdb_rating >= 8.5 AND duration_min < 150;
SELECT * FROM movies ORDER BY box_office_musd DESC LIMIT 5;

-- 9.4 INNER JOIN: movie + director
SELECT m.title, m.release_year, d.full_name AS director, d.country
FROM movies m
INNER JOIN directors d ON d.director_id = m.director_id
ORDER BY d.full_name, m.release_year;

-- 9.5 JOIN across many tables: movie + genres
SELECT m.title, g.genre_name
FROM movies m
JOIN movie_genres mg ON mg.movie_id = m.movie_id
JOIN genres g        ON g.genre_id  = mg.genre_id
ORDER BY m.title, g.genre_name;

-- 9.6 Cast list with roles
SELECT m.title, a.full_name AS actor, mc.role_name
FROM movie_cast mc
JOIN movies m ON m.movie_id = mc.movie_id
JOIN actors a ON a.actor_id = mc.actor_id
ORDER BY m.title, a.full_name;

-- 9.7 LEFT JOIN: movies even if nobody has watched them
SELECT m.title, COUNT(um.user_id) AS times_in_lists
FROM movies m
LEFT JOIN user_movies um ON um.movie_id = m.movie_id
GROUP BY m.movie_id, m.title
ORDER BY times_in_lists DESC, m.title;

-- 9.8 Movies with NO reviews (LEFT JOIN + IS NULL)
SELECT m.title
FROM movies m
LEFT JOIN reviews r ON r.movie_id = m.movie_id
WHERE r.review_id IS NULL;

-- 9.9 Which movies has each user watched?
SELECT u.username, m.title, um.watched_on, um.user_rating
FROM user_movies um
JOIN users u  ON u.user_id  = um.user_id
JOIN movies m ON m.movie_id = um.movie_id
WHERE um.watched = 1
ORDER BY u.username, um.watched_on;

-- 9.10 Reviews with user and movie names
SELECT u.username, m.title, r.rating, r.review_text
FROM reviews r
JOIN users u  ON u.user_id  = r.user_id
JOIN movies m ON m.movie_id = r.movie_id
ORDER BY r.rating DESC;

-- 9.11 SELF JOIN: pairs of movies by the same director
SELECT a.title AS movie_1, b.title AS movie_2, d.full_name AS director
FROM movies a
JOIN movies b     ON a.director_id = b.director_id AND a.movie_id < b.movie_id
JOIN directors d  ON d.director_id = a.director_id
ORDER BY d.full_name, a.title;

-- 9.12 Actors who worked with more than one director (via cast + movies)
SELECT a.full_name AS actor, COUNT(DISTINCT m.director_id) AS directors_worked_with
FROM actors a
JOIN movie_cast mc ON mc.actor_id = a.actor_id
JOIN movies m      ON m.movie_id  = mc.movie_id
GROUP BY a.actor_id, a.full_name
HAVING COUNT(DISTINCT m.director_id) > 1;

-- 9.13 Use the views
SELECT * FROM v_movie_details ORDER BY imdb_rating DESC;
SELECT * FROM v_user_watchlist ORDER BY username, imdb_rating DESC;
SELECT * FROM v_director_stats ORDER BY avg_rating DESC;
SELECT * FROM v_top_rated;
SELECT * FROM v_user_summary;


/* =====================================================================
   PART 10 : AGGREGATES, GROUP BY, HAVING
   ===================================================================== */

-- 10.1 Overall numbers
SELECT
    COUNT(*)                     AS total_movies,
    ROUND(AVG(imdb_rating), 2)   AS average_rating,
    MIN(imdb_rating)             AS lowest_rating,
    MAX(imdb_rating)             AS highest_rating,
    SUM(box_office_musd)         AS total_box_office_musd,
    ROUND(AVG(duration_min), 0)  AS avg_duration_min
FROM movies;

-- 10.2 Movies per genre
SELECT g.genre_name, COUNT(*) AS movies, ROUND(AVG(m.imdb_rating), 2) AS avg_rating
FROM genres g
JOIN movie_genres mg ON mg.genre_id = g.genre_id
JOIN movies m        ON m.movie_id  = mg.movie_id
GROUP BY g.genre_id, g.genre_name
ORDER BY movies DESC, avg_rating DESC;

-- 10.3 Movies per language
SELECT movie_language, COUNT(*) AS movies
FROM movies
GROUP BY movie_language
ORDER BY movies DESC;

-- 10.4 Movies per decade
SELECT CONCAT(FLOOR(release_year / 10) * 10, 's') AS decade,
       COUNT(*)                                   AS movies,
       ROUND(AVG(imdb_rating), 2)                 AS avg_rating
FROM movies
GROUP BY FLOOR(release_year / 10)
ORDER BY FLOOR(release_year / 10);

-- 10.5 HAVING: directors with 2 or more movies
SELECT d.full_name, COUNT(*) AS movies
FROM directors d
JOIN movies m ON m.director_id = d.director_id
GROUP BY d.director_id, d.full_name
HAVING COUNT(*) >= 2
ORDER BY movies DESC;

-- 10.6 Most-watched movies
SELECT m.title, COUNT(*) AS times_watched
FROM user_movies um
JOIN movies m ON m.movie_id = um.movie_id
WHERE um.watched = 1
GROUP BY m.movie_id, m.title
ORDER BY times_watched DESC, m.title;

-- 10.7 Users' average rating versus the IMDb rating
SELECT m.title,
       m.imdb_rating,
       ROUND(AVG(um.user_rating), 2)                AS our_users_avg,
       ROUND(AVG(um.user_rating) - m.imdb_rating, 2) AS difference
FROM movies m
JOIN user_movies um ON um.movie_id = m.movie_id
WHERE um.user_rating IS NOT NULL
GROUP BY m.movie_id, m.title, m.imdb_rating
ORDER BY difference DESC;

-- 10.8 CASE: group movies into rating bands
SELECT
    CASE
        WHEN imdb_rating >= 9.0 THEN '9.0 and above'
        WHEN imdb_rating >= 8.5 THEN '8.5 - 8.9'
        WHEN imdb_rating >= 8.0 THEN '8.0 - 8.4'
        ELSE 'below 8.0'
    END AS rating_band,
    COUNT(*) AS movies
FROM movies
GROUP BY rating_band
ORDER BY MIN(imdb_rating) DESC;

-- 10.9 Box office by director (with a grand total row)
SELECT COALESCE(d.full_name, 'ALL DIRECTORS') AS director,
       SUM(m.box_office_musd)                 AS box_office_musd
FROM movies m
JOIN directors d ON d.director_id = m.director_id
GROUP BY d.full_name WITH ROLLUP;


/* =====================================================================
   PART 11 : SUBQUERIES, CTEs, WINDOW FUNCTIONS, UNION
   ===================================================================== */

-- 11.1 Subquery: movies rated above the average
SELECT title, imdb_rating
FROM movies
WHERE imdb_rating > (SELECT AVG(imdb_rating) FROM movies)
ORDER BY imdb_rating DESC;

-- 11.2 Subquery with IN: movies of directors from the USA
SELECT title, release_year
FROM movies
WHERE director_id IN (SELECT director_id FROM directors WHERE country = 'USA');

-- 11.3 EXISTS: movies that at least one user reviewed
SELECT m.title
FROM movies m
WHERE EXISTS (SELECT 1 FROM reviews r WHERE r.movie_id = m.movie_id);

-- 11.4 NOT EXISTS: users who have not watched anything
SELECT u.username
FROM users u
WHERE NOT EXISTS (SELECT 1 FROM user_movies um WHERE um.user_id = u.user_id AND um.watched = 1);

-- 11.5 Highest-rated movie of each director (correlated subquery)
SELECT m.title, m.imdb_rating, d.full_name AS director
FROM movies m
JOIN directors d ON d.director_id = m.director_id
WHERE m.imdb_rating = (SELECT MAX(m2.imdb_rating)
                       FROM movies m2
                       WHERE m2.director_id = m.director_id)
ORDER BY d.full_name;

-- 11.6 CTE (WITH): popularity per movie
WITH watch_counts AS (
    SELECT movie_id, COUNT(*) AS views
    FROM user_movies
    WHERE watched = 1
    GROUP BY movie_id
)
SELECT m.title, COALESCE(w.views, 0) AS views
FROM movies m
LEFT JOIN watch_counts w ON w.movie_id = m.movie_id
ORDER BY views DESC, m.title;

-- 11.7 Two CTEs chained: directors above the overall average rating
WITH director_avg AS (
    SELECT director_id, AVG(imdb_rating) AS avg_rating
    FROM movies
    GROUP BY director_id
),
overall AS (
    SELECT AVG(imdb_rating) AS overall_avg FROM movies
)
SELECT d.full_name, ROUND(da.avg_rating, 2) AS avg_rating
FROM director_avg da
JOIN directors d ON d.director_id = da.director_id
CROSS JOIN overall o
WHERE da.avg_rating > o.overall_avg
ORDER BY da.avg_rating DESC;

-- 11.8 Window function: rank movies inside each director
SELECT d.full_name AS director,
       m.title,
       m.imdb_rating,
       RANK() OVER (PARTITION BY m.director_id ORDER BY m.imdb_rating DESC) AS rank_in_director
FROM movies m
JOIN directors d ON d.director_id = m.director_id
ORDER BY d.full_name, rank_in_director;

-- 11.9 Window function: running total of box office by release year
SELECT title,
       release_year,
       box_office_musd,
       SUM(box_office_musd) OVER (ORDER BY release_year, movie_id) AS running_total_musd
FROM movies
ORDER BY release_year, movie_id;

-- 11.10 Window function: compare each movie with the one before it
SELECT title,
       release_year,
       imdb_rating,
       LAG(imdb_rating) OVER (ORDER BY release_year, movie_id) AS previous_rating
FROM movies
ORDER BY release_year, movie_id;

-- 11.11 Top 2 movies per genre (ROW_NUMBER inside a CTE)
WITH ranked AS (
    SELECT g.genre_name, m.title, m.imdb_rating,
           ROW_NUMBER() OVER (PARTITION BY g.genre_id ORDER BY m.imdb_rating DESC, m.title) AS rn
    FROM genres g
    JOIN movie_genres mg ON mg.genre_id = g.genre_id
    JOIN movies m        ON m.movie_id  = mg.movie_id
)
SELECT genre_name, title, imdb_rating
FROM ranked
WHERE rn <= 2
ORDER BY genre_name, rn;

-- 11.12 UNION: one list of every person in the database
SELECT full_name, 'Director' AS person_type FROM directors
UNION
SELECT full_name, 'Actor'    AS person_type FROM actors
ORDER BY full_name;

-- 11.13 Date functions: how long each user has been a member
SELECT username,
       joined_on,
       TIMESTAMPDIFF(MONTH, joined_on, CURRENT_DATE) AS months_member
FROM users
ORDER BY joined_on;


/* =====================================================================
   PART 12 : USING PROCEDURES, FUNCTIONS AND TRIGGERS (demo)
   ===================================================================== */

-- 12.1 Functions inside a query
SELECT title,
       imdb_rating,
       fn_rating_label(imdb_rating) AS label,
       fn_movie_user_avg(movie_id)  AS users_avg
FROM movies
ORDER BY imdb_rating DESC;

-- 12.2 Add a new movie (the trigger writes to audit_log by itself)
CALL sp_add_movie('Whiplash', 'Damien Chazelle', 2014, 106, 8.5, 'English', @new_movie_id);
SELECT @new_movie_id AS new_movie_id;

CALL sp_add_genre_to_movie(@new_movie_id, 'Drama');
CALL sp_add_genre_to_movie(@new_movie_id, 'Music');

-- 12.3 Mark it as watched by user 1 (watched_on filled automatically)
CALL sp_mark_watched(1, @new_movie_id, 9.0);

-- 12.4 Search
CALL sp_search_movies('nolan');
CALL sp_search_movies('leonardo');

-- 12.5 Report for one user (shows two result sets)
CALL sp_user_report(1);

-- 12.6 Movies between two years
CALL sp_movies_between(2000, 2014);

-- 12.7 Update a rating (trigger logs the change)
UPDATE movies SET imdb_rating = 8.9 WHERE movie_id = 1;
UPDATE movies SET imdb_rating = 8.8 WHERE movie_id = 1;

-- 12.8 The constraint and trigger errors you should expect
-- (uncomment one at a time to see the error)
-- INSERT INTO movies (title, director_id, release_year, imdb_rating) VALUES ('Bad', 1, 2020, 15.0);   -- rating check fails
-- INSERT INTO movies (title, director_id, release_year, imdb_rating) VALUES ('Bad', 99, 2020, 5.0);   -- foreign key fails
-- INSERT INTO reviews (user_id, movie_id, rating) VALUES (5, 1, 8.0);                                  -- inactive user
-- DELETE FROM directors WHERE director_id = 1;                                                         -- RESTRICT blocks it

-- 12.9 Delete the demo movie (cascade removes its genres and list entries)
CALL sp_delete_movie(@new_movie_id);

-- 12.10 Look at what the triggers recorded
SELECT * FROM audit_log ORDER BY log_id;


/* =====================================================================
   PART 13 : TRANSACTIONS  (all-or-nothing changes)
   ===================================================================== */

-- 13.1 Change is undone with ROLLBACK
START TRANSACTION;
    UPDATE movies SET imdb_rating = 1.0 WHERE movie_id = 2;
    SELECT title, imdb_rating FROM movies WHERE movie_id = 2;   -- shows 1.0
ROLLBACK;
SELECT title, imdb_rating FROM movies WHERE movie_id = 2;       -- back to 9.0

-- 13.2 Change is kept with COMMIT
START TRANSACTION;
    INSERT INTO users (username, email) VALUES ('tester', 'tester@example.com');
    SET @tester_id = LAST_INSERT_ID();
    INSERT INTO user_movies (user_id, movie_id, watched, user_rating) VALUES (@tester_id, 1, 1, 8.0);
COMMIT;

-- 13.3 SAVEPOINT: undo only part of a transaction
START TRANSACTION;
    INSERT INTO user_movies (user_id, movie_id, watched) VALUES (@tester_id, 2, 0);
    SAVEPOINT after_first;
    INSERT INTO user_movies (user_id, movie_id, watched) VALUES (@tester_id, 3, 0);
    ROLLBACK TO SAVEPOINT after_first;   -- only the movie 3 row is undone
COMMIT;

SELECT * FROM user_movies WHERE user_id = @tester_id;

-- Clean up the test user (their list goes too because of ON DELETE CASCADE)
DELETE FROM users WHERE user_id = @tester_id;


/* =====================================================================
   PART 14 : SECURITY  (users and privileges)
   Commented out: needs an admin account. Change the passwords first.
   ===================================================================== */
-- CREATE USER 'movie_reader'@'localhost' IDENTIFIED BY 'ChangeMe_Reader1!';
-- GRANT SELECT ON movie_project.* TO 'movie_reader'@'localhost';

-- CREATE USER 'movie_editor'@'localhost' IDENTIFIED BY 'ChangeMe_Editor1!';
-- GRANT SELECT, INSERT, UPDATE, DELETE ON movie_project.* TO 'movie_editor'@'localhost';
-- GRANT EXECUTE ON movie_project.* TO 'movie_editor'@'localhost';

-- SHOW GRANTS FOR 'movie_reader'@'localhost';
-- DROP USER 'movie_reader'@'localhost';
-- DROP USER 'movie_editor'@'localhost';


/* =====================================================================
   PART 15 : MAINTENANCE, BACKUP, CLEANUP
   ===================================================================== */

-- 15.1 Inspect the project
SHOW TABLES;
DESCRIBE movies;
SHOW CREATE TABLE movies;
SHOW TRIGGERS;
SHOW PROCEDURE STATUS WHERE Db = 'movie_project';
SHOW FUNCTION STATUS  WHERE Db = 'movie_project';

-- 15.2 See how MySQL runs a query (check that an index is used)
EXPLAIN SELECT * FROM movies WHERE release_year = 2010;

-- 15.3 Row counts for every table
SELECT 'directors'    AS table_name, COUNT(*) AS rows_count FROM directors
UNION ALL SELECT 'genres',        COUNT(*) FROM genres
UNION ALL SELECT 'movies',        COUNT(*) FROM movies
UNION ALL SELECT 'movie_genres',  COUNT(*) FROM movie_genres
UNION ALL SELECT 'actors',        COUNT(*) FROM actors
UNION ALL SELECT 'movie_cast',    COUNT(*) FROM movie_cast
UNION ALL SELECT 'users',         COUNT(*) FROM users
UNION ALL SELECT 'user_movies',   COUNT(*) FROM user_movies
UNION ALL SELECT 'reviews',       COUNT(*) FROM reviews
UNION ALL SELECT 'audit_log',     COUNT(*) FROM audit_log;

-- 15.4 Backup and restore (run these in the terminal, not in MySQL)
--   mysqldump -u root -p movie_project > movie_project_backup.sql
--   mysql     -u root -p movie_project < movie_project_backup.sql

-- 15.5 Empty tables / remove everything (commented out on purpose)
-- DELETE FROM user_movies;                     -- clear every user's list
-- SET FOREIGN_KEY_CHECKS = 0;
-- TRUNCATE TABLE audit_log;
-- SET FOREIGN_KEY_CHECKS = 1;
-- DROP VIEW IF EXISTS v_movie_details, v_user_watchlist, v_director_stats, v_top_rated, v_user_summary;
-- DROP DATABASE IF EXISTS movie_project;
