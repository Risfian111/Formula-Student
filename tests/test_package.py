import sys,csv,math,unittest,zipfile,struct,tempfile,io,json,hashlib
from pathlib import Path
from xml.etree import ElementTree as ET
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'lab'))
from source import ROOT,config,read_preset,write_csv
from dynamics import Car,contact
from power import Drive,grid
from events import simulate
from geometry import sweep
from aero import generate
from telemetry import correlate,read
class Release(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.c,cls.d=config();cls.angles=sweep(cls.c,cls.d)[1];cls.out=ROOT/'examples'
    def test_source(self):
        f=ROOT/'source/FS_R2025b.zip'
        self.assertEqual(hashlib.sha256(f.read_bytes()).hexdigest(),'398dd84b1357ce109df4d6099e644adf272c1d401e6de9a2b41acbbfddeb0ffd')
        with zipfile.ZipFile(f) as z:
            self.assertIsNone(z.testzip())
            self.assertTrue(any(n.endswith('/SSVT_FSAE.prj') for n in z.namelist()))
            self.assertEqual(sum(n.endswith('/sm_car.slx') for n in z.namelist()),1)
    def test_model_contract(self):
        with zipfile.ZipFile(ROOT/'source/FS_R2025b.zip') as z:
            raw=z.read(next(n for n in z.namelist() if n.endswith('/sm_car.slx')))
            startup=(ROOT/'source/startup/startup_sm_car.m').read_text()
            self.assertNotIn('sm_car_config_maneuver',startup)
            self.assertIn('Vehicle_data_dwishbone',startup)
            self.assertIn('ssc_build',startup)
            self.assertIn('Control = sm_car_import_control_param',startup)
        model=zipfile.ZipFile(io.BytesIO(raw))
        def system(id):return ET.fromstring(model.read('simulink/systems/system_'+id+'.xml'))
        def block(i,n):return system(i).find(f'Block[@Name="{n}"]')
        pw='84_5338_5326_7926'
        self.assertEqual(block(pw,'Simscape Bus').findtext('P[@Name="HierarchyStrings"]'),'ShaftL1;ShaftR1;ShaftL2;ShaftR2')
        for ch in 'L1 R1 L2 R2'.split():
            ref=block(pw,'Motor '+ch).find('System').get('Ref')[7:]
            self.assertEqual({b.get('Name') for b in system(ref).findall('Block[@BlockType="PMIOPort"]')},{'+','-','R','H'})
            self.assertEqual({b.findtext('.//P[@Name="Element"]') for b in system(ref).findall('Block[@BlockType="Outport"]')},{'w','trq','i'})
            self.assertIsNotNone(block(ref,'Motor'))
        gain=block('2453_10','Gain1').get('SID')
        self.assertTrue(any(x.findtext('P[@Name="Name"]')=='MMotorL2Demand' and x.findtext('P[@Name="Src"]')==gain+'#out:1' for x in system('2453_10').findall('Line')))
        for key in ('Power','Driveline','Chassis','World'):
            self.assertIn(key,[b.findtext('.//P[@Name="Element"]') for b in system('84').findall('Block[@BlockType="Outport"]')])
        self.assertIsNotNone(block('85','VehBus'))
        shafts={b.findtext('.//P[@Name="Element"]') for b in system('84_5338_5351_8281').findall('Block[@BlockType="Outport"]')}
        self.assertTrue({'MDriveshaft'+q for q in ('L1','L2','R1','R2')}<=shafts)
        for label,idx in [('Battery','396'),('MotorL2','351')]:
            exp={'i','v','SOC'} if label=='Battery' else {'trq'}
            self.assertTrue(exp.issubset({b.findtext('.//P[@Name="Element"]') for b in system(pw+'_'+idx).findall('Block[@BlockType="Outport"]')}))
    def test_f1(self):
        for f in (ROOT/'F1').rglob('*.slx'):
            with zipfile.ZipFile(f) as z:self.assertIsNone(z.testzip())
        for p in ['Viewer/10_Phase3/f1_v11_viewer.m','Viewer/10_Phase3/assets/f1_v10_visual_assets.mat',
            'Recovery_V13/INSTALL_F1_HYBRID_R2025b.m','V14/04_Results/F1_V14R2B_ALL_PhysicalRack.slx',
            'V14/04_Results/F1_V14M_Report.mat','V14/26_V14R2C_ForceRack/F1_V14R2C_build.m']:
            self.assertTrue((ROOT/'F1'/p).is_file())
        for name in ('F1_HYBRID_RUN.m','F1_HYBRID_CHECK.m','f1_hybrid_bridge.m'):
            self.assertIn("fileparts(fileparts(root))",(ROOT/'F1/Hybrid'/name).read_text())
    def test_data(self):
        self.assertEqual(len(self.d['MotorL2.TorqueSpd.trq']),14)
        self.assertEqual(len(self.d['MotorL2.LossTable.efficiency'][0]),11)
        self.assertEqual(set(self.d['Battery.AhTable.Ah']),{230})
        raw=read_preset()
        refs=json.loads((ROOT/'source/template_tables.json').read_text())
        self.assertEqual({v['path']:v['value'] for v in refs},{k:v for k,v in raw.items() if k.startswith(('MotorL2.','Battery.'))})
        assert len(refs)==len(set(x['path'] for x in refs))
        self.assertTrue(all(v==raw[k] for k,v in self.d.items() if k!='axles'))
        self.assertEqual(grid([0,1],[0,1],[[0,1],[1,2]],.5,.5),1)
    def test_physics(self):
        car=Car(self.c,self.d,self.angles)
        for i in range(200):car.step(.002,0,0,0)
        self.assertAlmostEqual(sum(car.static),car.mass*9.80665)
        self.assertAlmostEqual(car.z+car.u+car.roll+car.pitch,0)
        p=Drive(self.c,self.d)
        for wl,wr in [(0,0),(10,30),(130,200),(200,300)]:
            t=p.tick(wl,wr,1,0,.002)
            self.assertEqual(t[:2],[0,0]);self.assertEqual(t[2],t[3])
            self.assertAlmostEqual(t[2]*wl+t[3]*wr,p.motor*p.rpm*math.pi/30*self.c['motor']['gear_eff'])
            self.assertAlmostEqual(p.p,p.current*p.volt)
            self.assertLessEqual(p.current,235+1e-7)
        self.assertAlmostEqual(p.current,235)
        self.assertLess(p.tick(90,100,0,1,.002)[2],0)
        self.assertLess(p.current,0);p.soc=self.c['battery']['max_soc']
        self.assertEqual(p.tick(90,100,0,1,.002)[2],0)
        p.soc=self.c['battery']['min_soc'];self.assertEqual(p.tick(90,100,1,0,.002)[2],0)
    def test_tires(self):
        t=self.d['tir'];R=self.c['geometry']['tire_radius_m']
        self.assertEqual(contact(t,10,0,100,R,0,1)[0],0)
        for v in [-15,0,15]:
            fx,fy,_,_,u=contact(t,10,v,100,R,900,1)
            self.assertGreater(fx,0);self.assertLessEqual(fy*v,0);self.assertLessEqual(u,1)
    def test_geometry(self):
        new,n=generate();self.assertEqual(n,424);self.assertEqual(new,(ROOT/'source/FS01_Aero.STL').read_bytes())
        for a,b in zip(self.angles,self.angles[::-1]):self.assertAlmostEqual(a['FL_deg'],-b['FR_deg'])
        sel=json.loads((self.out/'clearance.json').read_text())
        self.assertLess(sel['template']['worst_stl']['tire_STL_upper_mm'],0)
        self.assertGreater(sel['FS01']['worst_stl']['tire_STL_lower_mm'],10)
        self.assertGreater(sel['FS01']['worst_link']['link_gap_proxy_mm'],7)
        self.assertEqual(len(read_numeric_lines(self.out/'clearance.csv')),504)
    def test_virtual_daq(self):
        data=read_numeric_lines(self.out/'daq.csv')
        self.assertEqual(sum(x['state']=='DROPOUT_512' for x in data),15)
        frames=read_numeric_lines(self.out/'can.csv');self.assertEqual(len(frames),len(data)*5-15)
        self.assertTrue(all(len(bytes.fromhex(x['data_hex']))==8 for x in frames))
        self.assertEqual(struct.unpack('<4h',bytes.fromhex(frames[1]['data_hex']))[0],round(float(data[0]['Voltage'])*100))
    def test_correlation(self):
        with tempfile.TemporaryDirectory() as tmp:
            a=Path(tmp)/'a.csv';b=Path(tmp)/'b.csv'
            write_csv(a,[{'time_s':i,'x_m':i+1} for i in range(5)])
            write_csv(b,[{'time_s':i,'x_m':i} for i in (1,3)])
            r=correlate(a,b)[0];self.assertEqual(r['n'],3);self.assertEqual(r['rmse'],1)
    def test_regression(self):
        reports=json.loads((self.out/'events.json').read_text())
        self.assertEqual(len(reports),9)
        for k,old in reports.items():
            r,_=simulate(self.c,self.d,self.angles,k,keep=False)
            self.assertTrue(r['screen_ok'],k)
            self.assertAlmostEqual(r['seconds'],old['seconds'],places=4)
            self.assertAlmostEqual(r['net_Wh'],old['net_Wh'],places=4)
        self.assertTrue(all(x['passed']=='True' for x in read_numeric_lines(self.out/'convergence.csv')))
        self.assertTrue(json.loads((self.out/'endurance.json').read_text())['completed'])
def read_numeric_lines(p):
    with p.open() as f:return list(csv.DictReader(f))
if __name__=='__main__':unittest.main(verbosity=2)
