"""Quality metrics calculated on common, continuous time intervals only."""
import math,statistics
from bisect import bisect_left
def quantile(v,p):
    return sorted(v)[max(0,math.ceil(p*len(v))-1)] if v else None
def quality(valid):
    ages=[a['age_ms'] for a in valid];steps=[b['source_s']-a['source_s'] for a,b in zip(valid,valid[1:])]
    cycle=statistics.median(steps)
    return dict(p95_delay_ms=quantile(ages,.95),max_delay_ms=max(ages),median_interval_ms=1000*cycle,
                largest_gap_s=max(steps),gaps_over_250ms=sum(dt>.25+1e-9 for dt in steps),
                missing_intervals_estimate=sum(max(0,round(dt/cycle)-1) for dt in steps),
                max_can_skew_ms=max((q.get('can_skew_ms',0.) for q in valid),default=0.),
                note='Missing intervals assume periodic sampling. A data rejection may coincide with a gap.')
def compare_energy(valid,ref):
    times=[r['source_s'] for r in ref];prev=None;wh=[0.,0.];km=[0.,0.];seconds=0.
    for row in valid:
        t=row['source_s']
        if not times[0]<=t<=times[-1] or 'speed_kmh' not in row:prev=None;continue
        j=max(1,bisect_left(times,t));a,b=ref[j-1:j+1]
        if abs(t-times[j])<1e-9:a=b;f=0.
        elif abs(t-times[j-1])<1e-9:b=a;f=0.
        elif times[j]-times[j-1]>.25+1e-9:prev=None;continue
        else:f=(t-times[j-1])/(times[j]-times[j-1])
        if 'speed_kmh' not in a or 'speed_kmh' not in b:prev=None;continue
        lookup=lambda k:a[k]+f*(b[k]-a[k])
        cur=(t,(row['pack_V']*row['pack_A'],lookup('pack_V')*lookup('pack_A')),(abs(row['speed_kmh']),abs(lookup('speed_kmh'))))
        if prev and 0<t-prev[0]<=.25+1e-9:
            dt=t-prev[0];seconds+=dt
            for i in (0,1):
                wh[i]+=(prev[1][i]+cur[1][i])*dt/7200
                km[i]+=(prev[2][i]+cur[2][i])*dt/7200
        prev=cur
    rate=[w/d if d>.001 else None for w,d in zip(wh,km)]
    return dict(common_s=seconds,input_Wh=wh[0],reference_Wh=wh[1],input_km=km[0],reference_km=km[1],
                input_Wh_km=rate[0],reference_Wh_km=rate[1],delta_Wh_km=rate[0]-rate[1] if None not in rate else None)

