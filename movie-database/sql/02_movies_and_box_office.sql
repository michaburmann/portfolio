-- =====================================================================
-- 02_movies_and_box_office.sql
-- Movie side of movie_db: movie, genre, movie_genre, actor, movie_actor,
-- movie_award, box_office (incl. matching box_office to movie)
--
-- PREREQUISITE
--   The staging tables raw_meta and raw_sales exist and are filled
--   (01_staging_import.sql has run).
--
-- HOW TO RUN (first build)
--   pgAdmin -> right-click movie_db -> Query Tool -> paste this whole
--   file -> F5. The tables must not exist yet.
--   Everything runs as one transaction: if one statement fails, nothing
--   is saved. Run ROLLBACK; once, fix the problem and run the file again.
--
-- APPROACH
--   1. Load each table from the staging data with simple conversions.
--   2. Fix known problems afterwards with small UPDATE statements.
--
-- KNOWN LIMITATIONS (accepted to keep the code simple)
--   - Garbled titles (e.g. 'KaijÃƒÂ» no kodomo') are not repaired.
--     Costs 24 of 8,017 matches.
--   - 313 cast lists were cut off at 254 characters by the scraper,
--     so the last actor name of those films is a fragment (e.g. 'Sa');
--     this adds 295 extra movie_actor rows.
--   - 8 sales rows without a title are left out of box_office.
--   - 46 vague sales release dates ('April', '2020 (Canceled)') stay NULL.
--
-- EXPECTED ROW COUNTS
--   movie 11,364 | genre 27 | movie_genre 27,051 | movie_award 6,409
--   movie_actor 48,284 | box_office 30,604
--   (7,993 unique / 26 ambiguous / 22,585 unmatched)
-- =====================================================================

BEGIN;


-- ---------------------------------------------------------------------
-- 1. movie  (source: raw_meta, one row per film)
-- ---------------------------------------------------------------------
CREATE TABLE movie (
    metacritic_url TEXT PRIMARY KEY,
    title          TEXT NOT NULL,
    title_norm     TEXT NOT NULL,     -- lowercase title, used for matching
    release_date   DATE,
    release_year   SMALLINT,          -- year of release_date, used for matching
    studio         TEXT,
    director       TEXT,              -- 2 co-directed films keep 'Name1,Name2'
    mpaa_rating    TEXT,
    runtime        SMALLINT,
    summary        TEXT,
    meta_score     SMALLINT,
    user_score     REAL
);

INSERT INTO movie (metacritic_url, title, title_norm, release_date, release_year,
                   studio, director, mpaa_rating, runtime, summary,
                   meta_score, user_score)
SELECT
    url,
    title,
    LOWER(TRIM(title)),                                       -- ' The Matrix' -> 'the matrix'
    TO_DATE(rel_date, 'DD/MM/YYYY'),                          -- '11/03/2016' -> 2016-03-11
    EXTRACT(YEAR FROM TO_DATE(rel_date, 'DD/MM/YYYY')),       -- 2016
    studio,
    director,
    TRIM(REPLACE(rating, '|', '')),                           -- '| PG-13' -> 'PG-13'
    runtime::SMALLINT,
    summary,
    metascore::SMALLINT,
    REPLACE(userscore, ',', '.')::REAL                        -- '7,7' -> 7.7
FROM raw_meta;

-- Three spellings of "no rating" become one value
UPDATE movie SET mpaa_rating = 'Not Rated' WHERE mpaa_rating IN ('Unrated', 'NR');

-- Two typos become PG-13
UPDATE movie SET mpaa_rating = 'PG-13'     WHERE mpaa_rating IN ('PG--13', 'PG-13`');


-- ---------------------------------------------------------------------
-- 2. genre + movie_genre  (source: raw_meta.genre, e.g. 'Action,Sci-Fi')
--    STRING_TO_ARRAY cuts the text at each comma; UNNEST turns the
--    pieces into separate rows. One row per film per genre.
-- ---------------------------------------------------------------------
CREATE TABLE genre (
    genre_id   SERIAL PRIMARY KEY,
    genre_name TEXT NOT NULL UNIQUE
);

INSERT INTO genre (genre_name)
SELECT DISTINCT TRIM(g)
FROM raw_meta, UNNEST(STRING_TO_ARRAY(genre, ',')) AS g
ORDER BY 1;

CREATE TABLE movie_genre (
    metacritic_url TEXT NOT NULL REFERENCES movie (metacritic_url),
    genre_id       INT  NOT NULL REFERENCES genre (genre_id),
    PRIMARY KEY (metacritic_url, genre_id)
);

INSERT INTO movie_genre (metacritic_url, genre_id)
SELECT DISTINCT r.url, gn.genre_id                 -- DISTINCT: 4 films list a genre twice
FROM raw_meta r, UNNEST(STRING_TO_ARRAY(r.genre, ',')) AS g
JOIN genre gn ON gn.genre_name = TRIM(g);


-- ---------------------------------------------------------------------
-- 3. actor + movie_actor  (source: raw_meta.cast_list)
--    Same splitting technique as genre. Empty pieces (from ',,') are
--    skipped.
-- ---------------------------------------------------------------------
CREATE TABLE actor (
    actor_id   SERIAL PRIMARY KEY,
    actor_name TEXT NOT NULL UNIQUE
);

INSERT INTO actor (actor_name)
SELECT DISTINCT TRIM(a)
FROM raw_meta, UNNEST(STRING_TO_ARRAY(cast_list, ',')) AS a
WHERE TRIM(a) <> ''
ORDER BY 1;

CREATE TABLE movie_actor (
    metacritic_url TEXT NOT NULL REFERENCES movie (metacritic_url),
    actor_id       INT  NOT NULL REFERENCES actor (actor_id),
    PRIMARY KEY (metacritic_url, actor_id)
);

INSERT INTO movie_actor (metacritic_url, actor_id)
SELECT DISTINCT r.url, ac.actor_id
FROM raw_meta r, UNNEST(STRING_TO_ARRAY(r.cast_list, ',')) AS a
JOIN actor ac ON ac.actor_name = TRIM(a);


-- ---------------------------------------------------------------------
-- 4. movie_award  (source: raw_meta.awards, e.g. '#18MostDiscussedMovieof2016')
--    Metacritic popularity tags, split the same way.
-- ---------------------------------------------------------------------
CREATE TABLE movie_award (
    metacritic_url TEXT NOT NULL REFERENCES movie (metacritic_url),
    award_tag      TEXT NOT NULL,
    PRIMARY KEY (metacritic_url, award_tag)
);

INSERT INTO movie_award (metacritic_url, award_tag)
SELECT DISTINCT r.url, TRIM(t)
FROM raw_meta r, UNNEST(STRING_TO_ARRAY(r.awards, ',')) AS t;


-- ---------------------------------------------------------------------
-- 5. box_office  (source: raw_sales, one row per film on the-numbers.com)
--    metacritic_url and match_method are filled in section 6.
-- ---------------------------------------------------------------------
CREATE TABLE box_office (
    numbers_url              TEXT PRIMARY KEY,
    metacritic_url           TEXT UNIQUE REFERENCES movie (metacritic_url),
    match_method             TEXT CHECK (match_method IN ('unique', 'ambiguous', 'unmatched')),
    title                    TEXT NOT NULL,
    title_norm               TEXT NOT NULL,
    release_year             SMALLINT,
    release_date             DATE,
    numbers_genre            TEXT,
    creative_type            TEXT,
    keywords                 TEXT,
    numbers_runtime          SMALLINT,
    production_budget        FLOAT(53),
    opening_weekend          FLOAT(53),
    theatre_count            SMALLINT,
    avg_run_per_theatre      REAL,
    domestic_box_office      FLOAT(53),
    international_box_office FLOAT(53),
    worldwide_box_office     FLOAT(53)
);

INSERT INTO box_office (numbers_url, title, title_norm, release_year, release_date,
                        numbers_genre, creative_type, keywords, numbers_runtime,
                        production_budget, opening_weekend, theatre_count,
                        avg_run_per_theatre, domestic_box_office,
                        international_box_office, worldwide_box_office)
SELECT
    url,
    title,
    LOWER(TRIM(title)),
    release_year::SMALLINT,
    -- Only convert normal dates like 'March 11th' (+ year -> 2016-03-11).
    -- Vague values ('April', 'Summer', '2020 (Canceled)', 'Week of ...') stay NULL.
    CASE WHEN release_date LIKE '% %'
          AND release_date NOT LIKE '%(%'
          AND release_date NOT LIKE 'Week%'
         THEN TO_DATE(release_year || ' ' || release_date, 'YYYY Month DDth')
    END,
    genre,
    creative_type,
    keywords,
    runtime::SMALLINT,
    REPLACE(production_budget, ',', '.')::FLOAT(53),          -- '30000000,00' -> 30000000
    REPLACE(opening_weekend, ',', '.')::FLOAT(53),
    theatre_count::SMALLINT,
    REPLACE(avg_run_per_theatre, ',', '.')::REAL,
    REPLACE(NULLIF(domestic_box_office, 'n/a'), ',', '.')::FLOAT(53),  -- 'n/a' -> NULL
    REPLACE(international_box_office, ',', '.')::FLOAT(53),
    REPLACE(worldwide_box_office, ',', '.')::FLOAT(53)
FROM raw_sales
WHERE title IS NOT NULL;                -- 8 rows have no title in the source file


-- ---------------------------------------------------------------------
-- 6. Match box_office to movie on lowercase title + release year
--    unique    : that title + year occurs exactly once in BOTH tables
--                -> link the film (fill metacritic_url)
--    ambiguous : a film with that title + year exists in movie, but the
--                combination occurs more than once -> do not link
--    unmatched : no film with that title + year in movie
-- ---------------------------------------------------------------------

-- 6a. Start with every row as unmatched
UPDATE box_office SET match_method = 'unmatched';

-- 6b. Link the rows whose title + year occurs exactly once on each side
UPDATE box_office bo
SET    match_method   = 'unique',
       metacritic_url = m.metacritic_url
FROM   movie m
WHERE  m.title_norm   = bo.title_norm
  AND  m.release_year = bo.release_year
  AND  (bo.title_norm, bo.release_year) IN (SELECT title_norm, release_year
                                            FROM movie
                                            GROUP BY title_norm, release_year
                                            HAVING COUNT(*) = 1)
  AND  (bo.title_norm, bo.release_year) IN (SELECT title_norm, release_year
                                            FROM box_office
                                            GROUP BY title_norm, release_year
                                            HAVING COUNT(*) = 1);

-- 6c. Rows still unmatched, but whose title + year does exist in movie
UPDATE box_office
SET    match_method = 'ambiguous'
WHERE  match_method = 'unmatched'
  AND  (title_norm, release_year) IN (SELECT title_norm, release_year FROM movie);


COMMIT;
