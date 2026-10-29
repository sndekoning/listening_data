import sqlite3
# Perhaps deprecated
def sp_next_batch_id(conn: sqlite3.Connection) -> int :
    sql = "SELECT MAX(batch_id) + 1 AS next_id FROM STG_Batch_Log;"
    row = conn.execute(sql).fetchone()
    return row["next_id"]

def sp_open_batch(conn: sqlite3.Connection) -> int | None:
    sql = """
        INSERT INTO STG_Batch_Log (status) VALUES ('running');
    """
    cur = conn.execute(sql)
    return cur.lastrowid

def sp_set_batch_status(
    conn: sqlite3.Connection,
    batch_id: int,
    status: str
) -> None:
    sql = """
        UPDATE STG_Batch_Log
        SET status = ?
        WHERE batch_id = ?;
    """
    cur = conn.execute(sql, (status, batch_id))

def sp_close_batch(conn: sqlite3.Connection, batch_id: int) -> None:
    sql = """
        UPDATE STG_Batch_Log
        SET status = 'done'
        WHERE batch_id = ?;
    """
    cur = conn.execute(sql, batch_id)