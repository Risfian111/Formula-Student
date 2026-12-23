"""Bundle a validated grid export as a local single-file race viewer."""
from pathlib import Path
import csv,json,zlib,base64,sys,math
R=Path(__file__).resolve().parents[1]
def build(run,path):
    X=R/'race'
    t=(R/'tools/grid.tpl').read_text(encoding='utf8')
    meta=json.loads((run/'race.json').read_text())
    plans=[]
    with (run/'plans.csv').open() as f:
        for p in csv.DictReader(f):
            plans.append([float(p['time_s']),float(p['s_m']),int(p['command']),int(p['expanded']),p['status'],*[int(p['lane'+str(i)]) for i in range(sum(k.startswith('lane') for k in p))]])
    raw=(run/'grid.csv').read_bytes()
    for k,v in [('INFO',meta),('PLANS',plans),('TRACK',json.loads((X/'arena.json').read_text())),('FLEET',json.loads((X/'fleet.json').read_text()))]:
        t=t.replace('__'+k+'__',json.dumps(v,separators=(',',':')).replace('<','\\u003c'))
    t=t.replace('__RUNTIME__',(R/'tools/grid.js').read_text(encoding='utf8'))
    for i,b in enumerate([(X/'arena.deflate').read_bytes(),(X/'fleet.deflate').read_bytes(),zlib.compress(raw,7)]):
        t=t.replace('__B'+str(i)+'__',json.dumps(base64.b64encode(b).decode()))
    t=t.replace('</html>','<!-- FormulaLab FS01 / MATLAB and Simscape companion.\n'+(R/'source/LICENSE.md').read_text()+'-->\n</html>')
    path.write_text(t,encoding='utf8')
    print(path,path.stat().st_size)
if __name__=='__main__':
    p=Path(sys.argv[1]) if len(sys.argv)>1 else R/'race/grid'
    build(p,p.parent/'Grid08.html' if len(sys.argv)==1 else p/'Grid08.html')
