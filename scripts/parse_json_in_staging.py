import functools
import sqlite3
from collections.abc import Callable
from dataclasses import dataclass
from typing import Any

import db.procs.staging as sp_staging
from etl.runner import run_step

# Unpack SP signature
ParseProc = Callable[[Any, int], None]


@dataclass(frozen=True)
class TableSpec:
    table: str
    step_name: str
    parse: ParseProc


TABLES: tuple[TableSpec, ...] = (
    TableSpec(
        table='main.STG_Account_Inferences',
        step_name='unpack/account/inferences',
        parse=sp_staging.sp_unpack_account_inferences,
    ),
    TableSpec(
        table='main.STG_Account_Marquee',
        step_name='unpack/account/marquee',
        parse=sp_staging.sp_unpack_account_marquee,
    ),
    TableSpec(
        table='main.STG_Account_Playlist1',
        step_name='unpack/account/playlist',
        parse=sp_staging.sp_unpack_account_playlist1,
    ),
    TableSpec(
        table='main.STG_Account_Playlist_Tracks',
        step_name='ingest/account/playlist_tracks',
        parse=sp_staging.sp_insert_account_playlist_tracks,
    ),
    TableSpec(
        table='main.STG_Account_Playlist_Tracks',
        step_name='unpack/account/playlist_tracks',
        parse=sp_staging.sp_unpack_account_playlist_tracks,
    ),
    TableSpec(
        table='main.STG_Streaming_History_Audio',
        step_name='unpack/streaming/history/audio',
        parse=sp_staging.sp_unpack_streaming_history_audio,
    )
)


def _run_proc(conn: sqlite3.Connection, batch_id: int, spec: ParseProc) -> None:
    spec.parse(conn, batch_id)


def unpack_stage(conn: sqlite3.Connection, batch_id: int) -> None:
    for spec in TABLES:
        work = functools.partial(_run_proc, batch_id=batch_id, spec=spec)
        run_step(conn, batch_id, spec.step_name, spec.table, work)
