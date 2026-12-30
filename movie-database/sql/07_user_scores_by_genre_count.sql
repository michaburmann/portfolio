-- =====================================================================
-- 07_user_scores_by_genre_count.sql
-- User score queries
-- Needs: 01, 02 and 04_user_reviews.sql have run.
--
-- To what extent is the number of genres associated with the
-- scores consumers give a film?
-- =====================================================================

-- Average user score and number of user reviews per film
SELECT metacritic_url,
       ROUND(AVG(review_score), 2) AS avg_user_score,
       COUNT(*)                    AS number_of_reviews
FROM user_review
GROUP BY metacritic_url
ORDER BY number_of_reviews DESC;


-- Average user score by number of genres
-- First make a helper list (genre_count) with the number of genres per film,
-- then average the review scores per number of genres.
-- x10 puts the user score (0-10) on the same scale as the critic score (0-100).
WITH genre_count AS (
    SELECT metacritic_url, LEAST(COUNT(*), 6) AS number_of_genres  -- 6 = "6 or more"
    FROM movie_genre
    GROUP BY metacritic_url
)
SELECT g.number_of_genres,
       COUNT(DISTINCT r.metacritic_url)   AS number_of_films,
       COUNT(*)                           AS number_of_reviews,
       ROUND(AVG(r.review_score), 2)      AS avg_user_score,
       ROUND(AVG(r.review_score) * 10, 1) AS avg_user_score_x10
FROM user_review r
JOIN genre_count g ON g.metacritic_url = r.metacritic_url
GROUP BY g.number_of_genres
ORDER BY g.number_of_genres;


-- Average user score per genre
-- A film with 3 genres counts once for each of its genres.
SELECT ge.genre_name,
       COUNT(DISTINCT r.metacritic_url) AS number_of_films,
       COUNT(*)                         AS number_of_reviews,
       ROUND(AVG(r.review_score), 2)    AS avg_user_score
FROM user_review r
JOIN movie_genre mg ON mg.metacritic_url = r.metacritic_url
JOIN genre ge       ON ge.genre_id = mg.genre_id
GROUP BY ge.genre_name
ORDER BY avg_user_score DESC;


-- review helpfulness by number of genres
-- Helpfulness = thumbs_up / thumbs_total (share of people who found the review useful).
-- Reviews with thumbs_total = 0 are skipped (you cannot divide by 0).
-- ::NUMERIC makes sure the division gives decimals (3 / 4 = 0.75, not 0).
WITH genre_count AS (
    SELECT metacritic_url, LEAST(COUNT(*), 6) AS number_of_genres  -- 6 = "6 or more"
    FROM movie_genre
    GROUP BY metacritic_url
)
SELECT g.number_of_genres,
       COUNT(*) AS number_of_reviews,
       ROUND(AVG(r.thumbs_up::NUMERIC / r.thumbs_total), 3) AS avg_helpfulness
FROM user_review r
JOIN genre_count g ON g.metacritic_url = r.metacritic_url
WHERE r.thumbs_total > 0
GROUP BY g.number_of_genres
ORDER BY g.number_of_genres;


-- Extra query: average user score per number of genres, every film counts once
-- In #98 a film with 2,000 reviews weighs more than a film with 10.
-- Here we first take the average per film (film_score), then average those,
-- so each film has the same weight. Films with fewer than 5 reviews are left out.
WITH film_score AS (
    SELECT metacritic_url, AVG(review_score) AS film_avg
    FROM user_review
    GROUP BY metacritic_url
    HAVING COUNT(*) >= 5
),
genre_count AS (
    SELECT metacritic_url, LEAST(COUNT(*), 6) AS number_of_genres  -- 6 = "6 or more"
    FROM movie_genre
    GROUP BY metacritic_url
)
SELECT g.number_of_genres,
       COUNT(*)                  AS number_of_films,
       ROUND(AVG(f.film_avg), 2) AS avg_film_user_score
FROM film_score f
JOIN genre_count g ON g.metacritic_url = f.metacritic_url
GROUP BY g.number_of_genres
ORDER BY g.number_of_genres;
