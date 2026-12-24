"""Optional end-to-end tests, Playwright and Chromium. Local files only."""
from playwright.sync_api import sync_playwright
from pathlib import Path
import sys,os
V=Path(__file__).resolve().parents[1]
def test(b,path,out):
    errors=[]
    p=b.new_page(viewport={'width':1440,'height':900},device_scale_factor=float(os.environ.get("TEST_SCALE",1)))
    p.set_default_timeout(110000)
    p.on('pageerror',lambda e:errors.append(str(e)[:300]))
    p.on('console',lambda m:print(m.type,m.text[:200],flush=True) if m.type=='error' else None)
    p.goto(path.resolve().as_uri(),timeout=120000)
    p.wait_for_function('typeof ready!=="undefined" && (ready || document.querySelector("#load").textContent.includes("Gagal"))',timeout=70000)
    assert p.evaluate("ready && !!draw3D"),(p.locator('#load').text_content(),errors)
    print('WebGL 2 ready',p.evaluate("[info.scenario, groups.length,groups[0].length,pitMarks,plans.length]"),flush=True)
    def snapshot(t,cam,file):
        p.evaluate("([t,c])=>{now=t;focus=ai;$('cam').selectedIndex=c;line=false;run(false)}",[t,cam])
        p.screenshot(path=str(out/(file+'.png')),full_page=file=='dashboard')
    if p.evaluate("info.scenario==='PIT'"):
        snapshot(37,9,'test-pit')
        assert 'Servis' in p.locator('#phase').text_content()
        p.close();return
    snapshot(9.9,0,'start')
    ts=p.evaluate("info.pitDetails[info.planner].events.find(q=>q.event==='BOX').t+1.5")
    snapshot(ts,9,'dashboard')
    snapshot(ts,5,'service')
    assert 'Servis' in p.locator('#phase').text_content()
    assert p.locator('#liveRows tr').count()==8
    p.locator('#start').click();p.locator('#play').click();p.wait_for_function('playing && now>-3',timeout=60000)
    p.locator('#play').click()
    p.locator('#move').click()
    assert p.evaluate('line && focus===ai && playing')
    p.evaluate('run(false)')
    snapshot(5.6,5,'first')
    p.locator('#pass').click();p.evaluate('run(false)')
    p.locator('#jumpPit').click()
    assert p.evaluate('now>180 && pitMarks.some(p=>p[1]===focus)')
    p.evaluate('run(false)')
    p.locator('#shape').click()
    assert p.evaluate('smallBody && document.querySelectorAll("#wheelData div").length===4')
    snapshot(24,2,'scaled')
    p.locator('#shape').click();snapshot(24,2,'gp')
    for j in range(10):
        p.select_option('#cam',index=j)
        assert p.evaluate("$('cam').selectedIndex")==j
    for i in range(8):
        p.locator('#liveRows tr').nth(i).click()
        assert p.evaluate('focus')==int(p.locator('#liveRows tr').nth(i).get_attribute('data-index'))
    assert p.evaluate("(()=>{const e=w.getContext('webgl2').getError();return e===0})()")
    with p.expect_download(timeout=30000) as d:p.locator('#down').click()
    assert d.value.suggested_filename=='grid.csv'
    assert len(d.value.path().read_bytes().splitlines())==p.evaluate('info.frames*8+1')
    snapshot(p.evaluate('info.duration_s'),0,'finish')
    assert 'FINIS' in p.locator('#notice').text_content()
    p.evaluate('window.scrollTo(0,0)')
    p.set_viewport_size({'width':390,'height':844})
    snapshot(9.9,1,'mobile')
    assert p.evaluate('document.documentElement.scrollWidth')<=390
    assert not errors,errors
    print('PASS playback, 10 cameras, 8 cars, A*, passing, pit, telemetry, CSV, finish, mobile width',flush=True)
    p.close()
if __name__=='__main__':
    folder=Path(sys.argv[1]);folder.mkdir(exist_ok=True,parents=True)
    with sync_playwright() as pw:
        b=pw.chromium.launch(executable_path=os.environ.get('CHROME_BIN') or None,headless=True,args=['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--enable-webgl','--ignore-gpu-blocklist','--disable-dev-shm-usage'])
        test(b,V/'Grid06.html',folder)
        if len(sys.argv)>2:test(b,Path(sys.argv[2]),folder)
        p=b.new_page(viewport={'width':390,'height':844});errors=[]
        p.on('pageerror',lambda e:errors.append(str(e)[:128]))
        p.goto((V/'reference/DAQ/Twin.html').resolve().as_uri())
        assert p.locator('#rows tr').count()>=4
        p.select_option('#channel','yaw_rate_dps');p.mouse.move(100,420)
        assert p.evaluate('document.documentElement.scrollWidth')<=390 and not errors,errors
        p.screenshot(path=str(folder/'twin.png'),full_page=True)
        print('PASS Twin display, channel switch and mobile width')
        b.close()
