"""Fit a voltage-bias and R0-scale experiment on A, assess on B with no refit.
This never writes to FS01.json. Uses observed SOC and pack temperature as covariates.
"""
import csv,json,sys,math,hashlib,statistics
from pathlib import Path
from twin6 import ROOT,Observer,normalize,source

def pairs(path,no):
    model=Observer();b=model.b;prev=None;vp=0.;out=[];skip=0
    for row in source(path,'DAQ',0.,no):
        try:r=normalize(row)
        except (ValueError,KeyError,TypeError):skip+=1;continue
        if not {'soc','pack_C'}<=r.keys():raise ValueError('Requires pack_C and soc in addition to V and I')
        t=r['source_s'];i=r['pack_A'];u=r['pack_V'];z=r['soc'];temp=r['pack_C']
        dt=t-prev[0] if prev else 0.
        if prev and dt<=0:raise ValueError('Invalid source clock')
        if dt>.25:raise ValueError('Gap > 250 ms. Supply a continuous segment.')
        a=math.exp(-dt/(b['R1_ohm']*b['C1_F']))
        if prev:vp=vp*a+(1.-a)*b['R1_ohm']*(prev[1]+i)*.5
        open_v=model.lookup('vNoLoad','V0',z,temp)
        nominal_drop=i*model.lookup('rTerminal','R0',z,temp)
        out.append((t,-nominal_drop,u-open_v+vp,u));prev=(t,i)
    if len(out)<40:raise ValueError('Need at least 40 valid voltage samples per run')
    return out,skip

def study(train,test,folder,no='01'):
    folder.mkdir(parents=True,exist_ok=True)
    digest=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
    if (folder/'frozen.json').exists():raise FileExistsError('Use a fresh folder to keep the locked calibration')
    if digest(train)==digest(test):raise ValueError('A and B must be independent runs.')
    a,drop_a=pairs(train,no)
    x0=statistics.mean(q[1] for q in a);y0=statistics.mean(q[2] for q in a)
    denom=sum((x-x0)**2 for _,x,y,_ in a)
    if denom/len(a)<.0025:raise ValueError('Insufficient current excitation to identify R0')
    slope=sum((x-x0)*(y-y0) for _,x,y,_ in a)/denom
    if not 0<slope<5:raise ValueError('Check units, initial state, signal delay or model mismatch')
    bias=y0-slope*x0
    locked=dict(train=train.name,vehicle=no,sha256=digest(train),scale_R0=slope,bias_V=bias,
                samples_A=len(a),discarded_A=drop_a)
    (folder/'frozen.json').write_text(json.dumps(locked,indent=2))
    b,drop_b=pairs(test,no)
    def features(rows):
        return [(round(t-rows[0][0],7),round(x,8),round(y,8),round(u,8)) for t,x,y,u in rows]
    if features(a)==features(b):raise ValueError('Identical signals in A and B after removing the time offset.')
    if digest(train)!=locked['sha256']:raise ValueError('Training data changed during analysis')
    locked=json.loads((folder/'frozen.json').read_text())
    slope=locked['scale_R0'];bias=locked['bias_V']
    residuals=[(t,u,u-y+x,u-y+slope*x+bias,y-x,y-slope*x-bias) for t,x,y,u in b]
    with (folder/'holdout.csv').open('w',newline='') as f:
        writer=csv.writer(f);writer.writerow('time_s pack_V nominal_V fitted_V nominal_error_V fitted_error_V'.split());writer.writerows(residuals)
    rms=lambda i:math.sqrt(statistics.mean(r[i]**2 for r in residuals))
    result=dict(**locked,test=test.name,test_sha256=digest(test),samples_B=len(b),discarded_B=drop_b,
            baseline_rmse_V=rms(4),holdout_rmse_V=rms(5),improved=rms(5)<rms(4),
            scope='Uses measured pack temperature and SOC. RC state starts at zero. Demonstration only. No automatic parameter changes.')
    (folder/'holdout.json').write_text(json.dumps(result,indent=2))
    return result
if __name__=='__main__':
    import argparse
    ap=argparse.ArgumentParser()
    ap.add_argument('out',type=Path);ap.add_argument('--train',type=Path);ap.add_argument('--test',type=Path);ap.add_argument('--number',default='01')
    q=ap.parse_args()
    if bool(q.train)!=bool(q.test):ap.error('Provide both train and test')
    if not q.train:
        from telemetry import read,export
        for name,seed in [('slalom',3031),('skidpad',9043)]:
            p=q.out/name;p.mkdir(exist_ok=True,parents=True)
            export(read(ROOT/'examples'/(name+'.csv')),p,seed=seed,inject=False)
        q.train=q.out/'slalom'/'daq.csv';q.test=q.out/'skidpad'/'daq.csv'
    print(json.dumps(study(q.train,q.test,q.out,q.number.zfill(2)),indent=2))
