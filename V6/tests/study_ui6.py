"""Optional local, offline Chromium tests for all 12 scenario selections."""
import os
from pathlib import Path
import sys
from playwright.sync_api import sync_playwright
base=Path(__file__).resolve().parents[1];out=Path(sys.argv[1]);out.mkdir(parents=True,exist_ok=True)
with sync_playwright() as pw:
    b=pw.chromium.launch(executable_path=os.environ.get('CHROME_BIN') or None,headless=True)
    page=b.new_page(viewport={'width':1160,'height':880});errors=[]
    page.on('pageerror',lambda x:errors.append(str(x)))
    page.goto((base/'reference/Study.html').as_uri())
    page.screenshot(path=str(out/'study.png'),full_page=True)
    for i in range(4):
        page.locator('#options button').nth(i).click()
        for j in range(3):
            page.locator('.choice').nth(j).click()
            assert page.locator('tr[data-sel=true]').count()==1
            assert page.locator('.choice[aria-pressed=true]').nth(0).text_content().find('P')>=0
            assert '3 / 3' in page.locator('#summary').text_content()
    with page.expect_download() as down:page.locator('#save').click()
    assert down.value.path().read_text()==(base/'reference/study/matrix.csv').read_text()
    page.set_viewport_size({'width':390,'height':830})
    assert page.evaluate('document.documentElement.scrollWidth')<=390
    page.screenshot(path=str(out/'small.png'),full_page=True)
    assert not errors,errors
    b.close()
print('PASS 4 conditions x 3 policies, download and mobile width')
