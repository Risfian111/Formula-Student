"""Optional 20-second camera sequence, using exactly the same scene and telemetry as the offline player."""
from pathlib import Path
import subprocess
def start_encoder(frames,w,h):
    def fmt(idx):
        cs=round(idx*100/25)
        return f'0:00:{cs//100:02d}.{cs%100:02d}'
    text=['''[Script Info]
ScriptType: v4.00+
PlayResX: 1280
PlayResY: 720
WrapStyle: 2
ScaledBorderAndShadow: yes
[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: GP,DejaVu Sans,20,&H00FFFFFF,&H000000FF,&H00000000,&H00000000,-1,0,0,0,100,100,0,0,1,0,0,4,0,0,0,1
[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text''']
    def label(x,y,size,color,value,start=0,end=len(frames)):
        text.append(r'Dialogue: 0,%s,%s,GP,,0,0,0,,{\pos(%s,%s)\fs%s\1c&H%s&}%s'%(fmt(start),fmt(end),x,y,size,color,value))
    pale='FFE9DA';gold='46D5FF';white='FFFFFF';mint='B7F67F'
    label(38,32,25,white,'FS01   /   GRAND PRIX')
    label(334,32,17,pale,'HOCKENHEIM F     •     EV    /    1 MOTOR    /    RWD')
    label(1018,32,16,gold,'DEMO   /   MODEL NUMERIK')
    for x,title in [(38,'KAMERA'),(273,'WAKTU'),(451,'JARAK'),(615,'KECEPATAN'),(800,'TORSI MOTOR'),(985,'DAYA DC'),(1134,'SOC')]:label(x,656,14,pale,title)
    for j,a in enumerate(frames):
        vals=['Front ¾','Chase','Cockpit','Top','Trackside','Orbit']
        for x,col,s in [(38,white,vals[a['cam']]),(273,white,"%.2f s"%a['t']),(451,white,"%.1f m"%a['d']),(615,gold,"%.1f km/jam"%a['speed']),(800,white,"%.1f Nm"%a['m']),(985,white,"%.1f kW"%a['power']),(1134,mint,"%.3f %%"%a['soc'])]:
            label(x,685,23,col,s.replace('.',','),j,j+1)
    Path('gltest/overlay.ass').write_text('\n'.join(text)+'\n',encoding='utf8')
    vf='vflip,scale=1280:720:flags=lanczos,drawbox=x=0:y=0:w=iw:h=63:color=0x080f1f@0.96:t=fill,drawbox=x=0:y=0:w=10:h=63:color=0xf81e43:t=fill,drawbox=x=0:y=634:w=iw:h=86:color=0x080f1f@0.962:t=fill,drawbox=x=0:y=631:w=iw:h=3:color=0xf81e43:t=fill,ass=gltest/overlay.ass'
    return subprocess.Popen(['ffmpeg','-n','-loglevel','error','-f','rawvideo','-vcodec','rawvideo','-pix_fmt','rgba','-s',f'{w}x{h}','-r','25','-i','-','-vf',vf,'-c:v','libx264','-threads','4','-preset','fast','-crf','17','-pix_fmt','yuv420p','-movflags','+faststart','-an','FS01_GrandPrix.mp4'],stdin=subprocess.PIPE)
