"""
Orchestrator for the ETL run: a single batch of sequential stages
"""

import argparse
import sqlite3
from collections.abc import Callable, Sequence

from db.connection import get_db
import db.procs.batches as sp_batches

from scripts.ingest_raw_json import ingest_stage

# Stage contract: receive the connection and the batch id, execute the
# stage's steps via etl.runner.run_step.
Stage = Callable[[sqlite3.Connection, int], None]

# Registration point for the pipeline. Order of the entries is the
# execution order. Commented entries are the next stages to implement.
STAGES: dict[str, Stage] = {
    "ingest_raw_json": ingest_stage,
    # TODO: JSON -> typed staging columns
    # TODO: Unpacking dim and fact tables
}


def run_pipeline(selected: Sequence[str] | None = None) -> int:
    """Run the named stages or the full pipeline as a single batch"""
    chosen = list(selected) if selected else list(STAGES)
    unknown = [name for name in chosen if name not in STAGES]
    if unknown:
        raise ValueError(f"Unknown stages: {', '.join(unknown)}")

    with get_db() as conn:
        batch_id = sp_batches.sp_open_batch(conn)
        conn.commit()
        print(f"Opened batch: {batch_id!r}")
        try:
            for name in chosen:
                STAGES[name](conn, batch_id)
            sp_batches.sp_close_batch(conn, batch_id, "completed")
            conn.commit()
            print(f"Completed batch: {batch_id!r}")
        except Exception as exc:
            conn.rollback()
            sp_batches.sp_close_batch(conn, batch_id, f"failed: {exc!r:200}")
            conn.commit()
            raise
        return batch_id


def _add_arguments(parser: argparse.ArgumentParser) -> None:
    parser.add_argument("--stage", action="append", choices=sorted(STAGES),
                        metavar="NAME",
                        help=("run only the named stage(s), in the order given;"
                              "repeat the flag for several stages; omit for the full pipeline")
                        )


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Run the ETL pipeline as a single batch"
    )
    _add_arguments(parser)
    return parser


def register(subparsers: argparse._SubParsersAction) -> None:
    """Embed the pipeline as a subcommand of a project-level CLI."""
    parser = subparsers.add_parser(
        "pipeline", help="Run the ETL pipeline as a single batch."
    )
    _add_arguments(parser)
    parser.set_defaults(func=run_from_args)


def run_from_args(args: argparse.Namespace) -> int:
    return run_pipeline(args.stage)


def main(argv: Sequence[str] | None = None) -> None:
    run_from_args(build_parser().parse_args(argv))


if __name__ == "__main__":
    main()
