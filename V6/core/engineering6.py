"""Geometry and surface screens. Optional measured rack, tyre and road comparisons, SI units."""
import argparse,math,csv,json,sys
from pathlib import Path
from race6 import config,Circuit,read,V
from source import write_csv
from geometry import report
from power6 import interp
from controls6 import surface,wetness
from contact6 import contact

def read_inputs(folder,file,keys):
    source=folder/file
    if not source.is_file():return []
    rows=[]
    with source.open(encoding='utf-8-sig',newline='') as f:
        for j,r in enumerate(csv.DictReader(f),2):
            try:
                vals={k:float(r[k]) for k in keys}
                if not all(map(math.isfinite,vals.values())):raise ValueError()
            except (ValueError,TypeError,KeyError) as exc:
                raise ValueError(file+' invalid measurement at row '+str(j)) from exc
            rows.append(vals)
    if len(rows)<2:raise ValueError(file+' requires at least two rows')
    return rows
def scores(values):
    return dict(n=len(values),rmse=math.sqrt(sum(x*x for x in values)/len(values)),max_abs=max(map(abs,values)))
def run(out,measured=None):
    out.mkdir(parents=True,exist_ok=True)
    c,d=config();g=c['geometry'];geom,table=report(c,d,out)
    t=Circuit();s=read(V/'settings.json')['surface']
    rack=[q['rack_mm'] for q in table]
    if not all(a<b for a,b in zip(rack,rack[1:])):raise ValueError('Rack table order')
    if not all(a['mean_deg']<b['mean_deg'] for a,b in zip(table,table[1:])):raise ValueError('Non-monotonic steering')
    symmetry=max(abs(a['FL_deg']+b['FR_deg']) for a,b in zip(table,reversed(table)))
    geom.update(max_mirror_deg=symmetry,split_at_limit_deg=table[-1]['inner_minus_outer_deg'],ideal_at_limit_deg=table[-1]['ideal_split_deg'])
    # Use the model convention. Positive slip angle is local lateral velocity towards the left.
    R=g['tire_radius_m']
    def forces(q):
        u=q['vx_mps'];a=q['alpha_deg'];k=q['slip'];load=q['Fz_N'];mu=q['grip']
        if not (u>=3 and abs(a)<60 and abs(k)<=1.5 and load>0 and 0<mu<=2):raise ValueError('Tyre operating point outside test envelope')
        return contact(d['tir'],u,math.tan(math.radians(a))*u,u*(1+k)/R,R,load,mu)
    tyres=[]
    for load in (400,750,1100):
        for grip in (1.,s['wet_grip']):
            for alpha in (-12.,-6.,0.,6.,12.):
                for j in range(-10,11):
                    pt=dict(vx_mps=18.,Fz_N=load,grip=grip,slip=j*.02,alpha_deg=alpha)
                    fx,fy,_,_,util=forces(pt)
                    if abs(util)>1.000001 or j*fx<-.00001 or fy*alpha>.00001:raise ValueError('Tyre sign or utilisation')
                    tyres.append(dict(**pt,Fx_N=fx,Fy_N=fy,util=util))
    write_csv(out/'tyres.csv',tyres)
    road=[]
    for j in range(t.N):
        dist=j*t.ds;w=t.width[j]
        road.append(dict(s_m=dist,half_width_m=w,left_mm=1e3*surface(t,dist,w,s),
                    right_mm=1e3*surface(t,dist,-w,s),mu_wet=wetness(t,dist,s,True),curvature_m_inv=t.curv[j]))
    write_csv(out/'road.csv',road)
    if max(abs(surface(t,t.L,y,s)-surface(t,0.,y,s)) for y in (-2,0,2))>1e-8:raise ValueError('Track seam')
    metrics={}
    if measured is not None:
        inputs=[('steering','rack_mm FL_deg FR_deg'),('tyres','vx_mps Fz_N grip slip alpha_deg Fx_N Fy_N'),('road','s_m offset_m z_mm')]
        for kind,keys in inputs:
            rows=read_inputs(measured,kind+'.csv',keys.split())
            if not rows:continue
            diffs={};pairs=[]
            for r in rows:
                if kind=='steering':
                    if not rack[0]<=r['rack_mm']<=rack[-1]:raise ValueError('Measured rack out of range')
                    model={k:interp(rack,[u[k] for u in table],r['rack_mm']) for k in ('FL_deg','FR_deg')}
                elif kind=='tyres':
                    fx,fy,*_=forces(r);model={'Fx_N':fx,'Fy_N':fy}
                else:
                    if not 0<=r['s_m']<=t.L:raise ValueError('Road station outside lap')
                    model={'z_mm':1e3*surface(t,r['s_m'],r['offset_m'],s)}
                for k,val in model.items():
                    diffs.setdefault(k,[]).append(r[k]-val)
                    r['model_'+k]=val;r['error_'+k]=r[k]-val
                pairs.append(r)
            write_csv(out/(kind+'_errors.csv'),pairs)
            metrics[kind]={k:scores(x) for k,x in diffs.items()}
        if not metrics:raise ValueError('No supported input files in comparison directory')
    outcome=dict(passed=bool(geom['range_covers_target'] and symmetry<1e-7),geometry=geom,tyre_points=len(tyres),track_points=t.N,
                 length_m=t.L,comparisons=metrics,source='Internal geometry and force checks. Input provenance and physical correlation require experimental evidence.')
    (out/'engineering.json').write_text(json.dumps(outcome,indent=2,allow_nan=False))
    return outcome
if __name__=='__main__':
    ap=argparse.ArgumentParser();ap.add_argument('folder',type=Path);ap.add_argument('--measured',type=Path)
    a=ap.parse_args();outcome=run(a.folder,a.measured);print(json.dumps(outcome,indent=2));sys.exit(int(not outcome['passed']))

