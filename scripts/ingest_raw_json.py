"""Ingest raw Spotify JSON exports into the staging layer.

Two source categories share one ingestion pipeline:

- Account data: one JSON file -> one dedicated staging table.
- Streaming data: one JSON file per year -> all files into a single
  staging table, one batch step per year file.

The file-to-table mapping is declarative (see ACCOUNT_SOURCES and
STREAMING_SOURCES); parsing is generic and shared by all files.

Transaction protocol (single connection, explicit commits):

1. INSERT the batch row ('running') and commit: the batch exists in
   the log even if the process crashes.
2. Per file: INSERT the step row ('running') and commit.
3. Insert staging records without committing.
4. Mark the step 'completed' and commit: the step's records and its
   completion marker become visible atomically.
5. On failure: rollback (discards the step's uncommitted records,
   releases the write lock), mark the step 'failed', commit, re-raise.
6. Mark the batch 'completed' or 'failed' under the same rule.

A second connection is never used: while this connection holds an open
write transaction, any other connection blocks with 'database is
locked'. Failure auditing happens on the same connection, after a
rollback.
"""
# TODO: Add diff logic to avoid reinserting duplicate records between full data-dumps.
# TODO: Add step specific naming ingest_raw_json/step_name

import json
from collections.abc import Callable, Iterator
from dataclasses import dataclass
import functools
import sqlite3
from pathlib import Path
from typing import Any

import db.procs.staging as sp_staging
from etl.runner import run_step

DATA_DIR = Path(__file__).resolve().parents[1] / "data" / "raws" / "Spotify"

# Signature every staging insert procedure must satisfy:
# (conn, record_json, source_name, batch_id)
InsertProc = Callable[[Any, str, str, int], None]


@dataclass(frozen=True)
class SourceSpec:
    """Maps raw files of one source to the staging procedure receiving them."""
    category: str
    pattern: str
    step_name: str
    insert: InsertProc


ACCOUNT_SOURCES: tuple[SourceSpec, ...] = (
    SourceSpec(
        category="Account",
        pattern="Marquee.json",
        step_name="account/marquee",
        insert=sp_staging.sp_insert_account_marquee,
    ),
    SourceSpec(
        category="Account",
        pattern="Playlist1.json",
        step_name="account/playlists",
        insert=sp_staging.sp_insert_account_playlist1,
    ),
    SourceSpec(
        category="Account",
        pattern="Inferences.json",
        step_name="account/inferences",
        insert=sp_staging.sp_insert_account_inferences,
    ),
)

STREAMING_SOURCES: tuple[SourceSpec, ...] = (
    SourceSpec(
        category="Streaming",
        pattern="*.json",
        step_name="streaming",
        insert=sp_staging.sp_insert_streaming_history_audio,
    ),
)


def _get_latest_data_dir(category: str) -> Path:
    """Return the most recent export directory matching the category."""
    matches = sorted(DATA_DIR.glob(f"*{category}*"))
    if not matches:
        raise FileNotFoundError(f"No data directory for {category!r} in {DATA_DIR}")
    return matches[-1]


def iter_raw_records(path: Path) -> Iterator[str]:
    """Yield each record of a raw Spotify JSON file as a JSON string.

    Accepts either a top-level array or a single-key object wrapping an
    array, which covers all current export formats. Records may be
    objects (streaming history, playlists, marquee) or plain strings
    (Inferences.json).
    """
    with path.open(encoding="utf-8") as f:
        data = json.load(f)

    if isinstance(data, list):
        records: list[Any] = data
    elif (
            isinstance(data, dict)
            and len(data) == 1
            and isinstance(next(iter(data.values()), None), list)
    ):
        records = next(iter(data.values()))
    else:
        raise TypeError(
            f"{path.name}: Unexpected JSON root-type {type(data).__name__}"
        )

    for index, entry in enumerate(records):
        if isinstance(entry, (dict, str)):
            yield json.dumps(entry, ensure_ascii=False)
        else:
            raise TypeError(
                f"{path.name}: unsupported record at index {index}: "
                f"{type(entry).__name__}"
            )


def _ingest_file(conn: sqlite3.Connection, path: Path, spec: SourceSpec, batch_id: int) -> int:
    count: int = 0
    for record in iter_raw_records(path):
        spec.insert(conn, record, f"{path.parent.name}/{path.stem}", batch_id)
        count += 1
    print(f"Ingested {count} records for {spec.step_name}")
    return count


def ingest_stage(conn: sqlite3.Connection, batch_id: int) -> None:
    for spec in ACCOUNT_SOURCES + STREAMING_SOURCES:
        data_dir = _get_latest_data_dir(spec.category)
        paths = sorted(data_dir.glob(f"*{spec.pattern}*"))
        if not paths:
            raise FileNotFoundError(f"No files matching {spec.pattern!r} in {data_dir}")
        for path in paths:
            # Hierarchical step names: ingest/<target>[/<file>].
            # The file suffix keeps streaming step names unique per year.
            step_base = f"ingest/{spec.step_name}"
            step_name = (f"{step_base}/{path.stem}" if len(paths) > 1 else step_base)

            work = functools.partial(_ingest_file, path=path, spec=spec, batch_id=batch_id)
            run_step(conn, batch_id, step_name, f"{path.parent.name}/{path.name}", work)
