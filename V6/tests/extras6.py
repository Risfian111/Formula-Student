from pathlib import Path
import csv,sys,json,tempfile,unittest,shutil,math
V=Path(__file__).resolve().parents[1];root=V.parent
sys.path[:0]=[str(V/'core'),str(root/'lab')]
from race6 import args_for
from twin6 import normalize,process,canrows
from evidence6 import audit
from holdout6 import study
from engineering6 import run as engineering
from quality6 import compare_energy
from validate6 import load,write
class Revision(unittest.TestCase):
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory();self.out=Path(self.temp.name);self.addCleanup(self.temp.cleanup)
    def test_async(self):
        with (root/'examples/can.csv').open() as f:sample=list(csv.DictReader(f))[:15]
        seq=[dict(row,time_s=float(row['time_s'])+.001*(i%5)) for i,row in enumerate(sample)]
        split=list(canrows(seq,0.,True))
        self.assertEqual(len(split),3)
        self.assertAlmostEqual(normalize(split[0])['can_skew_ms'],4.)
        self.assertTrue(all('state' not in a for a in split))
        seq.pop(7);s=list(canrows(seq,0.,True))
        self.assertEqual([q.get('state','OK') for q in s],['OK','INCOMPLETE','OK'])
        self.assertFalse('FLSpeed' in s[1])
    def test_malformed(self):
        garbage=[dict(time_s='bad',can_id='abc'),dict(time_s=.1,can_id='511',dlc='3',data_hex='00'),dict(time_s=.09,can_id='513')]
        reasons=[q['state'] for q in canrows(garbage,0)]
        self.assertIn('MALFORMED',reasons);self.assertIn('OUT_OF_ORDER',reasons)
    def test_common_interval(self):
        vals=[dict(source_s=x,speed_kmh=36,pack_V=300,pack_A=12) for x in [0.,.1,.2,.55,.65]]
        m=compare_energy(vals,vals)
        self.assertAlmostEqual(m['common_s'],.3)
        self.assertAlmostEqual(m['input_Wh_km'],100.)
        self.assertAlmostEqual(m['delta_Wh_km'],0.)
    def test_hybrid_delay(self):
        src=V/'reference/HYBRID_PROBE'
        for name in ('race.json','configuration.json','sm_car_log.csv','commands.csv','grid.csv'):shutil.copy(src/name,self.out/name)
        self.assertTrue(audit(self.out,'hybrid')['passed'])
        p=self.out/'commands.csv';x=list(csv.reader(p.read_text().splitlines()));x[15][1]='0.8'
        with p.open('w',newline='') as f:csv.writer(f).writerows(x)
        self.assertFalse(audit(self.out,'hybrid')['passed'])
    def test_sensor_freeze_and_clock(self):
        src=V/'reference/PIPE'
        for name in ('race.json','configuration.json','controller.csv','grid.csv'):shutil.copy(src/name,self.out/name)
        self.assertEqual(audit(self.out,'feedback')['active'],48)
        trace=list(csv.reader((src/'controller.csv').read_text().splitlines()))
        file=self.out/'feedback.csv'
        with file.open('w',newline='') as f:csv.writer(f).writerows([[*r[:-1],'0'] for r in trace])
        check=audit(self.out,'feedback');self.assertFalse(check['passed']);self.assertEqual(check['active'],47)
        trace[50][0]='2'
        with file.open('w',newline='') as f:csv.writer(f).writerows(trace)
        self.assertIn('clock',audit(self.out,'feedback')['error'])
    def test_pit_data(self):
        shutil.copytree(V/'reference/PIT',self.out/'pit')
        p=self.out/'pit'/'pit.json';r=load(p);r['01']['events'][3]['t']+=.3;p.write_text(json.dumps(r))
        self.assertIn('PIT_DWELL',[e['channel'] for e in write(p.parent)['errors']])
    def test_holdout_separation(self):
        a=root/'examples/slalom.csv';b=self.out/'later.csv'
        with a.open() as f:rows=list(csv.reader(f))
        with b.open('w',newline='') as f:
            out=csv.writer(f);out.writerow(rows[0]);out.writerows([[float(r[0])+5,*r[1:]] for r in rows[1:]])
        with self.assertRaisesRegex(ValueError,'Identical signals'):study(a,b,self.out)
        with self.assertRaises(FileExistsError):study(a,root/'examples/skidpad.csv',self.out)
    def test_curves(self):
        a=engineering(self.out)
        self.assertTrue(a['passed'] and not a['comparisons'])
        fixtures=self.out/'fixtures';fixtures.mkdir()
        for k in ['steering','tyres']:
            rows=(self.out/(k+'.csv')).read_text().splitlines()
            (fixtures/(k+'.csv')).write_text('\n'.join(rows[:6]))
        (fixtures/'road.csv').write_text('s_m,offset_m,z_mm\n0,0,0\n10,2,1\n')
        b=engineering(self.out/'again',fixtures)
        self.assertAlmostEqual(b['comparisons']['road']['z_mm']['rmse'],math.sqrt(.5))
        self.assertLess(b['comparisons']['tyres']['Fx_N']['rmse'],.0001)
    def test_pairing(self):
        b,profiles=args_for('RACE');c,reverse=args_for('REACTIVE','reverse')
        self.assertEqual(profiles[::-1],reverse);self.assertEqual(b['pit'],c['pit'])
        self.assertTrue(args_for('ATTACK','wet')[0]['wet'])
        self.assertEqual(args_for('REACTIVE','cold')[0]['tyres']['start_C'],35.)
    def test_export(self):
        import export6
        src=V/'reference/PIPE';shutil.copy(src/'grid.csv',self.out/'grid.csv')
        export6.export(self.out)
        with (self.out/'Unreal.csv').open() as f:target=list(csv.DictReader(f))
        with (self.out/'grid.csv').open() as f:source=list(csv.DictReader(f))
        self.assertEqual(len(source),len(target))
        for q,r in zip(source,target):
            self.assertAlmostEqual(float(q['x_m'])*100,float(r['X_cm']),5)
            self.assertAlmostEqual(-float(q['y_m'])*100,float(r['Y_cm']),5)
            self.assertAlmostEqual(-float(q['yaw_deg']),float(r['Yaw_deg']),5)
if __name__=='__main__':unittest.main(verbosity=2)

