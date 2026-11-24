import argparse
from pathlib import Path

from db.migrate import DEFAULT_DB_PATH, migrate, status
from scripts.generate_schema import SCHEMA_OUT, generate_schema
import scripts.run_pipeline as run_pipeline


def main() -> None:
    parser = argparse.ArgumentParser(description="Personal Listening Analysis tooling")
    sub = parser.add_subparsers(dest="command", required=True)

    mig = sub.add_parser("migrate", help="Apply pending migrations to the database")
    mig.add_argument("--db", type=Path, default=Path(DEFAULT_DB_PATH), help="database file path")
    mig.add_argument("--status", action="store_true", help="list applied and pending migrations without applying")
    mig.set_defaults(func=cmd_migrate)

    schema = sub.add_parser("schema", help="Generate Schema file based on migrations")
    schema.add_argument("--out-path", type=Path, default=SCHEMA_OUT)
    schema.set_defaults(func=cmd_schema)

    run_pipeline.register(sub)

    args = parser.parse_args()
    args.func(args)


def cmd_migrate(args: argparse.Namespace) -> None:
    if args.status:
        status(str(args.db))
    else:
        applied = migrate(str(args.db))
        print(f"{applied} migration(s) applied")

def cmd_schema(args: argparse.Namespace) -> None:
    generate_schema(args.out_path)


if __name__ == "__main__":
    main()