"""Bundle the ACTUAL run into a standalone, offline WebGL 2 viewer."""
from pathlib import Path
import json,csv,sys,base64,zlib
V=Path(__file__).resolve().parents[1];R=V.parent
def read(file):return file.read_text(encoding='utf-8-sig')
def build(folder,destination):
    text=read(V/'web/view6.tpl');meta=json.loads(read(folder/'race.json'))
    meta['pitDetails']=json.loads(read(folder/'pit.json'))
    sys.path.insert(0,str(V/'core'))
    from validate6 import write
    from export6 import export
    check=write(folder);meta['passed']=check['passed']
    meta['active']=json.loads(read(folder/'configuration.json'))['settings']
    export(folder)
    plan=[]
    with (folder/'plans.csv').open(encoding='utf-8') as f:
        for a in csv.DictReader(f):
            plan.append([float(a['time_s']),float(a['s_m']),int(a['command']),int(a['expanded']),a['status'],*[int(a['lane'+str(j)]) for j in range(7)]])
    raw=(folder/'grid.csv').read_bytes()
    assert raw.startswith(b'time_s,number,s_m,offset_m') and raw.count(b'\n')==meta['frames']*8+1
    meta['plans']=len(plan)
    for k,v in [('INFO',meta),('PLANS',plan),('TRACK',json.loads(read(V/'assets/arena.json'))),('FLEET',json.loads(read(R/'race/fleet.json')))]:
        text=text.replace('__'+k+'__',json.dumps(v,separators=(',',':'),allow_nan=False).replace('<','\\u003c'))
    text=text.replace('__RUNTIME__',read(V/'web/grid6.js'))
    for i,b in enumerate([(V/'assets/arena.deflate').read_bytes(),(R/'race/fleet.deflate').read_bytes(),zlib.compress(raw,6)]):
        text=text.replace('__B'+str(i)+'__',json.dumps(base64.b64encode(b).decode('ascii')))
    text=text.replace('</html>','<!-- FormulaLab / FS01 | MATLAB companion\n'+read(R/'source/LICENSE.md')+'-->\n</html>')
    destination.write_text(text,encoding='utf8')
    print(destination,destination.stat().st_size)
if __name__=='__main__':
    path=Path(sys.argv[1]);build(path,Path(sys.argv[2]) if len(sys.argv)>2 else path/'Grid06.html')
