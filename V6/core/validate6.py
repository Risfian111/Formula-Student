"""Independent cross-check of the sampled log and 2 ms model extrema. No MATLAB dependency."""
import csv,math,json,sys
from pathlib import Path
def load(f):return json.loads(f.read_text(encoding='utf-8-sig'))
def validate(folder):
    meta=load(folder/'race.json');cfg=load(folder/'configuration.json');mode=meta['scenario']
    options=cfg['settings'];ids=[d['no'] for d in cfg['drivers']];g=cfg['fs01']['gates']
    ai=meta['planner'];hybrid=mode=='HYBRID'
    issues={};rows=0
    def fail(car,kind,when,source,value=None):
        key=(car,kind,source)
        if key not in issues:issues[key]=dict(car=car,channel=kind,time_s=when,source=source,value=value)
    def require(ok,kind):
        if not ok:fail('grid',kind,None,'session')
    require(len(set(ids))==len(ids)==8 and ids==[d['no'] for d in meta['drivers']],'DRIVERS')
    require(mode in ('RACE','PIT','WET','ATTACK','REACTIVE','START','DUEL','LAP','HYBRID'),'MODE')
    require(meta['status'] in ('time_limit','finished'),'STOPPED')
    require(meta['contact_samples']==0 and meta['min_sat_m']>0,'CONTACT')
    require(meta['min_center_margin_m']>=0,'TRACK_LIMIT')
    require(meta['frames']>2 and meta['duration_s']>=4,'INSUFFICIENT_DATA')
    if mode in ('RACE','WET','ATTACK','REACTIVE','LAP'):
        require(meta['all_finished'] and meta['status']=='finished','FINISH')
    else:require(meta['duration_s']>=options['duration_s']-.021,'DURATION')
    if options['audit'] and options['ego']['policy']=='astar':
        require(meta['audit_dijkstra']==meta['plans'],'SEARCH_AUDIT')
        if meta['duration_s']>20 and mode not in ('PIT','HYBRID'):require(meta['plans']>0,'NO_PLANS')
    if mode=='WET' or options.get('condition')=='wet':require(options['wet'],'WET_DISABLED')
    require(options.get('condition')==meta.get('condition'),'CONDITION')
    require(meta['sample_s']>0 and abs(meta['sample_s']-options['record_s'])<1e-8,'SAMPLE_INTERVAL')
    evidence=None
    if hybrid or (folder/'controller.csv').exists() or (folder/'feedback.csv').exists() or meta['method'].startswith(('Simulink /','Simscape Multibody /')):
        from evidence6 import audit
        evidence=audit(folder,'hybrid' if hybrid else 'feedback')
        require(evidence['passed'],'HYBRID_ECHO' if hybrid else 'FEEDBACK_48')
    if options['ego']['policy']=='astar':
        with (folder/'plans.csv').open(encoding='utf8',newline='') as pf:
            logged=list(csv.DictReader(pf))
        require(len(logged)==meta['plans'] and sum(x['status']=='follow' for x in logged)==meta['fallbacks'],'PLAN_COUNT')
        last=-1.
        for x in logged:
            t=float(x['time_s']);cmd=int(x['command']);path=[int(x['lane'+str(k)]) for k in range(7)]
            good=0<=t<=meta['duration_s']+.021 and t>last and 0<=cmd<=2 and int(x['expanded'])>0
            good=good and x['status'] in ('path','follow','hold','corner') and math.isfinite(float(x['cost']))
            good=good and path[0]==int(x['from_lane']) and all(0<=n<=2 for n in path) and all(abs(a-b)<=1 for a,b in zip(path,path[1:]))
            if not good:fail(ai,'PLANNER',t,'plans.csv')
            last=t
    for name,gate in [('x_m','position_m'),('y_m','position_m'),('yaw_rad','angle_rad'),('vx_mps','speed_mps'),('vy_mps','speed_mps'),('yaw_rate_radps','yaw_rate_radps')]:
        v=meta['residual'][name]
        if not 0<=v<=options['check'][gate]:fail('grid',name,None,'predictor',v)
    data={i:dict(front=0.,delta=0.,rear=0.,last=-1.,first=None,end=None,stops=0,accel=False,wet=1.,pit_max=0.) for i in ids}
    def torque(i,front,delta,tf,td,src):
        if front>g['front_zero_Nm']:fail(i,'FRONT_DRIVE',tf,src,front)
        if delta>g['rear_match_Nm']:fail(i,'REAR_DIFFERENCE',td,src,delta)
    with (folder/'grid.csv').open(encoding='utf-8-sig',newline='') as f:
        reader=csv.DictReader(f)
        if len(set(reader.fieldnames))!=len(reader.fieldnames):raise ValueError('Duplicate channels')
        for row in reader:
            i=row.pop('number')
            if i!=ids[rows%8]:raise ValueError(f'Missing or reordered vehicle at row {rows+2}')
            r={k:float(v) for k,v in row.items()};t=r['time_s'];q=data[i]
            if not all(map(math.isfinite,r.values())):raise ValueError('Non-finite telemetry at row '+str(rows+2))
            if rows%8==0:stamp=t
            if t!=stamp or t<=q['last'] or (q['last']<0 and t!=0) or (q['last']>=0 and t-q['last']>meta['sample_s']+1e-6):
                fail(i,'CLOCK',t,'CSV')
            if not (hybrid and i==ai):
                b=cfg['fs01']['battery']
                if not -b['charge_A']-.001<=r['pack_A']<=b['limit_A']+.001:fail(i,'CURRENT',t,'CSV',r['pack_A'])
                if not b['min_soc']-.0001<=r['soc']<=b['max_soc']+.0001:fail(i,'SOC_WINDOW',t,'CSV',r['soc'])
                if r['regen_Wh']<q.get('reg_wh',0.)-1e-6:fail(i,'REGEN_DECREASE',t,'CSV')
                q['reg_wh']=r['regen_Wh']
                if min(r[k+'_Fz_N'] for k in ('FL','FR','RL','RR'))<=0: fail(i,'LOAD',t,'CSV')
            if not (0<r['soc']<=1 and r['pack_V']>0):fail(i,'PACK',t,'CSV')
            if not (0<=r['throttle']<=1 and 0<=r['brake']<=1 and r['throttle']*r['brake']<=1e-7):fail(i,'PEDALS',t,'CSV')
            front=max(abs(r['FL_Nm']),abs(r['FR_Nm']));delta=abs(r['RL_Nm']-r['RR_Nm'])
            if abs(front-r['front_Nm'])>1e-5:fail(i,'FRONT_SUMMARY',t,'CSV')
            torque(i,front,delta,t,t,'CSV')
            q['front']=max(q['front'],front);q['delta']=max(q['delta'],delta)
            q['rear']=max(q['rear'],min(r['RL_Nm'],r['RR_Nm']))
            q['accel'] |= r['throttle']>.03
            if q['first'] is None:q['first']=r['s_m']
            q['end']=r['s_m'];q['last']=t;q['stops']=r['stops'];q['wet']=min(q['wet'],r['road_grip'])
            if r['pit'] in (2,3,4):q['pit_max']=max(q['pit_max'],abs(r['speed_kmh'])/3.6)
            rows+=1
    require(rows==meta['frames']*8,'FRAME_COUNT')
    if not rows:raise ValueError('No frames')
    require(sorted(a['no'] for a in meta['results'])==sorted(ids),'RESULTS')
    pits=load(folder/'pit.json')
    for a in meta['results']:
        i=a['no'];q=data[i];p=a['peaks'];t=a['peak_time_s'];src='sm_car' if hybrid and i==ai else 'substep'
        require(abs(q['last']-meta['duration_s'])<1e-6,'LAST_TIME')
        q['travel_m']=q['end']-q['first']
        if q['travel_m']<1:fail(i,'NO_MOTION',q['last'],'CSV')
        if mode in ('RACE','WET','ATTACK','REACTIVE','LAP'):
            if a['finish_s'] is None or len(a['lap_crossings'])!=options['laps'] or q['end']<meta['length_m']*options['laps']-.01:fail(i,'FINISH',q['last'],'CSV')
        if not (hybrid and i==ai):
            for key,lim in [('peak_discharge_A',cfg['fs01']['battery']['limit_A']),('peak_charge_A',cfg['fs01']['battery']['charge_A']),('energy_error_W',1.e-4)]:
                if not 0<=p[key]<=lim+1e-6:fail(i,key,None,'substep',p[key])
            for wheel,lim in a['wheel_unload'].items():
                if lim['count']>0:fail(i,'WHEEL_UNLOAD_'+wheel,lim['first_s'],'substep',lim['longest_ms'])
            for key,gkey in [('peak_jounce_mm','bump_mm'),('peak_rebound_mm','rebound_mm')]:
                if p[key]>cfg['fs01']['geometry'][gkey]:fail(i,key,None,'substep',p[key])
        if options['wet'] and q['wet']>=.99:fail(i,'GRIP_ZONE',None,'CSV')
        if q['pit_max']>options['pit']['speed_mps']+.01:fail(i,'PIT_SPEED',None,'CSV',q['pit_max'])
        if mode in ('RACE','PIT','REACTIVE','ATTACK') and i in options['pit']['scheduled'] and options['pit']['scheduled'][i]<options['laps']:
            if q['stops']<1 or a['stops']<1 or not any(e['event']=='TRACK' for e in pits[i]['events']):fail(i,'PIT_SERVICE',None,'pit')
        events=pits[i]['events'];seq=['ENTRY','LANE','BOX','RELEASE','EXIT','TRACK']
        if mode in ('PIT','RACE','WET','LAP','ATTACK','REACTIVE'):
            if [e['event'] for e in events]!=seq*int(a['stops']) or q['stops']!=a['stops']:fail(i,'PIT_SEQUENCE',None,'pit')
            if any(a1['t']>b1['t'] for a1,b1 in zip(events,events[1:])):fail(i,'PIT_CLOCK',None,'pit')
            for box,release in zip(events[2::6],events[3::6]):
                if abs(box['speed'])>.13 or abs(release['t']-box['t']-options['pit']['service_s'])>.021 or release['wear']!=0:fail(i,'PIT_DWELL',box['t'],'pit')
        torque(i,p['front_drive_Nm'],p['rear_mismatch_Nm'],t['front_drive_Nm'],t['rear_mismatch_Nm'],src)
        for k,c in [('front_drive_Nm','front'),('rear_mismatch_Nm','delta'),('peak_forward_Nm','rear')]:
            if not math.isfinite(p[k]) or p[k]<0 or p[k]+1e-5<q[c]:fail(i,k,t[k],'inconsistent peaks')
        if p['front_drive_Nm']!=a['front_Nm'] or p['rear_mismatch_Nm']!=a['rear_error_Nm']:fail(i,'PEAK_SUMMARY',None,src)
        if (q['accel'] or a['accel_requested']) and min(q['rear'],p['peak_forward_Nm'])<=g['min_rear_peak_Nm']:
            fail(i,'NO_REAR_DRIVE',None,src,p['peak_forward_Nm'])
    return dict(passed=not issues,sampled=True,scenario=mode,rows=rows,ids=ids,progress_m=[q['travel_m'] for q in data.values()],
        constraints=g,evidence=evidence,per_car=data,errors=list(issues.values()),residual=meta['residual'],source=meta['method'],
        scope='Simulation checks. No hardware correlation or regulatory validation.')
def write(folder):
    folder=Path(folder)
    try:result=validate(folder)
    except (ValueError,TypeError,IndexError,KeyError,ArithmeticError,OSError,csv.Error,AttributeError) as e:
        result=dict(passed=False,sampled=False,rows=0,errors=[dict(channel='INPUT',detail=str(e))])
    (folder/'checks.json').write_text(json.dumps(result,indent=2,allow_nan=False))
    return result
if __name__=='__main__':
    q=write(sys.argv[1]);print(q['passed'],q['rows'],q['errors'][:6]);sys.exit(int(not q['passed']))
