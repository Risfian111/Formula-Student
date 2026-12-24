"""Check the initial FormulaLab release files before editing. Ignore new outputs."""
from pathlib import Path
import hashlib
root=Path(__file__).resolve().parents[1]
def main():
    lines=(root/'SHA256SUMS.txt').read_text(encoding='utf8').splitlines()
    bad=0
    for row in lines:
        sha,name=row.split('  ',1)
        f=(root/name).resolve()
        if not f.is_relative_to(root) or not f.is_file() or hashlib.sha256(f.read_bytes()).hexdigest()!=sha:
            print('CHECK',name);bad+=1
    print(f'{len(lines)-bad}/{len(lines)} original files verified')
    return int(bool(bad) or not lines)
if __name__=='__main__':raise SystemExit(main())
