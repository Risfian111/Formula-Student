"""22 km test on the FS autocross cycle. Uses the unchanged project motor/battery tables."""
import csv,sys,json
from pathlib import Path
V=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(V.parent/'lab'))
from source import config
from geometry import sweep
from studies import endurance
def run(out,gear):
    out.mkdir(parents=True,exist_ok=True)
    if (out/'endurance.csv').exists():raise FileExistsError(out)
    c,data=config(); c['motor']['gear']=float(gear)
    result=endurance(c,data,sweep(c,data)[1],out)
    row={'gear':float(gear),'Wh_km':1000*result['net_Wh']/result['length_m'],**result}
    (out/'endurance.json').write_text(json.dumps(row,indent=2))
    if not result['completed']:raise RuntimeError('Incomplete 22 km study')
    print(row,flush=True);return row
def combine(out,rows):
    with (out/'ratios.csv').open('w',newline='') as f:
        w=csv.DictWriter(f,list(rows[0]));w.writeheader();w.writerows(rows)
if __name__=='__main__':
    out=Path(sys.argv[1]);gs=sys.argv[2:] or ['2','2.5','3','4']
    rows=[run(out/('gear'+s),s) for s in gs]
    if len(gs)>1:combine(out,rows)
