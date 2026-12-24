"""Independent checks of staged visual data and saved numerical lap. Standard Python only."""
from pathlib import Path
from zipfile import ZipFile
from io import BytesIO
import unittest, math, csv, json, struct, sys, tempfile, contextlib, io
from xml.etree import ElementTree as ET
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'lab'))
from gp_lap import run
def system(z,id):
    return ET.fromstring(z.read('simulink/systems/system_'+id+'.xml'))
def parts(x):return {n.get('SID'):n for n in x.findall('Block')}
def attr(b,key):return b.findtext('.//P[@Name="'+key+'"]')
def lines(x):return {p.text for p in x.iter('P') if p.get('Name') in ('Src','Dst')}
def list_csv(p):
    with p.open(encoding='utf8') as f:return list(csv.DictReader(f))
ids=['84_5294_5428_62','84_5294_5428_62_200','84_5294_5428_62_191','84_5294_5428_62_45','343_8172']
class GrandPrix(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with ZipFile(ROOT/'source/FS_R2025b.zip') as template:
            cls.original=ZipFile(BytesIO(template.read(next(n for n in template.namelist() if n.endswith('/sm_car.slx')))))
            cls.sign=template.read(next(n for n in template.namelist() if n.endswith('/sm_car_sim_res_get.m'))).decode()
        cls.gp=ZipFile(ROOT/'source/GP/sm_car.slx')
        cls.ex=ROOT/'examples'
        cls.info=json.loads((cls.ex/'GrandPrix.json').read_text())
        cls.lap=list_csv(cls.ex/'GrandPrix.csv')
    @classmethod
    def tearDownClass(cls):cls.gp.close();cls.original.close()
    def test_only_five_visual_entries_differ(self):
        g,o=self.gp,self.original
        self.assertIsNone(g.testzip())
        self.assertEqual(g.namelist(),o.namelist())
        diff={n for n in g.namelist() if g.read(n)!=o.read(n)}
        self.assertEqual(diff,{'simulink/systems/system_'+i+'.xml' for i in ids})
        for i in ids:
            old=parts(system(o,i));new=parts(system(g,i))
            self.assertTrue(old.keys()<=new.keys())
            def non_visual(b):
                return [(x.get('Name'),x.text) for x in b.iter('P') if x.get('Name') not in ('GraphicOpacity','GraphicDiffuseColor')]
            for k,b in old.items():
                self.assertEqual(non_visual(b),non_visual(new[k]))
    def test_visual_solid_ports_and_zero_mass(self):
        count=[]
        for i in ids:
            x=system(self.gp,i);old=parts(system(self.original,i));new=parts(x)
            add=new.keys()-old.keys();count.append(len(add))
            for sid in add:
                b=new[sid]
                self.assertTrue(attr(b,'SourceBlock').endswith('/File Solid'))
                self.assertEqual(float(attr(b,'Mass')),0)
                self.assertIn(sid+'#rconn:1',lines(x))
                self.assertEqual(attr(b,'ExtGeomFileUnits'),'m')
        self.assertEqual(count,[0,7,0,0,16])
    def test_all_stl_resolve(self):
        files=list((ROOT/'source/GP/Body').glob('*'))+list((ROOT/'F1/Hybrid/Libraries/Event/Scene/CRG_Hockenheim').glob('RB_GP_*.stl'))
        self.assertEqual(len(files),28)
        refs={attr(b,'ExtGeomFileName') for i in ids for b in system(self.gp,i).findall('Block')}
        for f in files:
            self.assertIn(f.name,refs)
            data=f.read_bytes();n=struct.unpack_from('<I',data,80)[0]
            self.assertGreater(n,0);self.assertEqual(84+50*n,len(data))
            for row in struct.iter_unpack('<12fH',memoryview(data)[84:]):
                if not all(map(math.isfinite,row)):self.fail(f.name)
    def test_smoke_uses_visual_scene_with_identical_obs(self):
        for i in ('343_7962','343_7981'):
            x=system(self.gp,i)
            ground=x.find('Block[@BlockType="Ground"]').get('SID')
            obs=x.find('Block[@Name="Obs"]').get('SID')
            self.assertTrue(any(attr(l,'Src')==ground+'#out:1' and attr(l,'Dst')==obs+'#in:1' for l in x.findall('Line')))
        start=(ROOT/'engine/fs_start_scene.m').read_text()
        self.assertIn("'popup_scene','CRG Hockenheim F'",start)
        self.assertNotIn('sm_car_config_road',start)
        self.assertIn('if gp,fs_start_scene(mdl);end',(ROOT/'engine/fs_case.m').read_text())
        self.assertIn('if gp,fs_start_scene(mdl);end',(ROOT/'engine/fs_build.m').read_text())
    def test_clean_scene_meshes(self):
        files=list((ROOT/'source/GP/Road').glob('*.stl'))
        self.assertEqual(len(files),2)
        with ZipFile(ROOT/'source/FS_R2025b.zip') as z:
            for f in files:
                ascii_mesh=z.read(next(n for n in z.namelist() if n.endswith('/'+f.name)))
                self.assertEqual(ascii_mesh.count(b'facet normal NaN'),20)
                n=ascii_mesh.count(b'facet normal ')-20
                blob=f.read_bytes()
                self.assertEqual(struct.unpack_from('<I',blob,80)[0],n)
                self.assertEqual(len(blob),84+50*n)
                for row in struct.iter_unpack('<12fH',memoryview(blob)[84:]):
                    if not all(map(math.isfinite,row)) or abs(math.hypot(*row[:3])-1)>1e-5:self.fail(f.name)
    def test_soc_bus_is_percent(self):
        x=system(self.gp,'84_5338_5326_7926_396')
        gain=x.find('Block[@Name="Gain2"]')
        self.assertEqual(float(attr(gain,'Gain')),100)
        target=next(b for b in x.findall('Block') if attr(b,'Element')=='SOC')
        self.assertTrue(any(attr(l,'Src')==gain.get('SID')+'#out:1' and attr(l,'Dst')==target.get('SID')+'#in:1' for l in x.findall('Line')))
        case=(ROOT/'engine/fs_case.m').read_text()
        for val in ['T.soc=T.soc_pct/100','c.socScale','c.socRange','c.voltagePositive','failedChecks']:self.assertIn(val,case)
        self.assertAlmostEqual(79.9971/100,.799971)
    def test_logging_sources(self):
        for name in ['VehBus','DrvBus']:
            self.assertEqual(system(self.gp,'85').find('Block[@Name="'+name+'"]').get('BlockType'),'Inport')
        drv=system(self.gp,'2453')
        self.assertTrue(any('aSteerWheel,rAccelPedal,rBrakePedal' in (p.text or '') for p in drv.findall('.//P[@Name="OutputSignals"]')))
        for loc in ['SuspA1.WhlL','SuspA1.WhlR','SuspA2.WhlL','SuspA2.WhlR']:
            for channel in ('aToe','aCamber'):
                key='logsout_VehBus.Values.Chassis.'+loc+'.'+channel+'.Data*pi/180'
                self.assertIn(('= -' if loc.endswith('L') else '= ')+key,self.sign)
        self.assertEqual((ROOT/'FS01.json').read_bytes(),(self.ex/'FS01.json').read_bytes())
    def test_saved_lap(self):
        r=self.info
        self.assertTrue(r['reached']);self.assertGreater(r['length_m'],4500);self.assertLess(r['max_error_m'],1.5)
        self.assertEqual(r['front_drive_Nm'],0);self.assertEqual(r['rear_mismatch_Nm'],0);self.assertGreater(r['min_contact_N'],0)
        self.assertEqual(len(list_csv(ROOT/'race/centerline.csv')),572)
        self.assertGreater(len(self.lap),5000)
        t=-1
        for row in self.lap:
            self.assertTrue(all(map(math.isfinite,map(float,row.values()))))
            self.assertGreater(float(row['time_s']),t);t=float(row['time_s'])
            self.assertTrue(0<=float(row['soc'])<=1)
        self.assertLess(math.hypot(float(row['x_m']),float(row['y_m'])),1)
        self.assertAlmostEqual(t,r['seconds'],places=5)
        self.assertAlmostEqual(float(row['soc']),r['soc_end'],places=8)
    def test_standalone_player(self):
        text=(ROOT/'race/GrandPrix.html').read_text(encoding='utf8')
        self.assertIn('const demo='+json.dumps((self.ex/'GrandPrix.csv').read_text())+';',text)
        for token in ['__PACK__','__SAMPLES__','__TRACK_DATA__','<script src=','fetch(','XMLHttpRequest','WebSocket(']:self.assertNotIn(token,text)
    def test_recompute_lap(self):
        with tempfile.TemporaryDirectory() as f,contextlib.redirect_stdout(io.StringIO()):
            run(Path(f))
            actual=json.loads((Path(f)/'GrandPrix.json').read_text())
            self.assertTrue(actual['reached'])
            for k in ['seconds','length_m','net_Wh','soc_end','max_error_m','peak_speed_kmh']:
                self.assertAlmostEqual(actual[k],self.info[k],places=4)
if __name__=='__main__':unittest.main(verbosity=2)
