"""A clean start, injected wheel torque, then tampered and truncated CSV fixtures."""
import csv,json,sys,tempfile,unittest
from pathlib import Path
V=Path(__file__).resolve().parents[1];sys.path.insert(0,str(V/'core'))
import race6 as sim
import validate6
def run(out):
    m=sim.Session(out,'START','Numerical test with deliberate faults',seconds=5)
    def add_fault(car,start,end):
        tick=car.P.tick
        def faulty(*args):
            torques=tick(*args)
            if start<=car.t<end:
                torques[0]+=5;torques[2]+=12
            return torques
        car.P.tick=faulty
    add_fault(m.ai.car,1.,1.2)
    add_fault(m.cars[0].car,.05,.051)
    try:sim.reference(m,verbose=False)
    finally:
        if not m.dead:m.close('interrupted')
    result=validate6.write(out)
    a={(e['car'],e['source'],e['channel']) for e in result['errors']}
    expected={(no,src,key) for no,src in [('01','CSV'),('01','substep'),('33','substep')] for key in ('FRONT_DRIVE','REAR_DIFFERENCE')}
    assert not result['passed'] and a==expected, result['errors']
    print('Fault detected',result['errors'],flush=True)
    return result
class Tests(unittest.TestCase):
    def test_fault(self):
        with tempfile.TemporaryDirectory() as tmp:run(Path(tmp))
    def test_clean(self):
        with tempfile.TemporaryDirectory() as tmp:
            d=Path(tmp);m=sim.Session(d,'START','Clean test',seconds=5.)
            try:sim.reference(m,verbose=False)
            finally:
                if not m.dead:m.close('interrupted')
            self.assertTrue(validate6.write(d)['passed'])
            f=d/'grid.csv';rows=list(csv.reader(f.read_text().splitlines()))
            for row in rows[1:]:
                if row[1]=='01':row[56]=row[57]='0'
            with f.open('w',newline='') as out:csv.writer(out).writerows(rows)
            self.assertIn('NO_REAR_DRIVE',[q['channel'] for q in validate6.write(d)['errors']])
            f.write_text(f.read_text().rsplit('\n',2)[0]+'\n')
            self.assertFalse(validate6.write(d)['passed'])
if __name__=='__main__':
    if len(sys.argv)>1:run(Path(sys.argv[1]))
    else:unittest.main()
