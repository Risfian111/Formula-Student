"""Receive-side FS01 CAN decoder. Buffers at most one acquisition per arbitration ID."""
import struct,math
from telemetry import LAYOUT
def frames(rows,delay_ms,asynchronous=False,skew_ms=10.):
    limit=float(skew_ms)*1e-3 if asynchronous else 1.e-8
    if not 0.<=limit<=.25:raise ValueError('CAN group skew must lie in 0 to 250 ms')
    # A group is consumed only once. No value is carried across a dropout.
    start=None;last=None;frame={};seen=set();prior=None
    def finish():
        frame.update(time_s=last,can_skew_ms=1000*(last-start))
        if seen!=set(LAYOUT):frame.setdefault('state','INCOMPLETE')
        if last<delay_ms*.001:frame['state']='WARMUP'
        return frame
    for q in rows:
        try:
            t=float(q['time_s']);cid=int(str(q['can_id']),16)
            if not math.isfinite(t):raise ValueError()
        except (ValueError,TypeError,KeyError,OverflowError):
            yield dict(state='MALFORMED',time_s=q.get('time_s',''));continue
        if cid not in LAYOUT:continue
        if prior is not None and t<prior-1e-9:
            yield dict(time_s=t,state='OUT_OF_ORDER');continue
        prior=t
        if start is not None and (t-start>limit+1e-9 or (asynchronous and cid in seen and t>last+1e-9)):
            yield finish()
            start=None;seen=set();frame={}
        if start is None:start=t
        last=t
        if q.get('state','OK')!='OK':frame['state']='BAD_STATUS'
        try:
            if cid in seen or int(q['dlc'])!=8:raise ValueError()
            vals=struct.unpack('<4h',bytes.fromhex(q['data_hex']))
            for (name,gain,_),v in zip(LAYOUT[cid][1],vals):
                if v in (-32768,32767):frame['state']='SATURATED'
                frame[name]=v*gain
            seen.add(cid)
        except (TypeError,KeyError,ValueError,struct.error):
            frame['state']='MALFORMED'
    if start is not None:yield finish()

