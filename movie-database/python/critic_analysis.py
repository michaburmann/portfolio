# Critic score analysis
# Analyses the association between the number of genres and critic scores
# and compares critic and consumer scores.

from db import run_query


# Retrieve critic reviews together with each film's genre count.
FILMS_SQL = """
WITH film_genres AS (
    SELECT
        metacritic_url,
        COUNT(*) AS number_of_genres
    FROM movie_genre
    GROUP BY metacritic_url
)
SELECT
    m.metacritic_url,
    m.title,
    m.release_year,
    fg.number_of_genres,
    cr.critic_review_id,
    cr.review_score
FROM movie m
JOIN film_genres fg
    ON fg.metacritic_url = m.metacritic_url
JOIN critic_review cr
    ON cr.metacritic_url = m.metacritic_url
WHERE cr.review_score IS NOT NULL
"""


def get_movies_with_critic_scores():
    """Return critic reviews with each film's number of genres."""
    return run_query(FILMS_SQL)


# Calculate average critic scores for each genre-count group.
# Films with six or more genres are grouped under six.
def get_critic_score_by_genre_count(max_genres=6, min_films=30):
    """Return critic scores grouped by the number of genres."""
    sql = """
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
            LEAST(number_of_genres, %s) AS number_of_genres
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
    HAVING COUNT(DISTINCT m.metacritic_url) >= %s
    ORDER BY fg.number_of_genres
    """
    return run_query(sql, (max_genres, min_films))


# Calculate average critic scores for each individual genre.
def get_mean_critic_score_per_genre():
    """Return the average critic score for each genre."""
    sql = """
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
    ORDER BY g.genre_name
    """
    return run_query(sql)


# Calculate the film-level correlation between genre count and critic score.
def get_film_level_association(max_genres=6):
    """Return the Pearson correlation between genre count and average critic score."""
    sql = """
    WITH film_genres AS (
        SELECT
            metacritic_url,
            LEAST(COUNT(*), %s) AS number_of_genres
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
        ON fs.metacritic_url = fg.metacritic_url
    """
    return run_query(sql, (max_genres,))


# Compare average critic and consumer scores by number of genres.
# Consumer scores are multiplied by ten to match the critic score scale.
# Each film contributes one average score to each group.
def get_critic_vs_consumer_by_genre_count(max_genres=6):
    """Compare film-level average critic and consumer scores by genre count."""
    sql = """
    WITH film_genres AS (
        SELECT
            metacritic_url,
            LEAST(COUNT(*), %s) AS number_of_genres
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
    ORDER BY fg.number_of_genres
    """
    return run_query(sql, (max_genres,))


# Run the analyses and print their results.

if __name__ == "__main__":

    # Average critic score by number of genres.
    score_by_genre_count = get_critic_score_by_genre_count()
    print("Critic score by genre count:")
    print(score_by_genre_count)
    score_by_genre_count.to_csv(
        "critic_score_by_genre_count.csv",
        index=False
    )

    # Average critic score for each individual genre.
    score_per_genre = get_mean_critic_score_per_genre()
    print("Critic score per genre:")
    print(score_per_genre)
    score_per_genre.to_csv(
        "critic_score_per_genre.csv",
        index=False
    )

    # Film-level correlation between genre count and critic score.
    film_level_association = get_film_level_association()
    print("Film-level association:")
    print(film_level_association)
    film_level_association.to_csv(
        "film_level_association.csv",
        index=False
    )

    # Compare critic and consumer scores.
    critic_vs_consumer = get_critic_vs_consumer_by_genre_count()
    print("Critic vs consumer scores by genre count:")
    print(critic_vs_consumer)
    critic_vs_consumer.to_csv(
        "critic_vs_consumer_by_genre_count.csv",
        index=False
    )

    print("All four analysis results have been exported to CSV.")


# Overall result:
# Across 11,342 films, the film-level correlation between genre count
# and average critic score was -0.108, indicating a weak negative
# association. One-genre films had the highest average critic score
# (65.66), while four-genre films had the lowest (61.17).
# Overall, genre count has only a limited association with critic scores.
