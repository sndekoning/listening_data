import sqlite3

__all__ = [
    "sp_get_latest_open_batch",
    "sp_lookup_batch_id",
    "sp_open_batch",
    "sp_close_batch",
    "sp_open_batch_step",
    "sp_close_batch_step",
]


def sp_get_latest_open_batch(conn: sqlite3.Connection) -> int | None:
    sql = """
          SELECT batch_id
          FROM main.STG_Batch_Log
          WHERE status = 'running'
          ORDER BY batch_id DESC
          LIMIT 1; \
          """
    row = conn.execute(sql).fetchone()
    return row["batch_id"] if row is not None else None


def sp_lookup_batch_id(conn: sqlite3.Connection, batch_id: int) -> sqlite3.Row | None:
    sql = """
          SELECT batch_id, started_at, status, finished_at, run_scope
          FROM main.STG_Batch_Log
          WHERE batch_id = ?
          LIMIT 1; \
          """
    row = conn.execute(sql, [batch_id]).fetchone()
    return row


def sp_open_batch(conn: sqlite3.Connection, run_scope: str = 'full') -> int | None:
    sql = """
          INSERT INTO main.STG_Batch_Log (status, run_scope)
          VALUES ('running', ?); \
          """
    cur = conn.execute(sql, [run_scope])
    return cur.lastrowid


def sp_close_batch(conn: sqlite3.Connection, batch_id: int, status: str) -> None:
    sql = """
          UPDATE main.STG_Batch_Log
          SET status      = ?,
              finished_at = CURRENT_TIMESTAMP
          WHERE batch_id = ?; \
          """
    conn.execute(sql, [status, batch_id])


def sp_open_batch_step(conn: sqlite3.Connection, batch_id: int, step_name: str, source: str) -> int | None:
    sql = """
          INSERT INTO main.STG_Batch_Step (batch_id, step_name, status, source)
          VALUES (?, ?, 'running', ?); \
          """
    cur = conn.execute(sql, [batch_id, step_name, source])
    return cur.lastrowid


def sp_close_batch_step(conn: sqlite3.Connection, batch_id: int, step_name: str, status: str) -> None:
    sql = """
          UPDATE main.STG_Batch_Step
          SET status = ?,
              finished_at = CURRENT_TIMESTAMP
          WHERE batch_id = ? AND step_name = ?; \
          """
    conn.execute(sql, [status, batch_id, step_name])
