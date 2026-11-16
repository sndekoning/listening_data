import json
import sys
from typing import Any, Generator

from db.connection import get_db
from pathlib import Path
import db.procs.batches as sp_batches
import db.procs.staging as sp_staging

DATA_DIR = Path(__file__).resolve().parents[1] / "data" / "raws" / "Spotify"

ACCOUNT_JSON = ["Marquee"]

def _get_latest_data_dir(category: str) -> Path:
    directory = sorted(DATA_DIR.glob(f"*{category}*"))
    if not directory:
        raise FileNotFoundError(f"No data directory for {category} in {DATA_DIR}")
    return directory[-1]

def parse_raw_json(category: str, file: str) -> Generator[str]:
    path = _get_latest_data_dir(category) / f"{file}.json"
    with path.open(encoding="utf-8") as f:
        data = json.load(f)

    if isinstance(data, dict):
        records = data.get(list(data.keys())[0], []) # TODO: JSON file specific logic
    elif isinstance(data, list):
        records = data # TODO: JSON file specific logic
    else:
        raise TypeError(f"{path.name}: Unexpected JSON root-type"
                        f" {type(data).__name__}")

    for entry in records:
        if isinstance(entry, dict):
            # TODO: extracted columns — adapt per file format
            yield json.dumps(entry, ensure_ascii=False)
            continue
        raise TypeError(f"{path.name}: non-object record in array")

def run() -> None:
    category = "Streaming"
    print(list(_get_latest_data_dir(category).glob("*.json")))
    #print(DATA_DIR)
    # with get_db() as conn:
    #     batch_id = sp_batches.sp_open_batch(conn)
    #     try:
    #         for file in ACCOUNT_JSON:
    #             sp_batches.sp_open_batch_step(conn, batch_id, file, file)
    #             records = parse_raw_json("Account", file)
    #             for record in records:
    #                 sp_staging.sp_insert_account_marquee(conn, record, 'test', batch_id)
    #     except Exception as exc:
    #         with get_db() as err_conn:
    #             sp_batches.sp_close_batch(err_conn, batch_id, f"failed: {exc!r:.200}")
    #         raise

if __name__ == "__main__":
    run()