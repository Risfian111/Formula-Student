"""Independent checks and comparisons for FormulaLab. Original maps stay read only."""
from events import Track,simulate,EVENTS
from dynamics import Car
from geometry import sweep
from source import write_csv
import math,copy

def convergence(c,d,a,base,out):
    rows=[]
    for case in EVENTS:
        h=c['screen']['dt_s']
        r,_=simulate(c,d,a,case,h/2,keep=False);b=base[case]
        e=abs(r['net_Wh']-b['net_Wh'])
        f=abs(r['seconds']-b['seconds'])
        p=abs(r['distance_m']-b['distance_m'])
        s=abs(r['peak_speed_kmh']-b['peak_speed_kmh'])
        passed=bool(b['screen_ok'] and r['screen_ok'] and e<.1+.015*abs(b['net_Wh']) and f<.12 and p<.6 and s<.4)
        rows.append(dict(case=case,dt_ms=1000*h,dt_check_ms=500*h,delta_Wh=e,delta_seconds=f,
                  delta_path_m=p,delta_peak_kmh=s,passed=passed))
    write_csv(out/'convergence.csv',rows)
    return rows

def sweeps(c,d,a,out):
    rows=[]
    for gear in (1.75,2.0,2.25,2.5,2.75,3,3.25,3.5,4):
        cp=copy.deepcopy(c);cp['motor']['gear']=gear
        b,_=simulate(cp,d,a,'accel',keep=False)
        rows.append(dict(ratio=gear,seconds=b['seconds'],net_Wh=b['net_Wh'],speed_kmh=b['final_speed_kmh'],
             Ipeak_A=b['peak_discharge_A'],Tpeak_C=b['peak_motor_C'],passed=b['screen_ok'] and not b['flags']))
    write_csv(out/'ratios.csv',rows)
    return rows

def endurance(c,d,a,out,goal=22000):
    # Lap boundary recycles only the reference. Body, thermal and SOC states are continuous.
    car=Car(c,d,a,5);dt=c['screen']['dt_s'];track=Track('autocross',9.125)
    rows=[];err=0.;last=0.;lap=0;start_wh=0
    while car.path<goal and car.t<goal/3:
        ref,steer,end=track.follow(car)
        err=max(err,track.err)
        k=.045+.5*(ref-car.u)
        car.step(dt,min(1,max(0,k)),min(.8,max(0,-k*.52)),steer)
        if end or car.path>=goal or car.P.soc<=c['battery']['min_soc'] or err>3.0:
            lap+=1
            rows.append(dict(segment=lap,full_lap=end,elapsed_s=car.t,distance_m=car.path,segment_s=car.t-last,
              max_error_m=err,segment_Wh=car.P.wh-start_wh,net_Wh=car.P.wh,soc=car.P.soc,
              battery_C=car.P.tb,motor_C=car.P.tm))
            if not end:break
            last=car.t;err=0.;start_wh=car.P.wh;track.n=0
    if not rows:raise ArithmeticError('No completed sectors')
    write_csv(out/'endurance.csv',rows)
    return dict(length_m=car.path,seconds=car.t,net_Wh=car.P.wh,regen_Wh=car.P.returned,
         soc=car.P.soc,max_error_m=max(row['max_error_m'] for row in rows),full_laps=sum(row['full_lap'] for row in rows),
         completed=car.path>=goal,**car.peaks)
