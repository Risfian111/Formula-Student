"""Move only the two isolated front aero groups on a derived STL."""
from source import ROOT
from zipfile import ZipFile
def generate(mm=50):
    with ZipFile(ROOT/'source/FS_R2025b.zip') as z:
        raw=z.read(next(n for n in z.namelist() if n.endswith('/FSAE_Aero_Surfaces.STL')))
    out=[];f=[];moved=0;seen=set()
    for line in raw.decode('ascii').splitlines(keepends=True):
        if line.lstrip().startswith('vertex'):
            x,y,h=map(float,line.split()[1:])
            sign=(1 if y>0 else -1) if -.235<x-.5375<.35 and abs(y)>.3 else 0
            f.append(sign)
            if sign:
                seen.add((x,y,h));y-=sign*mm/1000
                line=f'         vertex {x:.9e} {y:.9e} {h:.9e}\r\n'
            if len(f)==3:
                assert len(set(f))==1,'Selection would split a triangle'
                moved+=int(bool(f[0]));f=[]
        out.append(line)
    assert len(seen)==216 and not f
    return ''.join(out).encode('ascii'),moved
if __name__=='__main__':
    data,n=generate();print(n,'triangles translated')
    file=ROOT/'source/FS01_Aero.STL'
    if file.exists():assert data==file.read_bytes()
    else:file.write_bytes(data)
