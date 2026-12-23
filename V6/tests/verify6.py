"""Verify V6 release files and the original V3 dependencies used by V6. Additional files are allowed."""
from pathlib import Path
import hashlib
V=Path(__file__).resolve().parents[1];root=V.parent
rows=(V/'SHA256SUMS.txt').read_text(encoding='utf8').splitlines()
bad=[]
for row in rows:
    sha,name=row.split('  ',1);f=(root/name).resolve()
    if not f.is_relative_to(root) or not f.is_file() or hashlib.sha256(f.read_bytes()).hexdigest()!=sha:
        bad.append(name)
for name in bad: print('CHECK',name)
print(f'{len(rows)-len(bad)}/{len(rows)} V6 files and dependencies verified')
raise SystemExit(int(bool(bad) or not rows))
