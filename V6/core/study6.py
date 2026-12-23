"""Paired A* vs reactive with the same #01 profile, pit schedule and decision period."""
import sys,json,csv
from pathlib import Path
import race6 as sim
from validate6 import write,load
def combine(root,folders):
    rows=[]
    for folder in folders:
        r=load(folder/'race.json');gate=load(folder/'checks.json');q=load(folder/'configuration.json')
        a=next(a for a in r['results'] if a['no']==r['planner'])
        rows.append(dict(scenario=r['scenario'],**q['settings']['ego'],rank=1+r['results'].index(a),finish_s=a['finish_s'],
            Wh=a['net_Wh'],stops=a['stops'],changes=a['changes'],passes=a['passes'],TTC_s=a['ttc_s'],fleet_margin_m=r['min_center_margin_m'],
            min_sat_m=r['min_sat_m'],contact_samples=r['contact_samples'],fallbacks=r['fallbacks'],plans=r['plans'],passed=gate['passed']))
    with (root/'paired.csv').open('w',newline='') as f:
        w=csv.DictWriter(f,list(rows[0]));w.writeheader();w.writerows(rows)
    return rows
if __name__=='__main__':
    root=Path(sys.argv[1]);folders=[]
    for mode in ('RACE','REACTIVE','ATTACK'):
        out=root/mode;m=sim.Session(out,mode,'Numerical paired test')
        try:sim.reference(m,verbose=False)
        finally:
            if not m.dead:m.close('interrupted')
        write(out);folders.append(out)
    rows=combine(root,folders)
    if not all(r['passed'] for r in rows):raise SystemExit('Inspect failed checks in paired.csv')
