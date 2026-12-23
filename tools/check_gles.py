# Execute the captured vertex buffers, shaders and uniforms on OpenGL ES 3 via a surfaceless EGL pbuffer.
import ctypes as c,os,json,numpy as np
from pathlib import Path
from PIL import Image
import sys,subprocess
clip='--clip' in sys.argv
if clip:from clip_overlay import start_encoder
os.environ['EGL_PLATFORM']='surfaceless'
i,u,p,f,s=c.c_int,c.c_uint,c.c_void_p,c.c_float,c.c_char_p
e=c.CDLL('libEGL.so.1');g=c.CDLL('libGLESv2.so.2')
def sig(lib,name,out,*a):
 fun=getattr(lib,name);fun.restype=out;fun.argtypes=a;return fun
def arr(*a):return (i*len(a))(*a)
root=Path('gltest')
def data(n):return json.loads((root/(n+'.json')).read_text())
w,h=(1920,1080) if clip else (1152,648)
d=sig(e,'eglGetDisplay',p,p)(None)
assert d and sig(e,'eglInitialize',i,p,p,p)(d,None,None)
cfg=p();sz=i()
assert sig(e,'eglChooseConfig',i,p,p,p,i,p)(d,arr(0x3033,1,0x3040,64,0x3024,8,0x3023,8,0x3022,8,0x3025,24,0x3038),c.byref(cfg),1,c.byref(sz)) and sz.value
surface=sig(e,'eglCreatePbufferSurface',p,p,p,p)(d,cfg,arr(0x3057,w,0x3056,h,0x3038))
context=sig(e,'eglCreateContext',p,p,p,p,p)(d,cfg,None,arr(0x3098,3,0x3038))
assert sig(e,'eglMakeCurrent',i,p,p,p,p)(d,surface,surface,context)
print(sig(g,'glGetString',s,i)(0x1F02))
prog=g.glCreateProgram()
for t,sh in zip([0x8b31,0x8b30],data('shaders')):
 shid=g.glCreateShader(t);source=s(sh.encode());g.glShaderSource(shid,1,c.byref(source),None);g.glCompileShader(shid)
 ok=i();g.glGetShaderiv(shid,0x8b81,c.byref(ok))
 if not ok.value:
  buf=c.create_string_buffer(4096);g.glGetShaderInfoLog(shid,4096,None,buf);raise ValueError(buf.value)
 g.glAttachShader(prog,shid)
g.glLinkProgram(prog);g.glGetProgramiv(prog,0x8b82,c.byref(ok));assert ok.value
g.glUseProgram(prog)
loc=g.glGetAttribLocation(prog,b'position')
arrays={};g.glViewport(0,0,w,h);g.glEnable(0xb71);g.glDepthFunc(0x0203)
g.glClearColor(f(.62),f(.77),f(.9),f(1))
if clip:encoder=start_encoder(data('frames'),w,h)
for j in range(500 if clip else 6):
 rows=data(('shot' if clip else 'calls')+str(j));g.glClear(0x4100)
 for a in rows:
  vao=a.pop('vao');ix=vao['3']
  if ix not in arrays:
   v=u();g.glGenVertexArrays(1,c.byref(v));g.glBindVertexArray(v)
   for idx,tp in [('3',34962),('4',34963)]:
    b=u();g.glGenBuffers(1,c.byref(b));g.glBindBuffer(tp,b)
    raw=(root/str(vao[idx])).read_bytes()
    sig(g,'glBufferData',None,u,c.c_long,s,u)(tp,len(raw),raw,0x88E4)
    if idx=='3':
     nv=len(raw)//12;g.glEnableVertexAttribArray(loc);g.glVertexAttribPointer(loc,3,0x1406,0,0,None)
   if nv>=65536:arrays[ix]=(v,len(raw)//4,0x1405)
   else:arrays[ix]=(v,len(raw)//2,0x1403)
  v,n,typ=arrays[ix];g.glBindVertexArray(v)
  for k,val in a.items():
   ll=g.glGetUniformLocation(prog,k.encode())
   if type(val)==int:g.glUniform1i(ll,val)
   elif len(val)==9:g.glUniformMatrix3fv(ll,1,0,(f*9)(*val))
   else:getattr(g,'glUniform'+str(len(val))+'f')(ll,*map(f,val))
  g.glDrawElements(4,n,typ,None)
 assert g.glGetError()==0
 rgb=np.zeros((h,w,4),np.uint8)
 g.glReadPixels(0,0,w,h,0x1908,5121,p(rgb.ctypes.data))
 assert rgb.std()>15 and g.glGetError()==0
 if clip:
  encoder.stdin.write(rgb.tobytes())
  if j%100==0:print(j,flush=True)
 else:
  img=Image.fromarray(rgb[::-1,:,:3]);img.save(f'view{j}.png')
  print(j,len(rows),rgb.std())
if clip:
 encoder.stdin.close()
 assert encoder.wait()==0
 print('Clip complete.')
