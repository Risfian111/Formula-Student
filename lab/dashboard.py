import json,csv
from pathlib import Path
from telemetry import read

def render(out):
    summary=json.loads((out/'events.json').read_text())
    data={}
    keys='time_s x_m y_m speed_kmh ax_g ay_g roll_deg pitch_deg yaw_deg rack_mm pack_A pack_V motor_Nm motor_C battery_C soc power_kW FL_drive_Nm FR_drive_Nm RL_drive_Nm RR_drive_Nm FL_Fz_N FR_Fz_N RL_Fz_N RR_Fz_N FL_travel_mm FR_travel_mm RL_travel_mm RR_travel_mm'.split()
    for key in summary:
        rows=read(out/(key+'.csv'))
        data[key]={k:[round(r[k],6) for r in rows] for k in keys}
    endurance=out/'endurance.json'
    pack=dict(data=data,results=summary,ratios=read_ratio(out),endurance=json.loads(endurance.read_text()) if endurance.exists() else None)
    source=Path(__file__).with_name('dashboard.tpl').read_text(encoding='utf8')
    (out/'Dashboard.html').write_text(source.replace('/*INPUT*/',json.dumps(pack,separators=(',',':'),allow_nan=False)),encoding='utf8')
def read_ratio(out):
    with (out/'ratios.csv').open() as f:return [{k:float(row[k]) for k in ['ratio','seconds','net_Wh']} for row in csv.DictReader(f)]
