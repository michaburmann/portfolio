# db.py: shared database connection for the movie_db analysis module.
# Every analysis module function uses run_query() from this file, so the
# connection settings live in one place.
#
# The settings come from the .env file in this folder (never uploaded to
# GitLab, see .gitignore): no passwords in code.

import os
from decimal import Decimal

import pandas as pd
import psycopg2
from dotenv import load_dotenv

# Read the settings from .env into environment variables
load_dotenv()


def get_connection():
    """Open a connection to movie_db with the settings from .env."""
    return psycopg2.connect(
        host=os.getenv("DB_HOST"),
        port=os.getenv("DB_PORT"),
        dbname=os.getenv("DB_NAME"),
        user=os.getenv("DB_USER"),
        password=os.getenv("DB_PASSWORD"),
    )


def run_query(sql, params=None):
    """Run a SELECT query and return the result as a pandas DataFrame.

    sql:    the SQL text, with %s where a value goes
    params: the values for those %s placeholders, as a tuple
           
    """
    conn = get_connection()
    try:
        cur = conn.cursor()
        cur.execute(sql, params)
        rows = cur.fetchall()                          # list of tuples
        columns = [col[0] for col in cur.description]  # the column names
        cur.close()
    finally:
        conn.close()                                   # always close, even after an error
    df = pd.DataFrame(rows, columns=columns)

    # which psycopg2 turns into Python Decimal objects. pandas cannot do
    # statistics with those, so every Decimal column becomes a normal float.
    for col in df.columns:
        if df[col].apply(lambda value: isinstance(value, Decimal)).any():
            df[col] = df[col].astype(float)
    return df


# Quick test: run "python db.py" in the VS Code terminal
if __name__ == "__main__":
    print(run_query("SELECT COUNT(*) AS films FROM movie"))
