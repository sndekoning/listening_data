"""
Shared transaction control and logging machinery for every ETL stage.
"""

import sqlite3
from collections.abc import Callable

import db.procs.batches as sp_batches

# A unit of work executed inside one batch step.
StepWork = Callable[[sqlite3.Connection], int]


def _step_already_completed(conn: sqlite3.Connection, batch_id: int, step_name: str) -> bool:
    row = sp_batches.sp_lookup_batch_step(conn, batch_id, step_name)
    return row is not None and row["status"] == "completed"


def run_step(
        conn: sqlite3.Connection,
        batch_id: int,
        step_name: str,
        source: str,
        work: StepWork,
) -> int | None:
    """Run one batch step under the standard transaction protocol.

    Guarantees per step: the 'running' step row is committed before any
    data work; on success the work and the 'completed' marker commit
    atomically; on failure the work is rolled back, the step is marked
    'failed', the exception is re-raised.
    """
    if _step_already_completed(conn, batch_id, step_name):
        print(f"Skipped {step_name!r} for batch_id: {batch_id!r}")
        return None

    print(f"Running {step_name!r} for batch_id: {batch_id!r}")
    sp_batches.sp_open_batch_step(conn, batch_id, step_name, source)
    conn.commit()
    try:
        total = work(conn)
    except Exception as exc:
        conn.rollback()
        sp_batches.sp_close_batch_step(conn, batch_id, step_name, f"failed: {exc!r:.200}")
        conn.commit()
        raise
    sp_batches.sp_close_batch_step(conn, batch_id, step_name, "completed")
    conn.commit()
    print(f"Completed {step_name!r} for batch_id: {batch_id!r}")
    return total
