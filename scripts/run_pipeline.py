"""
Orchestrator for the ETL run: a single batch of sequential stages
"""

import argparse
import functools
import sqlite3
from collections.abc import Callable, Sequence

from db.connection import get_db
import db.procs.batches as sp_batches

from scripts.ingest_raw_json import ingest_stage
from scripts.parse_json_in_staging import unpack_stage

# Stage contract: receive the connection and the batch id, execute the
# stage's steps via etl.runner.run_step.
Stage = Callable[[sqlite3.Connection, int], None]

# Registration point for the pipeline. Order of the entries is the
# execution order. Commented entries are the next stages to implement.
STAGES: dict[str, Stage] = {
    "ingest_raw_json": ingest_stage,
    "parse_to_typed" : unpack_stage
    # TODO: JSON -> typed staging columns
    # TODO: Unpacking dim and fact tables
}


def _validate_stage(selected: Sequence[str] | None) -> list[str]:
    chosen = list(selected) if selected else list(STAGES)
    unknown = [name for name in chosen if name not in STAGES]
    if unknown:
        raise ValueError(f"Unknown stages: {', '.join(unknown)}")
    return chosen


def _ensure_batch_is_open(conn: sqlite3.Connection, batch_id: int) -> None:
    row = sp_batches.sp_lookup_batch_id(conn, batch_id)
    if row is None:
        raise LookupError(f"Batch ID {batch_id!r} does not exist")
    if row["status"] != "running":
        raise ValueError(
            f"Batch ID {batch_id!r} is not open for further stages "
            f"status: {row['status']!r}"
        )


def _infer_scope(chosen: list[str]) -> str:
    return 'full' if chosen == list(STAGES) else 'partial'


def _open_new_batch(conn: sqlite3.Connection, run_scope: str) -> int | None:
    batch_id = sp_batches.sp_open_batch(conn, run_scope)
    conn.commit()
    print(f"Opened batch: {batch_id!r}")
    return batch_id


def _close_batch(conn: sqlite3.Connection, batch_id: int, status: str) -> None:
    sp_batches.sp_close_batch(conn, batch_id, status)
    conn.commit()
    print(f"Closed batch: {batch_id!r} with status: {status!r}")


def run_pipeline(
        selected: Sequence[str] | None = None,
        batch_id: int | None = None,
        finalize: bool = False,
        abort: bool = False,
        force_scope: str | None = None,
) -> int:
    """Run the named stages or the full pipeline as a single batch"""
    chosen = _validate_stage(selected)
    run_scope = force_scope or _infer_scope(chosen)

    with get_db() as conn:
        # Phase 1: acquire a batch (open new, attach, or abort outright).
        if abort:
            if batch_id is None:
                raise ValueError("--abort requires --batch-id of an open batch")
            _ensure_batch_is_open(conn, batch_id)
            _close_batch(conn, batch_id, "aborted")
            return batch_id
        if batch_id is not None:
            _ensure_batch_is_open(conn, batch_id)
        else:
            batch_id = _open_new_batch(conn, run_scope)

        try:
            # Phase 2: execute stages
            for name in chosen:
                STAGES[name](conn, batch_id)

            # Phase 3: close or deliberately keep open.
            if finalize or run_scope == 'full':
                _close_batch(conn, batch_id, "completed")
            # else: leave batch running for later attachment
        except Exception as exc:
            conn.rollback()
            if finalize or run_scope == 'full':
                _close_batch(conn, batch_id, f"failed: {exc!r:200}")
            raise
        return batch_id


def _add_arguments(parser: argparse.ArgumentParser) -> None:
    parser.add_argument("--stage", action="append", choices=sorted(STAGES),
                        metavar="NAME",
                        help=("run only the named stage(s), in the order given;"
                              "repeat the flag for several stages; omit for the full pipeline")
                        )
    parser.add_argument("--batch-id", action="store", type=int, metavar="ID",
                        help="Run attach mode on only the named batch;"
                        )
    parser.add_argument("--force-scope", action="store", choices=["full", "partial"],
                        metavar="SCOPE", )
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--finalize", action="store_true",
                        help=("Finalize the pipeline and close the batch; "
                              "Default behaviour is to close the batch; "
                              "Partial batches must be manually closed;")
                        )
    group.add_argument("--abort", action="store_true",
                        help="Abort the pipeline and close the batch;"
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
    parser.set_defaults(func=functools.partial(run_from_args, parser=parser))


def run_from_args(args: argparse.Namespace, *, parser: argparse.ArgumentParser) -> int:
    if args.abort and args.stage:
        parser.error(
            "--abort closes a batch and runs no stages; "
            "it cannot be combined with --stage"
        )
    return run_pipeline(
        selected=args.stage,
        batch_id=args.batch_id,
        finalize=args.finalize,
        abort=args.abort,
        force_scope=args.force_scope,
    )


def main(argv: Sequence[str] | None = None) -> None:
    parser = build_parser()
    run_from_args(parser.parse_args(argv), parser=parser)


if __name__ == "__main__":
    main()
