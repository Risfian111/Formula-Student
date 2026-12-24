# Replay the exact buffers, shaders and transforms captured by tests/grid.cjs.
import sys,os,json,subprocess,ctypes as c,numpy as np
from pathlib import Path
os.environ['EGL_PLATFORM']='surfaceless'
i,u,p,f,s=c.c_int,c.c_uint,c.c_void_p,c.c_float,c.c_char_p
e=c.CDLL('libEGL.so.1');g=c.CDLL('libGLESv2.so.2')
def sig(lib,name,out,*a):
 fun=getattr(lib,name);fun.restype=out;fun.argtypes=a;return fun
def arr(*a):return (i*len(a))(*a)
root=Path(sys.argv[1]);meta=json.loads((root/'meta.json').read_text())
def data(n):return json.loads((root/(n+'.json')).read_text())
w,h=meta['dims']
d=sig(e,'eglGetDisplay',p,p)(None)
assert d and sig(e,'eglInitialize',i,p,p,p)(d,None,None)
cfg=p();sz=i()
assert sig(e,'eglChooseConfig',i,p,p,p,i,p)(d,arr(0x3033,1,0x3040,64,0x3024,8,0x3023,8,0x3022,8,0x3025,24,0x3038),c.byref(cfg),1,c.byref(sz)) and sz.value
surface=sig(e,'eglCreatePbufferSurface',p,p,p,p)(d,cfg,arr(0x3057,w,0x3056,h,0x3038))
context=sig(e,'eglCreateContext',p,p,p,p,p)(d,cfg,None,arr(0x3098,3,0x3038))
assert sig(e,'eglMakeCurrent',i,p,p,p,p)(d,surface,surface,context)
print(sig(g,'glGetString',s,i)(0x1F02))
def compile_shader(sources):
 prog=g.glCreateProgram()
 for t,sh in zip([0x8b31,0x8b30],sources):
  obj=g.glCreateShader(t);source=s(sh.encode());g.glShaderSource(obj,1,c.byref(source),None);g.glCompileShader(obj)
  ok=i();g.glGetShaderiv(obj,0x8b81,c.byref(ok))
  if not ok.value:
   buf=c.create_string_buffer(4096);g.glGetShaderInfoLog(obj,4096,None,buf);raise ValueError(buf.value)
  g.glAttachShader(prog,obj)
 g.glLinkProgram(prog);g.glGetProgramiv(prog,0x8b82,c.byref(ok));assert ok.value
 return prog
prog,sky=map(compile_shader,meta['programs'])
arrays=[];g.glViewport(0,0,w,h);g.glDepthFunc(0x0203)
for desc in meta['vao']:
 v=u();g.glGenVertexArrays(1,c.byref(v));g.glBindVertexArray(v)
 for idx,tp in [('1',34962),('2',34963)]:
  b=u();g.glGenBuffers(1,c.byref(b));g.glBindBuffer(tp,b)
  raw=(root/('b'+str(desc[idx]))).read_bytes()
  sig(g,'glBufferData',None,u,c.c_long,s,u)(tp,len(raw),raw,0x88E4)
  if idx=='1':
   for loc,size,ty,offset in ((0,3,0x1406,0),(1,2,0x1406,12),(2,4,0x1401,20)):
    g.glEnableVertexAttribArray(loc);g.glVertexAttribPointer(loc,size,ty,0,24,p(offset))
 arrays.append((v,len(raw)//4))
tex=u();g.glGenTextures(1,c.byref(tex));g.glBindTexture(3553,tex)
raw=(root/'signs.rgba').read_bytes();assert len(raw)==1024*2048*4
g.glTexImage2D(3553,0,0x1908,1024,2048,0,0x1908,5121,s(raw));g.glGenerateMipmap(3553)
g.glTexParameteri(3553,0x2801,0x2703);g.glTexParameteri(3553,0x2800,0x2601)
assert g.glGetError()==0
def uniform(pr,name,val):
 loc=g.glGetUniformLocation(pr,name.encode())
 if name=='number':g.glUniform1i(loc,i(val))
 elif name=='lightCount':g.glUniform1f(loc,f(val))
 elif name=='poses':g.glUniform4fv(loc,len(val)//4,(f*len(val))(*val))
 elif len(val)==9:g.glUniformMatrix3fv(loc,1,0,(f*9)(*val))
 else:getattr(g,'glUniform'+str(len(val))+'f')(loc,*map(f,val))
clip='--movie' in sys.argv
args=['ffmpeg','-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgba','-r','25','-s',f'{w}x{h}','-i','-','-framerate','25','-i',str(root/'h%d.png'),'-filter_complex','[0:v]vflip[base];[base][1:v]overlay=shortest=1:format=rgb,scale=1280:720:flags=lanczos']
if clip:args+=['-vcodec','libx264','-crf','17','-preset','fast','-pix_fmt','yuv420p','-threads','4','-movflags','+faststart',str(root/'Sprint08.mp4')]
else:args+=['-start_number','0',str(root/'scene%d.png')]
pipe=subprocess.Popen(args,stdin=subprocess.PIPE)
for j in range(550 if clip else 10):
 e=data('f'+str(j));g.glClear(0x4100)
 for pr in (sky,prog):
  g.glUseProgram(pr)
  for k,val in e['uniforms'].items():
   if pr==prog or k in ('camera','zoom'):uniform(pr,k,val)
  if pr==sky:
   g.glDisable(0xb71);g.glBindVertexArray(0);g.glDrawArrays(4,0,3)
  else:g.glEnable(0xb71)
 for item in e['calls']:
  v,n=arrays[item[0]];g.glBindVertexArray(v)
  for k,val in zip(['model','center','base','accent','trim'],item[1:]):
   if val is not None:uniform(prog,k,val)
  g.glDrawElements(4,n,0x1405,None)
 assert g.glGetError()==0
 rgb=np.empty((h,w,4),np.uint8)
 g.glReadPixels(0,0,w,h,0x1908,5121,p(rgb.ctypes.data))
 assert g.glGetError()==0 and rgb.std()>15
 pipe.stdin.write(rgb.tobytes())
 if j%50==0:print(j,flush=True)
pipe.stdin.close();assert pipe.wait()==0
print('PASS',j+1,'frames')
