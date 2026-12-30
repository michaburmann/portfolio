# Movie database

**Question:** do films with more genres earn more at the box office?

**Answer:** at first sight yes. Median worldwide revenue climbs from $1.3M for one genre to $134M for six or more. Compare films with similar budgets and most of that climb disappears. Some differences remain: the cheapest films with a single genre earn less, and among the most expensive films four or more genres still go with higher revenue.

![Median revenue by number of genres within four budget groups](images/revenue_by_budget_band.png)

## What was built

A PostgreSQL database of 15 tables from four scraped files: 11,364 films, 30,612 sales records and about 555,000 critic and user reviews.

The hard part: the film and sales files share no key. Films are linked on title and release year, and only when that combination is unique on both sides. That linked 7,993 films (70%). 26 ambiguous cases stay unlinked instead of guessed.

![Database schema](images/database_schema.png)

*The two score tables continue below the picture: each holds 93 text variables per review.*

## Where to look

| File | What it shows |
|---|---|
| [02_movies_and_box_office.sql](sql/02_movies_and_box_office.sql) | Cleaning, normalising and matching two sources without a shared key |
| [05_revenue_by_genre_count.sql](sql/05_revenue_by_genre_count.sql) | The analysis: medians, budget bands, genre pairs |
| [revenue_analysis.py](python/revenue_analysis.py) | The same analysis as Python functions that return dataframes |

The other SQL files load the raw data and build the review tables.

## Known limits

- Matching on title and year misses films with different spellings.
- Money is stored as floating point. For exact amounts, `NUMERIC` would be the better choice.
- This shows association, not cause.

Built by a team of three. Tools: PostgreSQL, SQL, Python (pandas, psycopg2).
