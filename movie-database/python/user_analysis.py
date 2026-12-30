# user_analysis.py
#
# Question:
# To what extent is the number of genres associated with the scores
# consumers give a film?
#
# Each function runs one SQL query (first tested in pgAdmin, see
# 07_user_scores_by_genre_count.sql) and returns a pandas DataFrame.
# The user of these functions never has to write SQL.
#
# Needs: the database is built (files 01, 02 and 04_user_reviews.sql)
# and the shared connection file db.py with a filled-in .env.
#
# Quick demo: run "python user_analysis.py" in the VS Code terminal.

import os

from db import run_query


def get_user_score_per_film(min_reviews=1):
    """Average user score and number of user reviews per film.

    min_reviews: films with fewer user reviews are left out.
    """
    sql = """
        SELECT metacritic_url,
               ROUND(AVG(review_score), 2) AS avg_user_score,
               COUNT(*)                    AS number_of_reviews
        FROM user_review
        GROUP BY metacritic_url
        HAVING COUNT(*) >= %s
        ORDER BY number_of_reviews DESC
    """
    return run_query(sql, (min_reviews,))


def get_user_score_by_genre_count(max_genres=6, min_films=30):
    """Average user score per number of genres, over all reviews.

    avg_user_score_x10 puts the score (0-10) on the critic scale (0-100).
    max_genres: films with this many genres or more form one group
                (6 means "6 or more").
    min_films: groups with fewer films are left out, because they are too small.
    """
    sql = """
        WITH genre_count AS (
            SELECT metacritic_url, LEAST(COUNT(*), %s) AS number_of_genres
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
        HAVING COUNT(DISTINCT r.metacritic_url) >= %s
        ORDER BY g.number_of_genres
    """
    return run_query(sql, (max_genres, min_films))


def get_user_score_per_genre(min_films=30):
    """Average user score per genre.

    A film with 3 genres counts once for each of its genres.
    min_films: genres with fewer films are left out.
    """
    sql = """
        SELECT ge.genre_name,
               COUNT(DISTINCT r.metacritic_url) AS number_of_films,
               COUNT(*)                         AS number_of_reviews,
               ROUND(AVG(r.review_score), 2)    AS avg_user_score
        FROM user_review r
        JOIN movie_genre mg ON mg.metacritic_url = r.metacritic_url
        JOIN genre ge       ON ge.genre_id = mg.genre_id
        GROUP BY ge.genre_name
        HAVING COUNT(DISTINCT r.metacritic_url) >= %s
        ORDER BY avg_user_score DESC
    """
    return run_query(sql, (min_films,))


def get_helpfulness_by_genre_count(max_genres=6, min_films=30):
    """Average review helpfulness per number of genres.

    Helpfulness = thumbs_up / thumbs_total (share of readers who found
    the review useful). Reviews with thumbs_total = 0 are skipped.
    max_genres: films with this many genres or more form one group
                (6 means "6 or more").
    min_films: groups with fewer films are left out.
    """
    sql = """
        WITH genre_count AS (
            SELECT metacritic_url, LEAST(COUNT(*), %s) AS number_of_genres
            FROM movie_genre
            GROUP BY metacritic_url
        )
        SELECT g.number_of_genres,
               COUNT(DISTINCT r.metacritic_url) AS number_of_films,
               COUNT(*)                         AS number_of_reviews,
               ROUND(AVG(r.thumbs_up::NUMERIC / r.thumbs_total), 3) AS avg_helpfulness
        FROM user_review r
        JOIN genre_count g ON g.metacritic_url = r.metacritic_url
        WHERE r.thumbs_total > 0
        GROUP BY g.number_of_genres
        HAVING COUNT(DISTINCT r.metacritic_url) >= %s
        ORDER BY g.number_of_genres
    """
    return run_query(sql, (max_genres, min_films))


def get_film_score_by_genre_count(min_reviews=5, max_genres=6, min_films=30):
    """Average user score per number of genres, where every film counts once.

    In get_user_score_by_genre_count a film with 2,000 reviews weighs more
    than a film with 10. Here we first take the average per film, then
    average those film scores, so each film has the same weight.
    min_reviews: films with fewer user reviews are left out.
    max_genres: films with this many genres or more form one group
                (6 means "6 or more").
    min_films: groups with fewer films are left out.
    """
    sql = """
        WITH film_score AS (
            SELECT metacritic_url, AVG(review_score) AS film_avg
            FROM user_review
            GROUP BY metacritic_url
            HAVING COUNT(*) >= %s
        ),
        genre_count AS (
            SELECT metacritic_url, LEAST(COUNT(*), %s) AS number_of_genres
            FROM movie_genre
            GROUP BY metacritic_url
        )
        SELECT g.number_of_genres,
               COUNT(*)                  AS number_of_films,
               ROUND(AVG(f.film_avg), 2) AS avg_film_user_score
        FROM film_score f
        JOIN genre_count g ON g.metacritic_url = f.metacritic_url
        GROUP BY g.number_of_genres
        HAVING COUNT(*) >= %s
        ORDER BY g.number_of_genres
    """
    return run_query(sql, (min_reviews, max_genres, min_films))


def save_csv(df, filename, folder="output"):
    """Save a DataFrame as a CSV file in the output folder and return the path."""
    os.makedirs(folder, exist_ok=True)
    path = os.path.join(folder, filename)
    df.to_csv(path, index=False)
    return path


# Quick demo: run "python user_analysis.py"
if __name__ == "__main__":
    results = {
        "user_score_per_film.csv": get_user_score_per_film(),
        "user_score_by_genre_count.csv": get_user_score_by_genre_count(),
        "user_score_per_genre.csv": get_user_score_per_genre(),
        "helpfulness_by_genre_count.csv": get_helpfulness_by_genre_count(),
        "film_score_by_genre_count.csv": get_film_score_by_genre_count(),
    }
    for filename, df in results.items():
        print("\n" + filename)
        print(df.head(10))
        print("Saved:", save_csv(df, filename))
