import json

from db.connection import get_db
from pathlib import Path
import db.procs.batches as b

DATA_DIR = Path(__file__).parent / 'data/raws/Spotify'

ACCOUNT_JSON = ["Marquee"]

def _get_latest_data_dir(category: str) -> Path:
    directory = DATA_DIR.glob(f'*{category}*')
    return sorted(directory)[-1]

def parse_raw_json_account(file) -> str:
    with open(_get_latest_data_dir('Account') / f'{file}.json', 'r') as f:
        data = json.load(f)
    return data


def run() -> None:
    with get_db() as conn:
        batch_id = b.sp_open_batch(conn)
        try:
            for file in ACCOUNT_JSON:
                parse_raw_json_account(file)