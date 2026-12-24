"""Recheck trajectories independently of the UI. Uses only Python 3.10+ standard library."""
from pathlib import Path
import sys,csv,math,json,unittest,random,struct,itertools,zipfile,hashlib
from types import SimpleNamespace as NS
R=Path(__file__).resolve().parents[1];P=R/'race/grid'
sys.path.insert(0,str(R/'lab'))
from race_astar import search,HORIZON,LANES,STEP
from circuit import Circuit
from grid import delta
meta=json.loads((P/'race.json').read_text());drivers=meta['drivers']
def read(file):
    with (P/file).open() as f:return list(csv.DictReader(f))
def rectangle(r):
    x,y=float(r['x_m']),float(r['y_m']);z=math.radians(float(r['yaw_deg']))
    a,b=math.cos(z),math.sin(z)
    pts=[(x+i*a-j*b,y+i*b+j*a) for i in (-2.75,2.75) for j in (-1.05,1.05)]
    return NS(pts=pts,axes=[(a,b),(-b,a)],s=float(r['s_m']),no=r['number'])
def separation(r,q):
    def interval(o):
        p=[x*a+y*b for x,y in o.pts];return min(p),max(p)
    sep=-1e10
    for a,b in r.axes+q.axes:
        lo,hi=interval(r);l,h=interval(q)
        sep=max(sep,lo-h,l-hi)
    return sep
class Grid(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.curve=Circuit();cls.pts=read('grid.csv');cls.plans=read('plans.csv')
        cls.frames=list(zip(*[iter(cls.pts)]*len(drivers)))
    def test_configuration(self):
        self.assertEqual(len(set(q['no'] for q in drivers)),8)
        for key in ['style','base','attack']:self.assertEqual(len(set(q[key] for q in drivers)),8)
        self.assertEqual(drivers,json.loads((R/'race/drivers.json').read_text()))
        self.assertEqual([q['no'] for q in drivers if q.get('planner')=='astar'],['01'])
        self.assertEqual(meta['points'],self.curve.N)
        self.assertEqual(meta['length_m'],self.curve.L)
        self.assertEqual(meta['step_m'],STEP)
        self.assertEqual(len(self.pts),8*len(self.frames))
    def test_telemetry_and_crossings(self):
        finish={};prev={}
        for i,fr in enumerate(self.frames):
            for driver,r in zip(drivers,fr):
                self.assertEqual(r['number'],driver['no'])
                now=float(r['time_s']);self.assertAlmostEqual(now,.04*(i+1))
                self.assertTrue(all(math.isfinite(float(x)) for x in r.values()))
                self.assertTrue(0<float(r['soc'])<1 and float(r['pack_V'])>0)
                self.assertEqual(float(r['throttle'])*float(r['brake']),0)
                n=r['number'];s=float(r['s_m'])
                if s>=self.curve.L and n not in finish:
                    finish[n]=now-.04+.04*(self.curve.L-prev[n])/(s-prev[n])
                prev[n]=s
        self.assertEqual(len(finish),len(drivers))
        self.assertEqual(sorted(finish,key=finish.get),[r['no'] for r in meta['results']])
        for a in meta['results']:
            self.assertAlmostEqual(finish[a['no']],a['finish_s'],delta=.005)
            self.assertEqual(a['front_Nm'],0)
            self.assertEqual(a['rear_error_Nm'],0)
    def test_rectangles(self):
        t=self.curve;minEdge=minGap=1e8
        for frame in self.frames:
            cars=[rectangle(r) for r in frame]
            for r in cars:
                for x,y in r.pts:
                    s,y0=t.locate(x,y,r.s)
                    minEdge=min(minEdge,t.width[t.idx(s)]-abs(y0))
            for r,q in itertools.combinations(cars,2):
                # A world-coordinate broad phase is independent of progress order.
                if math.dist(r.pts[0],q.pts[0])<15:minGap=min(minGap,separation(r,q))
        print('25 Hz independent rectangle checks | minimum corner to track edge %.4f m | minimum positive SAT separation %.4f m'%(minEdge,minGap))
        self.assertGreater(minEdge,.25);self.assertGreater(minGap,.1)
        self.assertEqual(meta['contact_samples'],0)
        self.assertGreater(meta['min_sat_m'],.1)
    def test_astar_blocking_and_alternatives(self):
        v=[20.]*HORIZON;curv=[0.]*HORIZON
        def route(T):return search(1,v,T,curv,28)[0]
        self.assertEqual(route([]),(1,)*(1+HORIZON))
        obstacle=(STEP,0.,0.,0.,0.)
        self.assertNotEqual(route([obstacle])[1],1)
        self.assertEqual(route([obstacle,(STEP,-3.65,0.,-3.65,0.)])[1],2)
        self.assertFalse(route([(STEP,l,0.,l,0.) for l in LANES]))
    def test_astar_objective(self):
        rng=random.Random(23)
        for i in range(200):
            v=[rng.uniform(8,27) for _ in range(HORIZON)]
            curv=[rng.uniform(-.04,.04) for _ in v];k=rng.randrange(3)
            T=[(rng.uniform(-50,135),rng.choice(LANES),rng.uniform(8,27),rng.choice(LANES),1.8) for _ in range(i%8)]
            a,b,n=search(k,v,T,curv,29);x,y,m=search(k,v,T,curv,29,False)
            self.assertEqual(bool(a),bool(x))
            if a:self.assertAlmostEqual(b,y,places=8)
    def test_planner_controls_driving(self):
        self.assertEqual(meta['audit_dijkstra'],len(self.plans));self.assertEqual(meta['plans'],len(self.plans))
        self.assertEqual(sum(p['status']=='follow' for p in self.plans),meta['fallbacks'])
        ai=next(i for i,q in enumerate(drivers) if q['no']==meta['planner'])
        events=[p for p in self.plans if p['from_lane']!=p['command']]
        for p in events:
            self.assertEqual(p['status'],'path')
            self.assertEqual(p['lane1'],p['command'])
            j=int(round(float(p['time_s'])/.04))
            first=self.frames[j][ai]
            self.assertEqual(first['target'],p['command'])
            late=next(f[ai] for f in self.frames[j:] if float(f[ai]['s_m'])>float(p['s_m'])+STEP)
            self.assertLess(abs(float(late['offset_m'])-LANES[int(p['command'])]),1.1)
        self.assertGreater(len(events),0)
        print('Verified %d A* commands reaching the chosen corridor. A* %d nodes / Dijkstra %d nodes over %d planning decisions.'%(len(events),sum(int(p['expanded']) for p in self.plans),meta['audit_expanded'],len(self.plans)))
    def test_explorer_and_assets(self):
        parts=list((R/'source/GP/GridScenery').glob('*.stl'))
        self.assertEqual(len(parts),17)
        for f in parts:
            b=f.read_bytes();self.assertGreater(len(b),84)
            self.assertEqual(len(b),84+50*struct.unpack_from('<I',b,80)[0])
            for row in struct.iter_unpack('<12fH',memoryview(b)[84:]):
                if not all(map(math.isfinite,row)):self.fail(f.name)
        arena=json.loads((R/'race/arena.json').read_text())
        self.assertEqual(arena['samples'],self.curve.N)
        self.assertEqual(arena['counts']['boards'],36)
        self.assertEqual(arena['counts']['garages'],30)
        self.assertTrue((R/'race/Circuit.mat').stat().st_size>1e6)
        self.assertEqual(hashlib.sha256((R/'source/FS_R2025b.zip').read_bytes()).hexdigest(),'398dd84b1357ce109df4d6099e644adf272c1d401e6de9a2b41acbbfddeb0ffd')
        self.assertNotIn('fetch(',(R/'race/Grid08.html').read_text(encoding='utf8'))
if __name__=='__main__':unittest.main(verbosity=2)
