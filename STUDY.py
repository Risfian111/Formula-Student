"""Run a new offline analysis from this directory. Requires only Python 3.10+."""
from pathlib import Path
from datetime import datetime
import argparse,sys,shutil
sys.path.insert(0,str(Path(__file__).resolve().parent/'lab'))
import run_studies,telemetry,dashboard
from source import ROOT,write_csv
def main():
    p=argparse.ArgumentParser(description='FS01 data checks for use with the MATLAB project')
    p.add_argument('--endurance',action='store_true',help='Include continuous 22 km screening')
    p.add_argument('--compare',nargs=2,metavar=('SIM_CSV','REF_CSV'),help='Compare time_s + matching numeric columns')
    args=p.parse_args()
    out=ROOT/'results'/('study_'+datetime.now().strftime('%Y%m%d_%H%M%S_%f'));out.mkdir(parents=True)
    print(out,flush=True)
    if args.compare:
        write_csv(out/'errors.csv',telemetry.correlate(*map(Path,args.compare)));return 0
    shutil.copyfile(ROOT/'FS01.json',out/'FS01.json')
    ok=run_studies.run(out,args.endurance)
    print('All screening checks passed.' if ok else 'CHECK individual reports.')
    return 0 if ok else 1
if __name__=='__main__':sys.exit(main())
