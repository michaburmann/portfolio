-- =====================================================================
-- 06_critic_scores_by_genre_count.sql
-- SQL queries for the four analyses in critic_analysis.py
--
-- These queries correspond to:
-- 1. get_critic_score_by_genre_count()
-- 2. get_mean_critic_score_per_genre()
-- 3. get_film_level_association()
-- 4. get_critic_vs_consumer_by_genre_count()
-- =====================================================================


-- Query 1: average critic score by number of genres
-- Films with six or more genres are grouped under six.
-- Only genre-count groups containing at least 30 films are returned.

WITH film_genres AS (
    SELECT
        metacritic_url,
        COUNT(*) AS number_of_genres
    FROM movie_genre
    GROUP BY metacritic_url
),
film_groups AS (
    SELECT
        metacritic_url,
        LEAST(number_of_genres, 6) AS number_of_genres
    FROM film_genres
)
SELECT
    fg.number_of_genres,
    COUNT(DISTINCT m.metacritic_url) AS number_of_films,
    COUNT(cr.critic_review_id) AS number_of_reviews,
    ROUND(AVG(cr.review_score), 2) AS average_critic_score
FROM movie m
JOIN film_groups fg
    ON fg.metacritic_url = m.metacritic_url
JOIN critic_review cr
    ON cr.metacritic_url = m.metacritic_url
WHERE cr.review_score IS NOT NULL
GROUP BY fg.number_of_genres
HAVING COUNT(DISTINCT m.metacritic_url) >= 30
ORDER BY fg.number_of_genres;


-- Query 2: average critic score per individual genre

SELECT
    g.genre_name,
    COUNT(DISTINCT m.metacritic_url) AS number_of_films,
    COUNT(cr.critic_review_id) AS number_of_reviews,
    ROUND(AVG(cr.review_score), 2) AS average_critic_score
FROM movie_genre mg
JOIN genre g
    ON g.genre_id = mg.genre_id
JOIN movie m
    ON m.metacritic_url = mg.metacritic_url
JOIN critic_review cr
    ON cr.metacritic_url = m.metacritic_url
WHERE cr.review_score IS NOT NULL
GROUP BY g.genre_name
ORDER BY g.genre_name;


-- Query 3: Pearson correlation between genre count and film-level
-- average critic score.
-- Films with six or more genres are grouped under six.
-- Each film contributes one average critic score to the correlation.

WITH film_genres AS (
    SELECT
        metacritic_url,
        LEAST(COUNT(*), 6) AS number_of_genres
    FROM movie_genre
    GROUP BY metacritic_url
),
film_scores AS (
    SELECT
        metacritic_url,
        AVG(review_score) AS average_critic_score
    FROM critic_review
    WHERE review_score IS NOT NULL
    GROUP BY metacritic_url
)
SELECT
    COUNT(*) AS number_of_films,
    ROUND(
        CORR(
            number_of_genres::DOUBLE PRECISION,
            average_critic_score::DOUBLE PRECISION
        )::NUMERIC,
        3
    ) AS genre_score_correlation
FROM film_genres fg
JOIN film_scores fs
    ON fs.metacritic_url = fg.metacritic_url;


-- Query 4: compare average critic and consumer scores by number of genres
-- Consumer scores are multiplied by ten to match the critic score scale.
-- Each film contributes one average score to each group.
-- Only films with both critic and consumer scores are included.
-- Films with six or more genres are grouped under six.

WITH film_genres AS (
    SELECT
        metacritic_url,
        LEAST(COUNT(*), 6) AS number_of_genres
    FROM movie_genre
    GROUP BY metacritic_url
),
critic_scores AS (
    SELECT
        metacritic_url,
        AVG(review_score) AS average_critic_score
    FROM critic_review
    WHERE review_score IS NOT NULL
    GROUP BY metacritic_url
),
consumer_scores AS (
    SELECT
        metacritic_url,
        AVG(review_score) * 10 AS average_consumer_score
    FROM user_review
    WHERE review_score IS NOT NULL
    GROUP BY metacritic_url
)
SELECT
    fg.number_of_genres,
    COUNT(*) AS number_of_films,
    ROUND(AVG(cs.average_critic_score), 2)
        AS average_critic_score,
    ROUND(AVG(us.average_consumer_score), 2)
        AS average_consumer_score
FROM film_genres fg
JOIN critic_scores cs
    ON cs.metacritic_url = fg.metacritic_url
JOIN consumer_scores us
    ON us.metacritic_url = fg.metacritic_url
GROUP BY fg.number_of_genres
ORDER BY fg.number_of_genres;
