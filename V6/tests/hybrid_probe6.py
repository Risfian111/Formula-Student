"""Exercise the Hybrid process with an independent surrogate car, not MATLAB."""
import sys,math,subprocess,json
from pathlib import Path
V=Path(__file__).resolve().parents[1];sys.path.insert(0,str(V/'core'))
from race6 import config,sweep,CoupledCar,interp,read
from validate6 import write
def run(out):
    c,d=config();car=CoupledCar(c,d,sweep(c,d)[1]);car.tp=read(V/'settings.json')['tyres']
    car.P.tick(0,0,0,0,0);cmd=[0.]*3;car.drive=[0.]*4
    proc=subprocess.Popen([sys.executable,'-B','-u',str(V/'core/hybrid6.py'),str(out)],stdin=subprocess.PIPE,stdout=subprocess.PIPE,text=True)
    frames=0
    try:
        assert proc.stdout.readline().strip()=='READY 6 HYBRID 35 3'
        for k in range(1252):
            a=car;b=a.P
            pkt=[a.x,a.y,a.z,a.roll,a.pitch,a.yaw,*a.wheel,*[0.]*4,*a.drive,b.motor,b.volt,b.current,100*b.soc,a.u,a.v,*[0.]*8,*cmd]
            proc.stdin.write(' '.join(map(str,[k,*pkt]))+'\n');proc.stdin.flush()
            y=list(map(float,proc.stdout.readline().split()))
            assert len(y) in (4,502) and y[0]==k and all(map(math.isfinite,y))
            frames+=len(y)>4
            hand,th,br=cmd
            delta=interp(car.ar,car.ang,hand*a.g['pinion_radius_m']*1000)
            for j in range(10):a.step(.002,th,br,delta)
            cmd=y[1:4]
        assert proc.stdout.readline().strip()=='CLOSED' and proc.wait(timeout=15)==0
    finally:
        if proc.poll() is None:proc.kill()
    result=write(out)
    print('Synthetic hybrid only',len(pkt),k+1,frames,result['rows'],result['passed'],result['errors'][:3],flush=True)
    assert result['passed'] and frames>240
if __name__=='__main__':run(Path(sys.argv[1]))
