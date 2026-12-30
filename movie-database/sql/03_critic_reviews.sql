-- =====================================================================
-- 03_critic_reviews.sql
--
-- Critic review side of movie_db: critic_reviewer, critic_review,
-- critic_review_text, critic_liwc_score
--
-- PREREQUISITE
--
--   The staging table raw_expert exists and is filled
--   (01_staging_import.sql has run).
--
--   The movie table exists and is populated
--   (02_movies_and_box_office.sql has run).
--
-- APPROACH
--
--   1. Add a stable raw_id to every row in raw_expert.
--   2. Load critic reviewers from raw_expert.
--   3. Load critic reviews using raw_id as critic_review_id.
--   4. Load review text using the same raw_id.
--   5. Load LIWC scores using the same raw_id.
--
-- KNOWN LIMITATIONS
--
--   - 2 critic reviews have no review text in raw_expert, so
--     critic_review_text contains 2 fewer rows than critic_review.
--
-- EXPECTED ROW COUNTS
--
--   critic_review        238,973
--   critic_review_text   238,971
--   critic_liwc_score    238,973
--
-- =====================================================================

BEGIN;

-- ---------------------------------------------------------------------
-- 0. Add a stable ID to raw_expert.
-- ---------------------------------------------------------------------
-- Give every raw critic review its own stable identifier.
-- This ID is reused as critic_review_id in all critic tables.
ALTER TABLE raw_expert
ADD COLUMN IF NOT EXISTS raw_id INT GENERATED ALWAYS AS IDENTITY;

-- ---------------------------------------------------------------------
-- 1. critic_reviewer (source: raw_expert.reviewer)
-- ---------------------------------------------------------------------
CREATE TABLE critic_reviewer (
    critic_reviewer_id SERIAL PRIMARY KEY,
    critic_name TEXT NOT NULL UNIQUE
);

-- Insert cleaned critic reviewer names.
INSERT INTO critic_reviewer (critic_name)
SELECT DISTINCT BTRIM(reviewer, ' ''"')
FROM raw_expert
WHERE reviewer IS NOT NULL
  AND BTRIM(reviewer, ' ''"') <> ''
  AND BTRIM(reviewer, ' ''"') NOT IN ('None', 'Anonymous')
ORDER BY 1;

-- ---------------------------------------------------------------------
-- 2. critic_review (source: raw_expert)
-- ---------------------------------------------------------------------
-- Each raw review keeps its raw_id as critic_review_id.
CREATE TABLE critic_review (
    critic_review_id INTEGER PRIMARY KEY,
    metacritic_url TEXT NOT NULL REFERENCES movie(metacritic_url),
    critic_reviewer_id INTEGER REFERENCES critic_reviewer(critic_reviewer_id),
    date_published DATE,
    review_score SMALLINT
);

-- Insert critic reviews using raw_id as the permanent review ID.
INSERT INTO critic_review (
    critic_review_id,
    metacritic_url,
    critic_reviewer_id,
    date_published,
    review_score
)
SELECT
    r.raw_id,
    r.url,
    cr.critic_reviewer_id,
    CASE
        WHEN LOWER(TRIM(r.date_p)) = 'none' THEN NULL
        ELSE TO_DATE(
            REPLACE(TRIM(r.date_p), '''', ''),
            'Mon DD, YYYY'
        )
    END,
    NULLIF(
        NULLIF(TRIM(r.idvscore), ''),
        'None'
    )::NUMERIC::SMALLINT
FROM raw_expert r
JOIN movie m
    ON m.metacritic_url = r.url
LEFT JOIN critic_reviewer cr
    ON cr.critic_name = BTRIM(r.reviewer, ' ''"');

-- ---------------------------------------------------------------------
-- 3. critic_review_text (source: raw_expert.rev)
-- ---------------------------------------------------------------------
-- Review text uses the same raw_id as critic_review_id.
CREATE TABLE critic_review_text (
    critic_review_id INTEGER PRIMARY KEY,
    critic_review_text TEXT NOT NULL,
    FOREIGN KEY (critic_review_id)
        REFERENCES critic_review(critic_review_id)
);

-- Insert review text using the same raw_id.
INSERT INTO critic_review_text (
    critic_review_id,
    critic_review_text
)
SELECT
    r.raw_id,
    r.rev
FROM raw_expert r
JOIN critic_review cr
    ON cr.critic_review_id = r.raw_id
WHERE r.rev IS NOT NULL
  AND TRIM(r.rev) <> '';

-- ---------------------------------------------------------------------
-- 4. critic_liwc_score (source: raw_expert LIWC columns)
-- ---------------------------------------------------------------------
-- One LIWC row is linked to each critic review through critic_review_id.
CREATE TABLE critic_liwc_score (
    critic_review_id INTEGER PRIMARY KEY,
    wc INTEGER,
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
    "number" REAL,
    quant REAL,
    affect REAL,
    posemo REAL,
    negemo REAL,
    anx REAL,
    anger REAL,
    sad REAL,
    social REAL,
    "family" REAL,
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
    "power" REAL,
    reward REAL,
    risk REAL,
    focuspast REAL,
    focuspresent REAL,
    focusfuture REAL,
    relativ REAL,
    motion REAL,
    "space" REAL,
    time REAL,
    "work" REAL,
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
    "period" REAL,
    comma REAL,
    colon REAL,
    semic REAL,
    qmark REAL,
    exclam REAL,
    dash REAL,
    "quote" REAL,
    apostro REAL,
    parenth REAL,
    otherp REAL,
    FOREIGN KEY (critic_review_id)
        REFERENCES critic_review(critic_review_id)
);

-- Insert LIWC scores and convert comma decimals to PostgreSQL real values.
INSERT INTO critic_liwc_score (
    critic_review_id,
    wc,
    analytic,
    clout,
    authentic,
    tone,
    wps,
    sixltr,
    dic,
    "function",
    pronoun,
    ppron,
    i,
    we,
    you,
    shehe,
    they,
    ipron,
    article,
    prep,
    auxverb,
    adverb,
    conj,
    negate,
    verb,
    adj,
    compare,
    interrog,
    "number",
    quant,
    affect,
    posemo,
    negemo,
    anx,
    anger,
    sad,
    social,
    "family",
    friend,
    female,
    male,
    cogproc,
    insight,
    cause,
    discrep,
    tentat,
    certain,
    differ,
    percept,
    see,
    hear,
    feel,
    bio,
    body,
    health,
    sexual,
    ingest,
    drives,
    affiliation,
    achieve,
    "power",
    reward,
    risk,
    focuspast,
    focuspresent,
    focusfuture,
    relativ,
    motion,
    "space",
    time,
    "work",
    leisure,
    home,
    money,
    relig,
    death,
    informal,
    swear,
    netspeak,
    assent,
    nonflu,
    filler,
    allpunc,
    "period",
    comma,
    colon,
    semic,
    qmark,
    exclam,
    dash,
    "quote",
    apostro,
    parenth,
    otherp
)
SELECT
    r.raw_id,
    NULLIF(TRIM(r.wc), '')::INTEGER,
    REPLACE(NULLIF(TRIM(r.analytic), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.clout), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.authentic), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.tone), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.wps), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.sixltr), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.dic), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r."function"), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.pronoun), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.ppron), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.i), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.we), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.you), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.shehe), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.they), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.ipron), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.article), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.prep), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.auxverb), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.adverb), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.conj), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.negate), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.verb), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.adj), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.compare), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.interrog), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r."number"), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.quant), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.affect), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.posemo), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.negemo), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.anx), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.anger), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.sad), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.social), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r."family"), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.friend), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.female), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.male), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.cogproc), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.insight), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.cause), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.discrep), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.tentat), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.certain), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.differ), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.percept), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.see), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.hear), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.feel), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.bio), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.body), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.health), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.sexual), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.ingest), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.drives), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.affiliation), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.achieve), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r."power"), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.reward), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.risk), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.focuspast), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.focuspresent), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.focusfuture), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.relativ), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.motion), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r."space"), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r."time"), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r."work"), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.leisure), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.home), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r."money"), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.relig), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.death), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.informal), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.swear), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.netspeak), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.assent), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.nonflu), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.filler), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.allpunc), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.period), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.comma), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.colon), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.semic), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.qmark), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.exclam), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.dash), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.quote), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.apostro), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.parenth), ''), ',', '.')::REAL,
    REPLACE(NULLIF(TRIM(r.otherp), ''), ',', '.')::REAL
FROM raw_expert r
JOIN critic_review cr
    ON cr.critic_review_id = r.raw_id;

COMMIT;
