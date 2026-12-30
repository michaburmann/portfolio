-- =====================================================================
-- 01_staging_import.sql
-- Staging layer of movie_db: raw copies of the four source files.
-- Run this BEFORE 02_movies_and_box_office.sql and the review build files.
--
-- WHY STAGING TABLES
--   Every column is TEXT, so messy source values ('n/a', '| PG-13',
--   '7,7') can never make the import fail. Cleaning and type conversion
--   happen in the build files, not here.
--   Column names do not have to match the CSV headers; only the ORDER
--   of the columns matters.
--
-- BEFORE YOU RUN
--   1. Use the four CSV files exported as "CSV UTF-8" (semicolon ';'
--      between columns).
--   2. Copy them to a folder the PostgreSQL server may read:
--        Mac:     /tmp/
--        Windows: C:/Users/Public/movie_data/
--   3. Create an empty database movie_db in pgAdmin.
--
-- HOW TO RUN
--   pgAdmin -> right-click movie_db -> Query Tool -> paste this whole
--   file -> F5.
--   Windows: in section 2, put -- in front of the four Mac COPY lines
--   and remove -- in front of the four Windows COPY lines.
--   Everything runs as one transaction: if one statement fails (e.g. a
--   wrong file path), nothing is saved. Run ROLLBACK; once, fix the
--   problem and run the file again.
--
-- EXPECTED ROW COUNTS
--   raw_meta 11,364 | raw_sales 30,612 | raw_expert 238,973 | raw_user 319,662
-- =====================================================================

BEGIN;


-- ---------------------------------------------------------------------
-- 1. Create the four staging tables
-- ---------------------------------------------------------------------

-- 1a. raw_meta  (movies.csv, 13 columns)
--     'cast' is renamed cast_list because CAST is a reserved SQL word.
CREATE TABLE raw_meta (
    url        TEXT,
    title      TEXT,
    studio     TEXT,
    rating     TEXT,
    runtime    TEXT,
    cast_list  TEXT,
    director   TEXT,
    genre      TEXT,
    summary    TEXT,
    awards     TEXT,
    metascore  TEXT,
    userscore  TEXT,
    rel_date   TEXT
);

-- 1b. raw_sales  (sales.csv, sheet numbers253, 16 columns)
--     empty_col stands in for the unnamed empty column in the source,
--     so the column order still lines up. It is not used later.
CREATE TABLE raw_sales (
    release_year              TEXT,
    release_date              TEXT,
    title                     TEXT,
    genre                     TEXT,
    international_box_office  TEXT,
    domestic_box_office       TEXT,
    worldwide_box_office      TEXT,
    production_budget         TEXT,
    empty_col                 TEXT,
    opening_weekend           TEXT,
    theatre_count             TEXT,
    avg_run_per_theatre       TEXT,
    runtime                   TEXT,
    keywords                  TEXT,
    creative_type             TEXT,
    url                       TEXT
);

-- 1c. raw_expert  (critic_reviews.csv, 98 columns)
--     5 review columns, then 93 LIWC columns.
--     "function" and "time" are in quotes because they are SQL keywords.
CREATE TABLE raw_expert (
    url TEXT, idvscore TEXT, reviewer TEXT, date_p TEXT, rev TEXT,
    wc TEXT, analytic TEXT, clout TEXT, authentic TEXT, tone TEXT,
    wps TEXT, sixltr TEXT, dic TEXT,
    "function" TEXT, pronoun TEXT, ppron TEXT, i TEXT, we TEXT, you TEXT,
    shehe TEXT, they TEXT, ipron TEXT, article TEXT, prep TEXT, auxverb TEXT,
    adverb TEXT, conj TEXT, negate TEXT,
    verb TEXT, adj TEXT, compare TEXT, interrog TEXT, number TEXT, quant TEXT,
    affect TEXT, posemo TEXT, negemo TEXT, anx TEXT, anger TEXT, sad TEXT,
    social TEXT, family TEXT, friend TEXT, female TEXT, male TEXT,
    cogproc TEXT, insight TEXT, cause TEXT, discrep TEXT, tentat TEXT,
    certain TEXT, differ TEXT,
    percept TEXT, see TEXT, hear TEXT, feel TEXT,
    bio TEXT, body TEXT, health TEXT, sexual TEXT, ingest TEXT,
    drives TEXT, affiliation TEXT, achieve TEXT, power TEXT, reward TEXT, risk TEXT,
    focuspast TEXT, focuspresent TEXT, focusfuture TEXT,
    relativ TEXT, motion TEXT, space TEXT, "time" TEXT,
    work TEXT, leisure TEXT, home TEXT, money TEXT, relig TEXT, death TEXT,
    informal TEXT, swear TEXT, netspeak TEXT, assent TEXT, nonflu TEXT, filler TEXT,
    allpunc TEXT, period TEXT, comma TEXT, colon TEXT, semic TEXT, qmark TEXT,
    exclam TEXT, dash TEXT, quote TEXT, apostro TEXT, parenth TEXT, otherp TEXT
);

-- 1d. raw_user  (user_reviews.csv, 100 columns)
--     Same as raw_expert plus thumbs_up and thumbs_tot in positions 6-7.
CREATE TABLE raw_user (
    url TEXT, idvscore TEXT, reviewer TEXT, date_p TEXT, rev TEXT,
    thumbs_up TEXT, thumbs_tot TEXT,
    wc TEXT, analytic TEXT, clout TEXT, authentic TEXT, tone TEXT,
    wps TEXT, sixltr TEXT, dic TEXT,
    "function" TEXT, pronoun TEXT, ppron TEXT, i TEXT, we TEXT, you TEXT,
    shehe TEXT, they TEXT, ipron TEXT, article TEXT, prep TEXT, auxverb TEXT,
    adverb TEXT, conj TEXT, negate TEXT,
    verb TEXT, adj TEXT, compare TEXT, interrog TEXT, number TEXT, quant TEXT,
    affect TEXT, posemo TEXT, negemo TEXT, anx TEXT, anger TEXT, sad TEXT,
    social TEXT, family TEXT, friend TEXT, female TEXT, male TEXT,
    cogproc TEXT, insight TEXT, cause TEXT, discrep TEXT, tentat TEXT,
    certain TEXT, differ TEXT,
    percept TEXT, see TEXT, hear TEXT, feel TEXT,
    bio TEXT, body TEXT, health TEXT, sexual TEXT, ingest TEXT,
    drives TEXT, affiliation TEXT, achieve TEXT, power TEXT, reward TEXT, risk TEXT,
    focuspast TEXT, focuspresent TEXT, focusfuture TEXT,
    relativ TEXT, motion TEXT, space TEXT, "time" TEXT,
    work TEXT, leisure TEXT, home TEXT, money TEXT, relig TEXT, death TEXT,
    informal TEXT, swear TEXT, netspeak TEXT, assent TEXT, nonflu TEXT, filler TEXT,
    allpunc TEXT, period TEXT, comma TEXT, colon TEXT, semic TEXT, qmark TEXT,
    exclam TEXT, dash TEXT, quote TEXT, apostro TEXT, parenth TEXT, otherp TEXT
);


-- ---------------------------------------------------------------------
-- 2. Load the CSV files into the staging tables
--    HEADER true: skip the first line (column names)
--    DELIMITER ';': the CSVs use semicolons between columns
-- ---------------------------------------------------------------------

-- Mac
COPY raw_meta   FROM '/tmp/movies.csv'   WITH (FORMAT csv, HEADER true, DELIMITER ';', ENCODING 'UTF8');
COPY raw_sales  FROM '/tmp/sales.csv'                    WITH (FORMAT csv, HEADER true, DELIMITER ';', ENCODING 'UTF8');
COPY raw_expert FROM '/tmp/critic_reviews.csv' WITH (FORMAT csv, HEADER true, DELIMITER ';', ENCODING 'UTF8');
COPY raw_user   FROM '/tmp/user_reviews.csv'   WITH (FORMAT csv, HEADER true, DELIMITER ';', ENCODING 'UTF8');

-- Windows
-- COPY raw_meta   FROM 'C:/Users/Public/movie_data/movies.csv'   WITH (FORMAT csv, HEADER true, DELIMITER ';', ENCODING 'UTF8');
-- COPY raw_sales  FROM 'C:/Users/Public/movie_data/sales.csv'                    WITH (FORMAT csv, HEADER true, DELIMITER ';', ENCODING 'UTF8');
-- COPY raw_expert FROM 'C:/Users/Public/movie_data/critic_reviews.csv' WITH (FORMAT csv, HEADER true, DELIMITER ';', ENCODING 'UTF8');
-- COPY raw_user   FROM 'C:/Users/Public/movie_data/user_reviews.csv'   WITH (FORMAT csv, HEADER true, DELIMITER ';', ENCODING 'UTF8');


COMMIT;


-- ---------------------------------------------------------------------
-- 3. Check (optional, run separately after the import)
-- ---------------------------------------------------------------------
-- SELECT 'raw_meta' AS tbl, COUNT(*) FROM raw_meta
-- UNION ALL SELECT 'raw_sales',  COUNT(*) FROM raw_sales
-- UNION ALL SELECT 'raw_expert', COUNT(*) FROM raw_expert
-- UNION ALL SELECT 'raw_user',   COUNT(*) FROM raw_user;
