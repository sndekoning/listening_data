import sqlite3


# Perhaps deprecated
def sp_next_batch_id(conn: sqlite3.Connection) -> int:
    sql = "SELECT MAX(batch_id) + 1 AS next_id FROM STG_Batch_Log;"
    row = conn.execute(sql).fetchone()
    return row["next_id"]


def sp_open_batch(conn: sqlite3.Connection) -> int | None:
    sql = """
          INSERT INTO main.STG_Batch_Log (status)
          VALUES ('running'); \
          """
    cur = conn.execute(sql)
    return cur.lastrowid


# def sp_set_batch_status(
#         conn: sqlite3.Connection,
#         batch_id: int,
#         status: str
# ) -> None:
#     sql = """
#           UPDATE main.STG_Batch_Log
#           SET status = ?
#           WHERE batch_id = ?; \
#           """
#     cur = conn.execute(sql, [status, batch_id])


def sp_close_batch(conn: sqlite3.Connection, batch_id: int, status: str) -> None:
    sql = f"""
          UPDATE main.STG_Batch_Log
          SET status      = '{status}',
              finished_at = CURRENT_TIMESTAMP
          WHERE batch_id = ?; \
          """
    cur = conn.execute(sql, [batch_id])


def sp_open_batch_step(conn: sqlite3.Connection, batch_id: int, step_name: str, source: str) -> int | None:
    sql = """
          INSERT INTO main.STG_Batch_Step (batch_id, step_name, status, source)
          VALUES (?, ?, 'running', ?); \
          """
    cur = conn.execute(sql, [batch_id, step_name, source])
    return cur.lastrowid


# def sp_set_batch_step_status(
#         conn: sqlite3.Connection,
#         batch_id: int,
#         step_name: str,
#         status: str
# ) -> None:
#     sql = """
#           UPDATE main.STG_Batch_Step
#           SET status = ?
#           WHERE batch_id = ? AND step_name = ?; \
#           """
#     cur = conn.execute(sql, [status, batch_id, step_name])


def sp_close_batch_step(conn: sqlite3.Connection, batch_id: int, step_name: str, status: str) -> None:
    sql = f"""
          UPDATE main.STG_Batch_Step
          SET status = '{status}',
              finished_at = CURRENT_TIMESTAMP
          WHERE batch_id = ? AND step_name = ?; \
          """
    cur = conn.execute(sql, [batch_id, step_name])
