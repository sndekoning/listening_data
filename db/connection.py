# db/connection.py
import sqlite3
from contextlib import contextmanager

DB_PATH = "db/listening_data.db"

def make_connection(db_path: str = DB_PATH, *, autocommit: bool = False,
                    foreign_keys: bool = True) -> sqlite3.Connection:
    '''
    Enables transaction control.
    '''
    conn = sqlite3.connect(
        db_path,
        isolation_level=None if autocommit else "",
    )
    conn.execute("PRAGMA journal_mode = WAL")
    if foreign_keys:
        conn.execute("PRAGMA foreign_keys = ON")
    conn.row_factory = sqlite3.Row
    return conn

@contextmanager
def get_db():
    conn = make_connection()
    try:
        yield conn
        conn.commit()
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()