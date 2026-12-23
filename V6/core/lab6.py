"""End-to-end local smoke test without model licences. Never claims a Simulink pass."""
from pathlib import Path
import json,sys,subprocess,tempfile,traceback
from race6 import V,ROOT
from validate6 import load
def lab(folder):
    folder.mkdir(parents=True,exist_ok=True)
    jobs=[
      ('ENGINEERING','core/engineering6.py',['ENGINEERING']),
      ('DAQ','core/twin6.py',[ROOT/'examples/daq.csv','DAQ','--reference',ROOT/'examples/skidpad.csv']),
      ('CAN','core/twin6.py',[ROOT/'examples/can.csv','CAN','--delay','40','--mode','CAN','--reference',ROOT/'examples/skidpad.csv']),
      ('HOLDOUT','core/holdout6.py',['HOLDOUT']),
      ('LOOP','tests/pipe6.py',['LOOP','START']),
      ('OFFSET','tests/pipe6.py',['OFFSET','START','perturb']),
      ('TORQUE','tests/regression6.py',['TORQUE']),
      ('HYBRID','tests/hybrid_probe6.py',['HYBRID'])]
    report=dict(passed=False,stages={},scope='Offline numerical tests. No MATLAB, actual vehicle or Unreal validation.')
    for name,script,args in jobs:
        if (folder/name).exists():raise FileExistsError('Choose a fresh lab directory')
        stage=dict(passed=False)
        try:
            args=list(args);args[args.index(name)]=folder/name;args=list(map(str,args))
            with (folder/(name+'.log')).open('x',encoding='utf-8') as out:
                subprocess.run([sys.executable,'-B',str(V/script),*args],stdout=out,stderr=subprocess.STDOUT,check=True)
            if name in ('LOOP','OFFSET','TORQUE','HYBRID'):
                q=load(folder/name/'checks.json');tags=[e['channel'] for e in q['errors']]
                stage.update(rows=q['rows'],run_accepted=q['passed'],diagnostics=tags)
                if name=='OFFSET':ok=not q['passed'] and tags==['y_m']
                elif name=='TORQUE':ok=not q['passed'] and set(tags)=={'FRONT_DRIVE','REAR_DIFFERENCE'}
                else:ok=q['passed'] and q['evidence']['passed'] and q['evidence']['samples']==1252
            elif name in ('DAQ','CAN'):
                r=load(folder/name/'twin.json');stage['valid']=r['valid'];stage['delay_ms']=r['delay_ms']
                ok=r['valid']==1684 and r['quality']['gaps_over_250ms']==1 and r['metrics']['yaw_rate_dps']['aligned_rmse']<.13
            elif name=='HOLDOUT':
                r=load(folder/name/'holdout.json');ok=r['samples_B']>500 and r['sha256']!=r['test_sha256']
                stage['fit_improves_B']=r['improved']
            else:ok=load(folder/name/'engineering.json')['passed']
            stage['passed']=ok
        except Exception as exc:
            stage['error']=str(exc)
        report['stages'][name]=stage
        report['passed']=len(report['stages'])==len(jobs) and all(x['passed'] for x in report['stages'].values())
        (folder/'lab.json').write_text(json.dumps(report,indent=2))
        print(name,stage,flush=True)
    return report
if __name__=='__main__':
    raise SystemExit(int(not lab(Path(sys.argv[1]).resolve())['passed']))

