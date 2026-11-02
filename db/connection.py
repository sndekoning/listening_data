# db/connection.py
import sqlite3
from contextlib import contextmanager
from pathlib import Path

PROJECT_ROOT = Path(__file__).resolve().parents[1]
DB_PATH = PROJECT_ROOT / "data" / "listening_data.db"

def make_connection(db_path: Path = DB_PATH, *, autocommit: bool = False,
                    foreign_keys: bool = True) -> sqlite3.Connection:

    # Enables transaction control.
    conn = sqlite3.connect(
        db_path,
        isolation_level=None if autocommit else "DEFERRED",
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