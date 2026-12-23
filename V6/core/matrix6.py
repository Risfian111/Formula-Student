"""Paired design. All three policies see identical grid, drivers, pit boxes and rules in a condition."""
from pathlib import Path
import argparse, csv, json, sys
from race6 import Session, reference, CONDITIONS
from validate6 import write, load
MODES=('RACE','REACTIVE','ATTACK')
def case(root,cond,mode):
    directory=root/cond/mode
    sim=Session(directory,mode,'Numerical / factorial study',condition=cond)
    try: reference(sim,verbose=False)
    finally:
        if not sim.dead:sim.close('interrupted')
    gate=write(directory)
    print(cond,mode,gate['passed'],gate['errors'][:2],flush=True)
    return gate['passed']
def collect(root):
    out=[];delta=[]
    for cond in CONDITIONS:
        common=None;reference_row=None
        for mode in MODES:
            folder=root/cond/mode
            gate=write(folder)
            cfg=load(folder/'configuration.json');r=load(folder/'race.json')
            opts=cfg['settings'];ego=opts.pop('ego')
            if opts['condition']!=cond or r['scenario']!=mode or (ego['policy'],ego['mpc'])!=('reactive' if mode=='REACTIVE' else 'astar',mode!='ATTACK'):
                raise ValueError('Mismatched conditions: '+str(folder))
            signature=(cfg,ego['sample_s'])
            if common is None:common=signature
            if signature!=common:raise ValueError('Not paired: '+str(folder))
            a=next(k for k in r['results'] if k['no']==r['planner'])
            rec=dict(condition=cond,mode=mode,planner=r['planner'],grid=[p['no'] for p in cfg['drivers']].index(r['planner'])+1,
                      wet=opts['wet'],tyre_C=opts['tyres']['start_C'],laps=opts['laps'],rank=1+r['results'].index(a),
                      finish_s=a['finish_s'],Wh=a['net_Wh'],Wh_km=a['net_Wh']*1000/(r['length_m']*opts['laps']),
                      track_passes=a['track_passes'],pit_passes=a['pit_passes'],TTC_s=a['ttc_s'],contacts=r['contact_samples'],
                      sat_m=r['min_sat_m'],track_margin_m=r['min_center_margin_m'],stops=a['stops'],plans=r['plans'],
                      audited=r['audit_dijkstra'],fallbacks=r['fallbacks'],p95_ms=r['timing']['p95_ms'],wall_s=r['timing']['wall_s'],passed=gate['passed'])
            if mode=='RACE':reference_row=rec
            elif reference_row['passed'] and rec['passed']:
                delta.append(dict(condition=cond,baseline='RACE',alternative=mode,
                    alternative_minus_baseline_s=rec['finish_s']-reference_row['finish_s'],
                    alternative_minus_baseline_Wh=rec['Wh']-reference_row['Wh']))
            out.append(rec)
    for key,rows in [('matrix',out),('deltas',delta)]:
        if rows:
            with (root/(key+'.csv')).open('w',newline='',encoding='utf-8') as f:
                w=csv.DictWriter(f,list(rows[0]));w.writeheader();w.writerows(rows)
    if all(q['passed'] for q in out):
        dashboard(root)
        return True
    return False

def dashboard(root):
    text=(root/'matrix.csv').read_text(encoding='utf-8')
    rows=[]
    for row in csv.DictReader(text.splitlines()):
        row={k:(v if k in ('condition','mode','planner') else v=='True' if k in ('passed','wet') else float(v) if v else None) for k,v in row.items()}
        rows.append(row)
    if len(rows)!=12 or not all(r['passed'] for r in rows):raise ValueError('Need 12 accepted runs')
    tpl=(Path(__file__).resolve().parents[1]/'web'/'study.tpl').read_text(encoding='utf-8')
    raw=tpl.replace('__MATRIX__',json.dumps(rows,allow_nan=False)).replace('__CSV__',json.dumps(text))
    (root/'Study.html').write_text(raw,encoding='utf-8')
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('folder',type=Path);p.add_argument('--case',nargs=2);p.add_argument('--collect',action='store_true')
    a=p.parse_args()
    if a.case:
        if a.case[0] not in CONDITIONS or a.case[1] not in MODES:p.error('Invalid condition or policy')
        ok=case(a.folder,*a.case)
    else:
        if not a.collect:
            for c in CONDITIONS:
                for m in MODES:case(a.folder,c,m)
        ok=collect(a.folder)
    sys.exit(0 if ok else 1)
