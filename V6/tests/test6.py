"""Self-test for a fresh V6 install. Python standard library only.
Run with python -B V6/tests/test6.py. Do not use the -O switch.
"""
from pathlib import Path
import math, csv, io, sys, itertools, json, tempfile, struct, unittest, base64, zlib
from types import SimpleNamespace as NS
V=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(V/'core'))
from race6 import Session,config,impact,wake,rubber,read,args_for,KEYS,Circuit
assert __debug__, 'assertions required'
R=V/'reference'/'RACE'
def replay():
    with (V/'Grid06.html').open(encoding='utf8') as f:
        line=next(s for s in f if s.startswith('const encoded='))
    bits=json.loads(line.split('=',1)[1].strip().rstrip(';'))
    assert base64.b64decode(bits[0])==(V/'assets/arena.deflate').read_bytes()
    assert base64.b64decode(bits[1])==(V.parent/'race/fleet.deflate').read_bytes()
    return zlib.decompress(base64.b64decode(bits[2]))
def rect(row):
    x,y=row[10:12];a=math.radians(row[13]);c=math.cos(a);s=math.sin(a)
    pts=[(x+i*c-j*s,y+i*s+j*c) for i in (-1.59,1.59) for j in (-.76,.76)]
    return NS(pts=pts,axes=[(c,s),(-s,c)],s=row[2],pit=row[31],x=x,y=y)
def gap(p,q):
    # Explicit projections of all four vertices, independent of the analytical SAT routine.
    out=-math.inf
    for u,v in p.axes+q.axes:
        a=[x*u+y*v for x,y in p.pts];b=[x*u+y*v for x,y in q.pts]
        out=max(out,min(a)-max(b),min(b)-max(a))
    return out
def trajectory(source,meta,pits):
    t=Circuit()
    reader=csv.reader(io.StringIO(source.decode('utf-8')))
    assert next(reader)==KEYS and len(KEYS)==81
    ids=[p['no'] for p in meta['drivers']]
    finish={};last={};n=0;edge=sep=math.inf;top=0;air=0;rear=0;hot=0;time=-1
    while True:
        block=list(itertools.islice(reader,8))
        if not block:break
        assert [r[1] for r in block]==ids
        cars=[];stamp=float(block[0][0])
        assert time<stamp and (n==0 or stamp-time<=meta['sample_s']+.00001)
        for data in block:
            r=list(map(float,data));num=data[1]
            assert len(r)==81 and all(map(math.isfinite,r)) and r[0]==stamp
            assert r[20]>0 and 0<r[22]<=1 and r[17]*r[18]==0
            assert r[55]==0 and r[56]==r[57]
            assert all(0<=x<=1 for x in r[46:50])
            assert .57<=r[54]<=1.03 and r[33]>=0 and r[34]>=0
            if r[31] in (2,3,4):top=max(top,abs(r[16]))
            hot=max(hot,max(r[42:46]));air=max(air,r[33]);rear=max(rear,r[56])
            if num not in finish and r[2]>=t.L*meta['laps']:
                old=last[num];finish[num]=time+(stamp-time)*(t.L*meta['laps']-old)/(r[2]-old)
            last[num]=r[2];p=rect(r);cars.append(p)
            for x,y in p.pts:
                s,a=t.locate(x,y,p.s)
                d=(s+.5*t.L)%t.L-.5*t.L
                hi=t.width[t.idx(s)];lo=-hi
                if p.pit and -212<d<228:
                    hi=16.
                    if -103<d<130:lo=10.1
                edge=min(edge,hi-a,a-lo)
        for p,q in itertools.combinations(cars,2):
            if math.hypot(p.x-q.x,p.y-q.y)<18:sep=min(sep,gap(p,q))
        n+=1;time=stamp
    print('%s | %d rows, %d times, min corner margin %.4f m, min SAT %.4f m, pit speed %.4f km/h, max drag cut %.3f%%, max tyre %.3f C'%(meta['scenario'],n*8,n,edge,sep,top,air,hot),flush=True)
    assert n==meta['frames'] and time==meta['duration_s']
    assert sep>0 and edge>0 and top<=39.6 and air>0 and rear>2 and hot>52
    assert meta['contact_samples']==0 and meta['min_sat_m']>0
    if meta['scenario']=='RACE':
        assert sorted(finish,key=finish.get)==[r['no'] for r in meta['results']]
        assert len(finish)==8 and meta['all_finished']
        for r in meta['results']:
            assert abs(r['finish_s']-finish[r['no']])<.012
    for num,p in pits.items():
        if not p['events']:continue
        ev=p['events']
        assert [e['event'] for e in ev]==['ENTRY','LANE','BOX','RELEASE','EXIT','TRACK']
        assert abs(ev[3]['t']-ev[2]['t']-3.5)<1e-5
        assert abs(ev[2]['speed'])<.13 and ev[3]['wear']==0
class Tests(unittest.TestCase):
    def test_template_and_drivers(self):
        c,d=config();q=read(R/'configuration.json')
        s,p=args_for('RACE')
        self.assertEqual((s,p,c),(q['settings'],q['drivers'],q['fs01']))
        self.assertTrue(all(k==230 for k in d['Battery.AhTable.Ah']))
        self.assertEqual(c['drive'],'RWD_1M_OPEN')
        for key in ('no','style','attack','base'):self.assertEqual(len(set(a[key] for a in p)),8)
        self.assertEqual([a['no'] for a in p if a.get('planner')=='astar'],['01'])
    def test_contact(self):
        def body(x,y,u):return NS(half_length=1.59,half_width=.76,x=x,y=y,yaw=0.,u=u,v=0.,impact=(0,0,0))
        conf=read(V/'settings.json')['contact']
        a=body(0,0,18);b=body(3.08,.45,16)
        self.assertLess(impact(a,b,conf),0)
        self.assertTrue(a.impact[0]<0 and b.impact[0]>0)
        for i in range(2):self.assertAlmostEqual(a.impact[i]+b.impact[i],0)
        self.assertAlmostEqual(a.impact[2]+b.impact[2]+b.x*b.impact[1]-b.y*b.impact[0],0)
        c=body(15,0,0);self.assertGreater(impact(a,c,conf),0);self.assertEqual(c.impact,(0,0,0))
    def test_aero_and_rubber(self):
        cfg=read(V/'settings.json')
        a=NS(car=NS(u=20),lat=0.,inpit=False);b=NS(car=NS(u=20),lat=0.,inpit=False)
        wake(a,[(9,b)],cfg['wake']);self.assertTrue(0<a.car.airload<a.car.airdrag<1)
        b.inpit=True;wake(a,[(9,b)],cfg['wake']);self.assertEqual(a.car.airdrag,1)
        b=NS(tp=cfg['tyres'],temps=[78.,29.,115.,78.],wear=[0.,0.,0.,.9])
        g=rubber(b);self.assertTrue(all(v<g[0] for v in g[1:]))
    def test_pit_triggers_and_braking(self):
        with tempfile.TemporaryDirectory() as tmp:
            sess=Session(Path(tmp),'RACE','Unit tests')
            try:
                a,b,c,d=sess.cars[:4]
                a.s=b.s=sess.t.L-221
                a.car.wear[2]=.87;b.car.temps[0]=115
                a.strategy(100);b.strategy(100)
                self.assertEqual((a.reasons,b.reasons),(['wear'],['heat']))
                c.car.u=20;d.car.u=5;c.lat=d.lat=0.;c.drive4(6.,[(6.1,d)])
                self.assertTrue(c.avoid and c.control[0]==0 and c.control[1]>=.46)
            finally:sess.close()
    def test_assets(self):
        path=V/'assets/cad';manifest=read(path/'manifest.json')
        self.assertEqual(len(manifest),32)
        for k in manifest:
            data=(path/k['file']).read_bytes()
            faces=struct.unpack_from('<I',data,80)[0]
            self.assertTrue(faces and len(data)==84+50*faces)
    def test_plans(self):
        info=read(R/'race.json')
        with (R/'plans.csv').open() as f:rows=list(csv.DictReader(f))
        self.assertEqual(len(rows),info['audit_dijkstra']);self.assertEqual(len(rows),info['plans'])
        self.assertEqual(sum(r['status']=='follow' for r in rows),info['fallbacks'])
        self.assertGreaterEqual(sum(r['from_lane']!=r['command'] for r in rows),2)
        self.assertEqual(sum(r['stops'] for r in info['results']),3)
    def test_telemetry(self):
        trajectory(replay(),read(R/'race.json'),read(R/'pit.json'))
    def test_dijkstra(self):
        from path6 import search
        for obstacles in [[],[(17,0.,13,0.,1.5)],[(0.,0.,20,0.,1.)]]:
            args=(1,[27,24,21,16,20,25],obstacles,[0,.01,.025,0,-.03,0],29)
            a=search(*args);b=search(*args,False)
            self.assertEqual(bool(a[0]),bool(b[0]))
            if a[0]:self.assertAlmostEqual(a[1],b[1])
    def test_surface(self):
        from controls6 import surface,wetness
        g=read(V/'settings.json')['surface'];t=Circuit();j=max(range(t.N),key=lambda i:abs(t.curv[i]))
        s=j*t.ds;y=-t.width[j]-.57
        diff=surface(t,s,y,g)-surface(t,s,y,{**g,'kerb_mm':0})
        self.assertGreater(diff,.033);self.assertEqual(surface(t,s,y,g,True),0)
        self.assertAlmostEqual(wetness(t,1500,g,True),.78);self.assertEqual(wetness(t,1500,g,False),1.)
    def test_alignment(self):
        from twin6 import process,normalize,Observer
        ex=V.parent/'examples'
        for mode in ('DAQ','CAN'):
            with tempfile.TemporaryDirectory() as folder:
                r=process(ex/(mode.lower()+'.csv'),Path(folder),ex/'skidpad.csv',40.,mode)
                self.assertEqual((r['valid'],r['frames'],r['delay_ms']),(1684,1701,40.))
                self.assertLess(r['metrics']['yaw_rate_dps']['aligned_rmse'],.13)
                self.assertGreater(r['metrics']['yaw_rate_dps']['raw_rmse'],.97)
                self.assertTrue(0<r['soc_end']<1 and r['excluded_s']>.3)
        obs=Observer();row=dict(time_s=0.,pack_A=12,pack_V=283,soc=.8)
        obs.step(normalize(row))
        with self.assertRaises(ValueError):obs.step(normalize(row))
        with self.assertRaises(ValueError):normalize(dict(row,soc=80))
        with self.assertRaises(ValueError):normalize(dict(row,source_s=-.3))
        with self.assertRaises(ValueError):normalize(dict(row,pack_A=float('nan')))
        self.assertFalse(obs.step(normalize(dict(row,time_s=1,pack_V=600)))['ekf_update'])
    def test_reference(self):
        for mode in ('START','RACE','PIT','WET','ATTACK','REACTIVE','PIPE','HYBRID_PROBE'):
            a=read(V/'reference'/mode/'checks.json')
            self.assertTrue(a['passed'],mode)
        for mode in ('TORQUE_FAULT','INJECTION'):
            self.assertFalse(read(V/'reference'/mode/'checks.json')['passed'])
    def test_holdout(self):
        from holdout6 import study
        with tempfile.TemporaryDirectory() as d:
            p=V.parent/'examples/slalom.csv'
            with self.assertRaises(ValueError):study(p,p,Path(d))
            r=study(p,V.parent/'examples/skidpad.csv',Path(d))
            self.assertTrue(.7<r['scale_R0']<1.3 and r['samples_B']>500)
    def test_load(self):
        for mode in ('START','RACE','WET','PIT'):
            m=read(V/'reference'/mode/'race.json')
            for d in m['results']:
                self.assertGreater(d['peaks']['min_contact_N'],0.)
                self.assertTrue(all(w['count']==0 for w in d['wheel_unload'].values()))
    def test_all_original_values(self):
        _,data=config();items=read(V.parent/'source/template_tables.json')
        def flat(a):
            if type(a)==list:return [n for v in a for n in flat(v)]
            return [a]
        self.assertEqual(len(items),19);total=0
        for item in items:
            v=flat(item['value']);self.assertEqual(v,flat(data[item['path']]));total+=len(v)
        self.assertEqual(total,490)
from regression6 import Tests as Regression
if __name__=='__main__':unittest.main(verbosity=2)
