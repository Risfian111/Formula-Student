"""Read-only consistency checks for the twelve full-length FS01 V6 recordings."""
import csv
import itertools
import json
import math
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / 'Telemetry'
sys.path.insert(0, str(ROOT / 'V6/core'))
from validate6 import validate


def require(ok, message):
    if not ok:
        raise ValueError(message)


def main():
    expected = set(itertools.product(('base', 'wet', 'cold', 'reverse'),
                                     ('RACE', 'ATTACK', 'REACTIVE')))
    with (DATA / 'matrix.csv').open(encoding='utf-8-sig', newline='') as stream:
        rows = list(csv.DictReader(stream))
    require(len(rows) == len(expected), 'Incomplete study matrix')
    total = 0
    for item in rows:
        key = item['condition'], item['mode']
        require(key in expected, f'Unexpected or repeated session {key}')
        expected.remove(key)
        folder = DATA.joinpath(*key)
        meta = json.loads((folder/'race.json').read_text(encoding='utf-8'))
        recording = json.loads((folder/'checks.json').read_text(encoding='utf-8'))
        require(key == (meta['condition'], meta['scenario']), f'Misplaced run {key}')
        fresh = validate(folder)
        require(fresh['passed'] and recording['passed'] and item['passed'] == 'True',
                f'Run failed {key} {fresh["errors"][:2]}')
        require(fresh['rows'] == recording['rows'] == 8 * meta['frames'],
                f'Frame count mismatch {key}')
        require(len(meta['results']) == 8 and len({d['no'] for d in meta['results']}) == 8,
                f'Invalid classification {key}')
        rank = int(item['rank'])
        require(1 <= rank <= 8, f'Invalid rank {key}')
        car = meta['results'][rank - 1]
        require(car['no'] == item['planner'] == '01', f'Rank mismatch {key}')
        for name, source in (('finish_s', 'finish_s'), ('Wh', 'net_Wh')):
            require(math.isclose(car[source], float(item[name]), abs_tol=1e-6),
                    f'{name} mismatch {key}')
        require(int(item['audited']) == meta['audit_dijkstra'] == meta['plans'],
                f'Planner audit mismatch {key}')
        total += fresh['rows']
        print(f"{folder.relative_to(DATA)}  {fresh['rows']:,} rows  OK", flush=True)
    require(not expected and total == 507240, 'Unexpected total number of rows')
    print(f'Validated {len(rows)} sessions, {total:,} rows')


if __name__ == '__main__':
    main()
