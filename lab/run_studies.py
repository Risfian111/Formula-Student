from pathlib import Path
import json
import geometry,events,studies,telemetry,dashboard,clearance
from source import config,read_preset,write_csv
def save(out,name,j):
    (out/name).write_text(json.dumps(j,indent=2,allow_nan=False)+'\n',encoding='utf8')
def run(out,do_endurance=True):
    out.mkdir(exist_ok=True,parents=True)
    c,d=config()
    old=read_preset();base=out/'original_geometry';base.mkdir(exist_ok=True)
    g0,_=geometry.report(c,old,base)
    g,a=geometry.report(c,d,out)
    save(out,'comparison.json',{'template':g0,'FS01':g})
    gaps={'template':clearance.check(c,old,base,False),'FS01':clearance.check(c,d,out)}
    save(out,'clearance.json',gaps)
    table={}
    for name in events.EVENTS:
        report,rows=events.simulate(c,d,a,name)
        table[name]=report
        write_csv(out/(name+'.csv'),rows)
        print(name,round(report['seconds'],3),report['screen_ok'],flush=True)
    save(out,'events.json',table)
    comparison=studies.convergence(c,d,a,table,out)
    print('Convergence',[(x['case'],x['passed']) for x in comparison],flush=True)
    studies.sweeps(c,d,a,out)
    if do_endurance:
        end=studies.endurance(c,d,a,out)
        save(out,'endurance.json',end)
        print('Endurance',end,flush=True)
    telemetry.export(telemetry.read(out/'skidpad.csv'),out,c['screen']['sensor_seed'],inject=True)
    dashboard.render(out)
    ok=gaps['FS01']['worst_stl']['tire_STL_lower_mm']>0 and gaps['FS01']['worst_link']['link_gap_proxy_mm']>0
    ok=ok and g['range_covers_target'] and (not do_endurance or end['completed'])
    return ok and all(x['passed'] for x in comparison) and all(x['screen_ok'] for x in table.values())
if __name__=='__main__':
    import sys
    sys.exit(0 if run(Path(sys.argv[1])) else 1)
