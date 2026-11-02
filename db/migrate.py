"""
db/migrate.py — minimal SQLite migration runner.

Applies .sql files from db/migrations/ in lexicographic order, exactly once
each, and records them in a _migrations table. Run it as a script or import
and call migrate() from application startup or a Makefile/CI step.

Usage:
    python -m db.migrate                # uses default DB path
    python -m db.migrate --db my.db     # explicit database
    python -m db.migrate --status        # show applied/pending migrations

Migration file conventions:
    - Plain .sql files: 001_init.sql, 002_add_orders_indexes.sql, ...
    - Zero-padded numbers keep ordering correct up to 999 migrations.
    - Each file runs inside its own transaction; a failure rolls back that
      file only. SQLite DDL is transactional, so this is safe.
    - Do not write BEGIN/COMMIT inside the .sql files; the runner handles it.
"""

from __future__ import annotations

import argparse
import logging
import sqlite3
import sys
from db.connection import make_connection
from pathlib import Path
from typing import NamedTuple

logger = logging.getLogger("migrate")

# Default to the project database; override with --db or MIGRATE_DB env var.
DEFAULT_DB_PATH = "data/listening_data.db"

# Directory holding numbered .sql files, relative to this file.
MIGRATIONS_DIR = Path(__file__).resolve().parent / "migrations"

MIGRATIONS_TABLE = "_migrations"


class Migration(NamedTuple):
    filename: str
    path: Path


def connect(db_path: str) -> sqlite3.Connection:
    return make_connection(db_path, autocommit=True)


def ensure_migrations_table(conn: sqlite3.Connection) -> None:
    conn.execute(
        f"""
        CREATE TABLE IF NOT EXISTS {MIGRATIONS_TABLE} (
            id           INTEGER PRIMARY KEY AUTOINCREMENT,
            filename     TEXT NOT NULL UNIQUE,
            checksum     TEXT NOT NULL,
            applied_at   TEXT NOT NULL DEFAULT (datetime('now'))
        )
        """
    )


def applied_filenames(conn: sqlite3.Connection) -> set[str]:
    rows = conn.execute(f"SELECT filename FROM {MIGRATIONS_TABLE}").fetchall()
    return {row["filename"] for row in rows}


def discover_migrations() -> list[Migration]:
    if not MIGRATIONS_DIR.is_dir():
        raise SystemExit(f"Migrations directory not found: {MIGRATIONS_DIR}")
    files = sorted(MIGRATIONS_DIR.glob("*.sql"))
    if not files:
        raise SystemExit(f"No .sql files found in {MIGRATIONS_DIR}")
    return [Migration(f.name, f) for f in files]


def _checksum(path: Path) -> str:
    import hashlib

    return hashlib.sha256(path.read_bytes()).hexdigest()


def _verify_checksums(conn: sqlite3.Connection, migrations: list[Migration]) -> None:
    """Guard against editing a migration that has already been applied."""
    applied = {
        row["filename"]: row["checksum"]
        for row in conn.execute(f"SELECT filename, checksum FROM {MIGRATIONS_TABLE}")
    }
    for mig in migrations:
        if mig.filename in applied and applied[mig.filename] != _checksum(mig.path):
            raise SystemExit(
                f"Checksum mismatch for {mig.filename}: applied migrations must "
                f"never be edited. Write a new migration instead."
            )


def apply_migration(conn: sqlite3.Connection, mig: Migration) -> None:
    sql = mig.path.read_text(encoding="utf-8")
    logger.info("Applying %s", mig.filename)
    try:
        conn.execute("BEGIN")
        # Note: conn.executescript() would implicitly COMMIT, breaking our
        # transaction, so we split statements and run them inside ours:
        for statement in _split_statements(sql):
            conn.execute(statement)
        conn.execute(
            f"INSERT INTO {MIGRATIONS_TABLE} (filename, checksum) VALUES (?, ?)",
            (mig.filename, _checksum(mig.path)),
        )
        conn.execute("COMMIT")
    except Exception:
        conn.execute("ROLLBACK")
        logger.exception("Failed applying %s; rolled back", mig.filename)
        raise


def _split_statements(sql: str) -> list[str]:
    """
    Split SQL into individual statements using sqlite3.complete_statement(),
    which correctly handles CREATE TRIGGER ... BEGIN ... END; blocks (a naive
    line-ends-with-semicolon split would cut trigger bodies in half and cause
    'incomplete input' errors). Whole-line -- comments are skipped.
    """
    statements: list[str] = []
    buffer = ""
    for line in sql.splitlines(keepends=True):
        if line.strip().startswith("--"):
            continue
        buffer += line
        if sqlite3.complete_statement(buffer):
            stmt = buffer.strip().rstrip(";").strip()
            if stmt:
                statements.append(stmt)
            buffer = ""
    remainder = buffer.strip().rstrip(";").strip()
    if remainder:
        statements.append(remainder)
    return statements


def migrate(db_path: str = DEFAULT_DB_PATH) -> int:
    """Apply all pending migrations. Returns the number applied."""
    migrations = discover_migrations()
    conn = connect(db_path)
    try:
        ensure_migrations_table(conn)
        _verify_checksums(conn, migrations)
        already = applied_filenames(conn)
        pending = [m for m in migrations if m.filename not in already]
        for mig in pending:
            apply_migration(conn, mig)
        logger.info("%d applied, %d pending", len(already), len(pending))
        return len(pending)
    finally:
        conn.close()


def status(db_path: str = DEFAULT_DB_PATH) -> None:
    migrations = discover_migrations()
    conn = connect(db_path)
    try:
        ensure_migrations_table(conn)
        applied = applied_filenames(conn)
    finally:
        conn.close()
    for mig in migrations:
        marker = "applied  " if mig.filename in applied else "PENDING  "
        print(f"{marker}{mig.filename}")
    print(f"\n{len(applied)} applied, {len(migrations) - len(applied)} pending")


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="SQLite migration runner")
    parser.add_argument("--db", default=DEFAULT_DB_PATH, help="database file path")
    parser.add_argument("--status", action="store_true", help="list migration status")
    parser.add_argument("-v", "--verbose", action="store_true")
    args = parser.parse_args(argv)

    logging.basicConfig(
        level=logging.DEBUG if args.verbose else logging.INFO,
        format="%(message)s",
    )

    if args.status:
        status(args.db)
        return 0
    migrate(args.db)
    return 0


if __name__ == "__main__":
    sys.exit(main())