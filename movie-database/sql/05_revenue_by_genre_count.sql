-- =====================================================================
-- 05_revenue_by_genre_count.sql
-- Main question:
--   To what extent is the number of genres associated with a film's
--   worldwide box office revenue?
--
-- These are the same queries as in revenue_analysis.py, with the
-- %s placeholders replaced by their default values, so each query can be
-- run on its own in pgAdmin (select one query, then F5).
--
-- PREREQUISITE
--   01_staging_import.sql and 02_movies_and_box_office.sql have run.
--
-- DEFAULT VALUES USED
--   6 = films with 6 or more genres form one group ("6+")
--   5 = in the budget bands, 5 or more genres form one group
--   4 = number of budget bands (quartiles)
--   30 = groups with fewer than 30 films are left out
-- =====================================================================


-- ---------------------------------------------------------------------
-- Query 1: base dataset
-- One row per film that is linked to box office data, has at least one
-- genre and has a worldwide revenue figure (about 5,000 films).
-- COUNT on movie_genre gives the number of genres per film.
-- ---------------------------------------------------------------------
SELECT
    m.metacritic_url,
    m.title,
    m.release_year,
    COUNT(mg.genre_id)       AS number_of_genres,
    bo.worldwide_box_office,
    bo.production_budget
FROM movie m
JOIN box_office bo  ON bo.metacritic_url = m.metacritic_url
JOIN movie_genre mg ON mg.metacritic_url = m.metacritic_url
WHERE bo.worldwide_box_office IS NOT NULL
GROUP BY m.metacritic_url, m.title, m.release_year,
         bo.worldwide_box_office, bo.production_budget
ORDER BY number_of_genres DESC, m.title;


-- ---------------------------------------------------------------------
-- Query 2: mean and median revenue per number of genres
-- The WITH part (film) is Query 1. LEAST(..., 6) puts all films with
-- 6 or more genres in one group. HAVING drops groups under 30 films.
-- The median is reported next to the mean because a few blockbusters
-- pull the mean up.
-- ---------------------------------------------------------------------
WITH film AS (
    SELECT m.metacritic_url,
           COUNT(mg.genre_id) AS number_of_genres,
           bo.worldwide_box_office
    FROM movie m
    JOIN box_office bo  ON bo.metacritic_url = m.metacritic_url
    JOIN movie_genre mg ON mg.metacritic_url = m.metacritic_url
    WHERE bo.worldwide_box_office IS NOT NULL
    GROUP BY m.metacritic_url, bo.worldwide_box_office
)
SELECT
    LEAST(number_of_genres, 6)                           AS number_of_genres,
    COUNT(*)                                             AS films,
    ROUND(AVG(worldwide_box_office))::BIGINT             AS mean_revenue,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP
          (ORDER BY worldwide_box_office))::BIGINT       AS median_revenue
FROM film
GROUP BY 1
HAVING COUNT(*) >= 30
ORDER BY 1;


-- ---------------------------------------------------------------------
-- Query 3: median revenue per number of genres within budget
-- bands
-- NTILE(4) sorts the films with a known budget by budget and splits them
-- into 4 equal groups (1 = lowest budgets). If revenue stays flat within
-- a band, budget explains most of the pattern in Query 2.
-- ---------------------------------------------------------------------
WITH film AS (
    SELECT m.metacritic_url,
           COUNT(mg.genre_id) AS number_of_genres,
           bo.worldwide_box_office,
           bo.production_budget
    FROM movie m
    JOIN box_office bo  ON bo.metacritic_url = m.metacritic_url
    JOIN movie_genre mg ON mg.metacritic_url = m.metacritic_url
    WHERE bo.worldwide_box_office IS NOT NULL
    GROUP BY m.metacritic_url, bo.worldwide_box_office, bo.production_budget
),
banded AS (
    SELECT *,
           NTILE(4) OVER (ORDER BY production_budget) AS budget_band
    FROM film
    WHERE production_budget IS NOT NULL
)
SELECT
    budget_band,
    LEAST(number_of_genres, 5)                           AS number_of_genres,
    COUNT(*)                                             AS films,
    MIN(production_budget)::BIGINT                       AS min_budget,
    MAX(production_budget)::BIGINT                       AS max_budget,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP
          (ORDER BY worldwide_box_office))::BIGINT       AS median_revenue
FROM banded
GROUP BY budget_band, 2
HAVING COUNT(*) >= 30
ORDER BY budget_band, 2;


-- ---------------------------------------------------------------------
-- Query 4: revenue per genre pair
-- Self-join: movie_genre is joined to itself on the same film, so every
-- pair of genres a film has becomes one row. mg1.genre_id < mg2.genre_id
-- keeps each pair once (Action+Comedy, not also Comedy+Action).
-- median_revenue_per_budget: 2.5 means $2.50 earned per $1 of budget.
-- ---------------------------------------------------------------------
SELECT
    g1.genre_name                                        AS genre_1,
    g2.genre_name                                        AS genre_2,
    COUNT(*)                                             AS films,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP
          (ORDER BY bo.worldwide_box_office))::BIGINT    AS median_revenue,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP
          (ORDER BY bo.production_budget))::BIGINT       AS median_budget,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP
          (ORDER BY bo.worldwide_box_office / bo.production_budget)::NUMERIC, 2)::FLOAT
                                                         AS median_revenue_per_budget
FROM movie_genre mg1
JOIN movie_genre mg2 ON mg2.metacritic_url = mg1.metacritic_url
                    AND mg1.genre_id < mg2.genre_id
JOIN genre g1        ON g1.genre_id = mg1.genre_id
JOIN genre g2        ON g2.genre_id = mg2.genre_id
JOIN box_office bo   ON bo.metacritic_url = mg1.metacritic_url
WHERE bo.worldwide_box_office IS NOT NULL
  AND bo.production_budget > 0
GROUP BY g1.genre_name, g2.genre_name
HAVING COUNT(*) >= 30
ORDER BY median_revenue_per_budget DESC;


-- ---------------------------------------------------------------------
-- Query 5: revenue per single genre
-- A film with 3 genres counts once for each of its genres. Shows which
-- genres earn most on their own, as a reference for the pairs in Query 4.
-- ---------------------------------------------------------------------
SELECT
    g.genre_name,
    COUNT(*)                                             AS films,
    ROUND(AVG(bo.worldwide_box_office))::BIGINT          AS mean_revenue,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP
          (ORDER BY bo.worldwide_box_office))::BIGINT    AS median_revenue
FROM movie_genre mg
JOIN genre g       ON g.genre_id = mg.genre_id
JOIN box_office bo ON bo.metacritic_url = mg.metacritic_url
WHERE bo.worldwide_box_office IS NOT NULL
GROUP BY g.genre_name
HAVING COUNT(*) >= 30
ORDER BY median_revenue DESC;


-- ---------------------------------------------------------------------
-- Query 6: how the sample was formed
-- Number of box office rows per match result, and how many of the linked
-- films have a budget. Used in the report (section 3.5).
-- ---------------------------------------------------------------------
SELECT
    match_method,
    COUNT(*)                                             AS sales_rows,
    COUNT(metacritic_url)                                AS linked_to_film,
    COUNT(production_budget)                             AS with_budget
FROM box_office
GROUP BY match_method
ORDER BY sales_rows DESC;
