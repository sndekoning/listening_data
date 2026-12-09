import sqlite3
import tempfile
from pathlib import Path

from db.migrate import MIGRATIONS_TABLE, migrate

PROJECT_ROOT = Path(__file__).resolve().parents[1]
SCHEMA_OUT = PROJECT_ROOT / "db" / "schema.sql"
HEADER = """
    -- GENERATED FILE: output of generate_schema.py from migrations/*.sql.
    -- Do not run directly; migrations are the source of truth.
    --------------------------------------------------------------------- 
    """

def generate_schema(out_path: Path = SCHEMA_OUT) -> None:
    with tempfile.TemporaryDirectory() as tmp:
        db_path = Path(tmp) / "schema_build.db"
        applied = migrate(str(db_path))
        conn = sqlite3.connect(db_path)
        try:
            dump = "\n".join(
                line for line in conn.iterdump()
                if MIGRATIONS_TABLE not in line and 'INSERT INTO' not in line
            )
        finally:
            conn.close()
    out_path.write_text(HEADER + dump + "\n", encoding="utf-8", newline="\n")
    print(f"schema written to {out_path} ({applied} migrations applied)")

def main() -> None:
    generate_schema()

if __name__ == "__main__":
    main()
    