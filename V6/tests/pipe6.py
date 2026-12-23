"""Drive the actual stdin/stdout worker with a separate double-integrator plant.
No prerecorded state, driving command, Java VM or Simulink installation required.
"""
import sys,json,subprocess as sub,math
from pathlib import Path
V=Path(__file__).resolve().parents[1]
def run(out,mode,perturb=False,seconds=None):
    cfg=json.loads((V.parent/'FS01.json').read_text())['screen']
    inv=[1/cfg['total_kg'],1/cfg['total_kg'],1/cfg['inertia_kgm2'][2]]
    cmd=[sys.executable,'-B','-u',str(V/'core/race6.py'),'pipe',str(out),mode,'--source','External test plant | Python']
    if seconds:cmd.extend(['--seconds',str(seconds)])
    proc=sub.Popen(cmd,stdin=sub.PIPE,stdout=sub.PIPE,text=True,encoding='ascii')
    sense=[0.]*48;state=sense[:];k=0;dt=.02;seen=0;responded=0.
    try:
        assert proc.stdout.readline().strip()=='READY 6 48 104'
        while True:
            if perturb and k==251:
                state[1]+=.45
            proc.stdin.write(str(k)+' '+' '.join(format(x,'.17g') for x in sense)+'\n');proc.stdin.flush()
            r=[float(x) for x in proc.stdout.readline().split()]
            assert len(r) in (106,604) and int(r[0])==k and all(map(math.isfinite,r)),(k,len(r))
            if len(r)==604:
                seen+=1
                assert abs(r[106]-(k-1)*dt)<1e-8
                if perturb and k>=255:responded=max(responded,abs(r[2+4]))
            if r[1]:break
            sense=state[:]
            for i in range(8):
                for j in range(3):
                    ix=i*6+j;acc=r[2+13*i+j]*inv[j]
                    state[ix]+=state[ix+3]*dt+.5*acc*dt*dt
                    state[ix+3]+=dt*acc
            if not k%2500:print('control tick',k,flush=True)
            k+=1
        assert proc.stdout.readline().strip()=='CLOSED'
        assert proc.wait(timeout=12)==0
    finally:
        if proc.poll() is None:proc.kill()
    info=json.loads((out/'race.json').read_text())
    if perturb:
        assert info['maxSensorPredictionDifference']>.4 and responded>.008
    if mode=='RACE' and not seconds:
        assert info['all_finished'] and info['contact_samples']==0
        assert sum(d['stops'] for d in info['results'])==3
    print('PASS',mode,'steps',k+1,'frames sent',seen,'max feedback residual',info['maxSensorPredictionDifference'],'contact samples',info['contact_samples'],'observed steering',responded)
if __name__=='__main__':
    run(Path(sys.argv[1]),sys.argv[2],len(sys.argv)>3,7. if len(sys.argv)>3 else None)
