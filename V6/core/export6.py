"""Offline animation interchange; the receiver supplies its scene and materials."""
import csv,sys
from pathlib import Path
def export(folder):
    last={};spin={}
    with (folder/'grid.csv').open() as f,(folder/'Unreal.csv').open('w',newline='') as dest:
        w=csv.writer(dest);w.writerow('Name Car Time_s X_cm Y_cm Z_cm Roll_deg Pitch_deg Yaw_deg SteerL_deg SteerR_deg FL_spin_deg FR_spin_deg RL_spin_deg RR_spin_deg Speed_kmh'.split())
        for n,r in enumerate(csv.DictReader(f)):
            i=r['number'];t=float(r['time_s']);q=[float(r[k+'_rpm']) for k in ['FL','FR','RL','RR']]
            if i not in last:spin[i]=[0]*4
            else:
                t0,v=last[i];spin[i]=[a+3*(t-t0)*(x+y) for a,x,y in zip(spin[i],v,q)]
            last[i]=(t,q)
            vals=[float(r[k])*s for k,s in zip(('x_m','y_m','z_m','roll_deg','pitch_deg','yaw_deg','FL_deg','FR_deg'),(100,-100,100,1,-1,-1,-1,-1))]
            w.writerow([f'FS{i}_{n//8:06d}','FS'+i,t,*[round(x,6) for x in vals+spin[i]],r['speed_kmh']])
if __name__=='__main__':export(Path(sys.argv[1]))
