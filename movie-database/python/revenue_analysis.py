# revenue_analysis.py
#
# Question:
#   To what extent is the number of genres associated with a film's
#   worldwide box office revenue?
#
# Each function runs one SQL query (first tested in pgAdmin) through
# run_query() from db.py and returns a pandas DataFrame. The caller never
# has to write SQL: that is the "encapsulation".
#
# Quick demo: run "python revenue_analysis.py" in the VS Code terminal.

import os

from db import run_query


# Shared building block: one row per film that is linked to sales data,
# has at least one genre and has a worldwide revenue figure.
# Used inside the functions below, so the logic is written only once.
FILMS_SQL = """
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
"""


def get_movies_with_genre_count():
    """One row per film: number of genres, worldwide revenue and budget.

    This is the base dataset (about 5,000 films).
    """
    sql = FILMS_SQL + " ORDER BY number_of_genres DESC, title"
    return run_query(sql)


def get_revenue_by_genre_count(max_genres=6, min_films=30):
    """Mean and median worldwide revenue per number of genres.

    max_genres: films with this many genres or more form one group
                (6 means "6 or more"), because the top groups are tiny.
    min_films:  groups with fewer films are left out (HAVING).
    """
    sql = """
        WITH film AS (""" + FILMS_SQL + """)
        SELECT
            LEAST(number_of_genres, %s)                          AS number_of_genres,
            COUNT(*)                                             AS films,
            ROUND(AVG(worldwide_box_office))::BIGINT             AS mean_revenue,
            ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP
                  (ORDER BY worldwide_box_office))::BIGINT       AS median_revenue
        FROM film
        GROUP BY 1
        HAVING COUNT(*) >= %s
        ORDER BY 1
    """
    return run_query(sql, (max_genres, min_films))


def get_revenue_by_budget_band(n_bands=4, max_genres=5, min_films=30):
    """Median revenue per number of genres, within budget bands.

    Films with a known budget are sorted by budget and split into n_bands
    equal groups with NTILE (1 = lowest budgets). If the median revenue
    stays flat within a band, budget explains the overall pattern.

    n_bands:    number of budget bands (4 = quartiles)
    max_genres: films with this many genres or more form one group
    min_films:  groups with fewer films are left out (HAVING)
    """
    sql = """
        WITH film AS (""" + FILMS_SQL + """),
        banded AS (
            SELECT *,
                   NTILE(%s) OVER (ORDER BY production_budget) AS budget_band
            FROM film
            WHERE production_budget IS NOT NULL
        )
        SELECT
            budget_band,
            LEAST(number_of_genres, %s)                          AS number_of_genres,
            COUNT(*)                                             AS films,
            MIN(production_budget)::BIGINT                       AS min_budget,
            MAX(production_budget)::BIGINT                       AS max_budget,
            ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP
                  (ORDER BY worldwide_box_office))::BIGINT       AS median_revenue
        FROM banded
        GROUP BY budget_band, 2
        HAVING COUNT(*) >= %s
        ORDER BY budget_band, 2
    """
    return run_query(sql, (n_bands, max_genres, min_films))


def get_genre_pair_performance(min_films=30):
    """Revenue per genre pair, ranked by revenue per budget dollar.

    A self-join on movie_genre gives every pair of genres a film has.
    median_revenue_per_budget = median of (worldwide revenue / budget)
    per film, e.g. 2.5 means $2.50 earned for every $1 of budget.
    Only films with a known budget are used.

    min_films: pairs with fewer films are left out (HAVING)
    """
    sql = """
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
        HAVING COUNT(*) >= %s
        ORDER BY median_revenue_per_budget DESC
    """
    return run_query(sql, (min_films,))


def get_revenue_by_genre(min_films=30):
    """Mean and median worldwide revenue per single genre.

    A film with 3 genres counts once for each of its genres. This is the
    reference for the genre pairs in get_genre_pair_performance().

    min_films: genres with fewer films are left out (HAVING)
    """
    sql = """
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
        HAVING COUNT(*) >= %s
        ORDER BY median_revenue DESC
    """
    return run_query(sql, (min_films,))


def export_to_csv(df, filename, folder="output"):
    """Save a DataFrame as a CSV file for further analysis.

    The file goes into the 'output' folder (created if needed).
    Returns the path of the saved file.
    """
    os.makedirs(folder, exist_ok=True)
    path = os.path.join(folder, filename)
    df.to_csv(path, index=False, encoding="utf-8")
    return path


# Quick demo: run "python revenue_analysis.py"
if __name__ == "__main__":
    films = get_movies_with_genre_count()
    print("Films in the sample:", len(films))

    by_count = get_revenue_by_genre_count()
    print("\nRevenue per number of genres:\n", by_count)

    by_band = get_revenue_by_budget_band()
    print("\nMedian revenue per budget band:\n", by_band)

    pairs = get_genre_pair_performance()
    print("\nTop 10 genre pairs:\n", pairs.head(10))

    genres = get_revenue_by_genre()
    print("\nRevenue per genre (top 10):\n", genres.head(10))

    for name, df in [("films.csv", films),
                     ("revenue_by_genre_count.csv", by_count),
                     ("revenue_by_budget_band.csv", by_band),
                     ("genre_pairs.csv", pairs),
                     ("revenue_by_genre.csv", genres)]:
        print("Saved:", export_to_csv(df, name))
