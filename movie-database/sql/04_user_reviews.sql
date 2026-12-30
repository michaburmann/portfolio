-- =====================================================================
-- 04_user_reviews.sql
-- User side of movie_db: user_reviewer, user_review,
-- user_review_text, user_liwc_score
--
-- PREREQUISITE
-- Files 01 and 02 have run: raw_user is filled and the movie table exists.
--
-- HOW TO RUN
-- pgAdmin -> right-click movie_db -> Query Tool -> open this file -> F5.
--
-- EXPECTED ROW COUNTS
-- user_reviewer 106,784 | user_review 316,248
-- user_review_text 316,248 | user_liwc_score 316,248
-- =====================================================================

-- Everything runs as one transaction: if one statement fails,
-- nothing is saved. Run ROLLBACK; once, fix the problem and run again.
BEGIN;

-- STEP 0: give every raw row its own number (raw_id).
-- This number becomes the review id, so a review, its text and
-- its LIWC scores always belong to the same original row.
ALTER TABLE raw_user ADD COLUMN IF NOT EXISTS raw_id INT GENERATED ALWAYS AS IDENTITY;


-- STEP 1: user_clean = a cleaned copy of the useful rows.
-- BTRIM removes spaces and quotes at the start and end of a value.
-- We only keep rows that have a valid score (0 to 10), a date and a text.
-- That drops the 3,403 empty rows and 11 broken rows.
CREATE TABLE user_clean AS
SELECT
    raw_id,
    BTRIM(url)                                         AS metacritic_url,
    NULLIF(BTRIM(reviewer, ' ''"'), '')                AS user_name,
    TO_DATE(BTRIM(date_p, ' '''), 'Mon DD, YYYY')      AS date_published,
    BTRIM(idvscore)::SMALLINT                          AS review_score,
    thumbs_up::INT                                     AS thumbs_up,
    thumbs_tot::INT                                    AS thumbs_total,
    BTRIM(rev, ' ''"')                                 AS review_text
FROM raw_user
WHERE BTRIM(idvscore) IN ('0','1','2','3','4','5','6','7','8','9','10')
  AND date_p IS NOT NULL
  AND rev IS NOT NULL
  AND (thumbs_tot IS NULL OR thumbs_tot ~ '^[0-9]+$');   -- only digits


-- STEP 2: user_reviewer, one row per user name.
-- Empty names and 'Anonymous' get no row (their reviews get NULL).
CREATE TABLE user_reviewer (
    user_reviewer_id SERIAL PRIMARY KEY,
    user_name        TEXT NOT NULL UNIQUE
);

INSERT INTO user_reviewer (user_name)
SELECT DISTINCT user_name
FROM user_clean
WHERE user_name IS NOT NULL
  AND LOWER(user_name) <> 'anonymous';


-- STEP 3: user_review, one row per review.
-- The JOIN looks up the reviewer number that belongs to each name.
CREATE TABLE user_review (
    user_review_id   INT PRIMARY KEY,
    metacritic_url   TEXT NOT NULL,
    user_reviewer_id INT REFERENCES user_reviewer (user_reviewer_id),
    date_published   DATE,
    review_score     SMALLINT CHECK (review_score BETWEEN 0 AND 10),
    thumbs_up        INT CHECK (thumbs_up >= 0),
    thumbs_total     INT CHECK (thumbs_total >= 0)
);

INSERT INTO user_review
SELECT c.raw_id, c.metacritic_url, r.user_reviewer_id,
       c.date_published, c.review_score, c.thumbs_up, c.thumbs_total
FROM user_clean c
LEFT JOIN user_reviewer r ON r.user_name = c.user_name;

-- Link to the movie table: every review must belong to a film in movie.
ALTER TABLE user_review ADD FOREIGN KEY (metacritic_url) REFERENCES movie (metacritic_url);


-- STEP 4: user_review_text, same id as user_review.
CREATE TABLE user_review_text (
    user_review_id INT PRIMARY KEY REFERENCES user_review (user_review_id),
    review_text    TEXT
);

INSERT INTO user_review_text
SELECT raw_id, review_text
FROM user_clean;


-- STEP 5: user_liwc_score, all 93 LIWC columns.
-- REPLACE turns a comma decimal (94,05) into a point decimal (94.05),
-- then ::REAL turns the text into a number.
CREATE TABLE user_liwc_score (
    user_review_id INT PRIMARY KEY REFERENCES user_review (user_review_id),
    wc INT,
    analytic REAL,
    clout REAL,
    authentic REAL,
    tone REAL,
    wps REAL,
    sixltr REAL,
    dic REAL,
    "function" REAL,
    pronoun REAL,
    ppron REAL,
    i REAL,
    we REAL,
    you REAL,
    shehe REAL,
    they REAL,
    ipron REAL,
    article REAL,
    prep REAL,
    auxverb REAL,
    adverb REAL,
    conj REAL,
    negate REAL,
    verb REAL,
    adj REAL,
    compare REAL,
    interrog REAL,
    number REAL,
    quant REAL,
    affect REAL,
    posemo REAL,
    negemo REAL,
    anx REAL,
    anger REAL,
    sad REAL,
    social REAL,
    family REAL,
    friend REAL,
    female REAL,
    male REAL,
    cogproc REAL,
    insight REAL,
    cause REAL,
    discrep REAL,
    tentat REAL,
    certain REAL,
    differ REAL,
    percept REAL,
    see REAL,
    hear REAL,
    feel REAL,
    bio REAL,
    body REAL,
    health REAL,
    sexual REAL,
    ingest REAL,
    drives REAL,
    affiliation REAL,
    achieve REAL,
    power REAL,
    reward REAL,
    risk REAL,
    focuspast REAL,
    focuspresent REAL,
    focusfuture REAL,
    relativ REAL,
    motion REAL,
    space REAL,
    "time" REAL,
    work REAL,
    leisure REAL,
    home REAL,
    money REAL,
    relig REAL,
    death REAL,
    informal REAL,
    swear REAL,
    netspeak REAL,
    assent REAL,
    nonflu REAL,
    filler REAL,
    allpunc REAL,
    period REAL,
    comma REAL,
    colon REAL,
    semic REAL,
    qmark REAL,
    exclam REAL,
    dash REAL,
    quote REAL,
    apostro REAL,
    parenth REAL,
    otherp REAL
);

INSERT INTO user_liwc_score (user_review_id, wc, analytic, clout, authentic, tone, wps, sixltr, dic, "function", pronoun, ppron, i, we, you, shehe, they, ipron, article, prep, auxverb, adverb, conj, negate, verb, adj, compare, interrog, number, quant, affect, posemo, negemo, anx, anger, sad, social, family, friend, female, male, cogproc, insight, cause, discrep, tentat, certain, differ, percept, see, hear, feel, bio, body, health, sexual, ingest, drives, affiliation, achieve, power, reward, risk, focuspast, focuspresent, focusfuture, relativ, motion, space, "time", work, leisure, home, money, relig, death, informal, swear, netspeak, assent, nonflu, filler, allpunc, period, comma, colon, semic, qmark, exclam, dash, quote, apostro, parenth, otherp)
SELECT raw_id,
    REPLACE(wc, ',', '.')::REAL::INT,
    REPLACE(analytic, ',', '.')::REAL,
    REPLACE(clout, ',', '.')::REAL,
    REPLACE(authentic, ',', '.')::REAL,
    REPLACE(tone, ',', '.')::REAL,
    REPLACE(wps, ',', '.')::REAL,
    REPLACE(sixltr, ',', '.')::REAL,
    REPLACE(dic, ',', '.')::REAL,
    REPLACE("function", ',', '.')::REAL,
    REPLACE(pronoun, ',', '.')::REAL,
    REPLACE(ppron, ',', '.')::REAL,
    REPLACE(i, ',', '.')::REAL,
    REPLACE(we, ',', '.')::REAL,
    REPLACE(you, ',', '.')::REAL,
    REPLACE(shehe, ',', '.')::REAL,
    REPLACE(they, ',', '.')::REAL,
    REPLACE(ipron, ',', '.')::REAL,
    REPLACE(article, ',', '.')::REAL,
    REPLACE(prep, ',', '.')::REAL,
    REPLACE(auxverb, ',', '.')::REAL,
    REPLACE(adverb, ',', '.')::REAL,
    REPLACE(conj, ',', '.')::REAL,
    REPLACE(negate, ',', '.')::REAL,
    REPLACE(verb, ',', '.')::REAL,
    REPLACE(adj, ',', '.')::REAL,
    REPLACE(compare, ',', '.')::REAL,
    REPLACE(interrog, ',', '.')::REAL,
    REPLACE(number, ',', '.')::REAL,
    REPLACE(quant, ',', '.')::REAL,
    REPLACE(affect, ',', '.')::REAL,
    REPLACE(posemo, ',', '.')::REAL,
    REPLACE(negemo, ',', '.')::REAL,
    REPLACE(anx, ',', '.')::REAL,
    REPLACE(anger, ',', '.')::REAL,
    REPLACE(sad, ',', '.')::REAL,
    REPLACE(social, ',', '.')::REAL,
    REPLACE(family, ',', '.')::REAL,
    REPLACE(friend, ',', '.')::REAL,
    REPLACE(female, ',', '.')::REAL,
    REPLACE(male, ',', '.')::REAL,
    REPLACE(cogproc, ',', '.')::REAL,
    REPLACE(insight, ',', '.')::REAL,
    REPLACE(cause, ',', '.')::REAL,
    REPLACE(discrep, ',', '.')::REAL,
    REPLACE(tentat, ',', '.')::REAL,
    REPLACE(certain, ',', '.')::REAL,
    REPLACE(differ, ',', '.')::REAL,
    REPLACE(percept, ',', '.')::REAL,
    REPLACE(see, ',', '.')::REAL,
    REPLACE(hear, ',', '.')::REAL,
    REPLACE(feel, ',', '.')::REAL,
    REPLACE(bio, ',', '.')::REAL,
    REPLACE(body, ',', '.')::REAL,
    REPLACE(health, ',', '.')::REAL,
    REPLACE(sexual, ',', '.')::REAL,
    REPLACE(ingest, ',', '.')::REAL,
    REPLACE(drives, ',', '.')::REAL,
    REPLACE(affiliation, ',', '.')::REAL,
    REPLACE(achieve, ',', '.')::REAL,
    REPLACE(power, ',', '.')::REAL,
    REPLACE(reward, ',', '.')::REAL,
    REPLACE(risk, ',', '.')::REAL,
    REPLACE(focuspast, ',', '.')::REAL,
    REPLACE(focuspresent, ',', '.')::REAL,
    REPLACE(focusfuture, ',', '.')::REAL,
    REPLACE(relativ, ',', '.')::REAL,
    REPLACE(motion, ',', '.')::REAL,
    REPLACE(space, ',', '.')::REAL,
    REPLACE("time", ',', '.')::REAL,
    REPLACE(work, ',', '.')::REAL,
    REPLACE(leisure, ',', '.')::REAL,
    REPLACE(home, ',', '.')::REAL,
    REPLACE(money, ',', '.')::REAL,
    REPLACE(relig, ',', '.')::REAL,
    REPLACE(death, ',', '.')::REAL,
    REPLACE(informal, ',', '.')::REAL,
    REPLACE(swear, ',', '.')::REAL,
    REPLACE(netspeak, ',', '.')::REAL,
    REPLACE(assent, ',', '.')::REAL,
    REPLACE(nonflu, ',', '.')::REAL,
    REPLACE(filler, ',', '.')::REAL,
    REPLACE(allpunc, ',', '.')::REAL,
    REPLACE(period, ',', '.')::REAL,
    REPLACE(comma, ',', '.')::REAL,
    REPLACE(colon, ',', '.')::REAL,
    REPLACE(semic, ',', '.')::REAL,
    REPLACE(qmark, ',', '.')::REAL,
    REPLACE(exclam, ',', '.')::REAL,
    REPLACE(dash, ',', '.')::REAL,
    REPLACE(quote, ',', '.')::REAL,
    REPLACE(apostro, ',', '.')::REAL,
    REPLACE(parenth, ',', '.')::REAL,
    REPLACE(otherp, ',', '.')::REAL
FROM raw_user
WHERE raw_id IN (SELECT user_review_id FROM user_review);


-- Clean up: the helper table is not needed anymore.
DROP TABLE user_clean;

COMMIT;


-- STEP 6: checks.
-- user_review, user_review_text and user_liwc_score must have the same count
-- (every review has exactly one text row and one LIWC row).
SELECT 'user_reviewer'          AS check_name, COUNT(*) FROM user_reviewer
UNION ALL SELECT 'reviews without reviewer', COUNT(*) FROM user_review WHERE user_reviewer_id IS NULL
UNION ALL SELECT 'user_review',              COUNT(*) FROM user_review
UNION ALL SELECT 'user_review_text',         COUNT(*) FROM user_review_text
UNION ALL SELECT 'user_liwc_score',          COUNT(*) FROM user_liwc_score;
