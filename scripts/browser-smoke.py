from playwright.sync_api import sync_playwright
from pathlib import Path
import json
import os
import shutil
ROOT = Path(__file__).resolve().parents[1]
results=[]
with sync_playwright() as p:
 browser=p.chromium.launch(executable_path=os.environ.get('CHROMIUM_PATH', shutil.which('chromium') or '/usr/bin/chromium'),headless=True,args=['--no-sandbox'])
 page=browser.new_page(viewport={'width':1440,'height':1100})
 errors=[]
 page.on('pageerror',lambda e: errors.append(str(e)))
 page.goto(os.environ.get('OTD_APP_URL', 'http://127.0.0.1:3838/'),wait_until='networkidle')
 page.wait_for_function("window.Shiny && Shiny.shinyapp && Shiny.shinyapp.$socket && Shiny.shinyapp.$socket.readyState === 1")
 page.wait_for_function("document.querySelector('#dashboard_sample').textContent.includes('N = 128')")
 page.locator('#dashboard_power img').wait_for()
 page.locator('[data-review]').click()
 assert page.locator('#scientific-contract').get_attribute('open') is not None
 page.locator('#sidebar-toggle').click()
 assert page.locator('#sidebar-toggle').get_attribute('aria-expanded') == 'false'
 page.locator('#sidebar-toggle').click()
 page.get_by_role('tab',name='Sample size and power',exact=True).click()
 page.get_by_text('No sample size calculation yet').wait_for()
 assert page.locator('#sample-input-slot #endpoint').count() == 1
 assert page.locator('#fixed').is_hidden()
 page.locator('#calculate').click()
 page.get_by_text('Frozen results from the last successful calculation.').wait_for()
 assert page.locator('.otd-sample-kpi .otd-metric-value').all_text_contents()[:2] == ['128','64']
 page.locator('#fixed_power_curve img').wait_for()
 page.locator('.otd-technical:has(#fixed) > summary').click()
 page.get_by_text('Full-precision values').wait_for()
 page.wait_for_function("document.querySelector('#fixed').textContent.includes('Two-sample t test')")
 page.locator('#effect').fill('0.8')
 page.get_by_text('Outdated',exact=True).wait_for()
 assert page.locator('.otd-sample-kpi .otd-metric-value').first.inner_text() == '128'
 page.locator('#effect').fill('0.5')
 page.get_by_text('Calculated',exact=True).wait_for()
 results.append({'workflow':'normal planning, empty state and frozen results','passed':True})
 page.locator('#endpoint').select_option('binary')
 page.locator('#pcontrol').wait_for()
 assert page.locator('#sd').is_hidden()
 page.locator('#effect').fill('0.15')
 page.locator('#calculate').click()
 page.get_by_text('Calculated',exact=True).wait_for()
 page.wait_for_function("document.querySelector('#fixed').textContent.includes('proportion')")
 page.get_by_text('Power uses the asymptotic normal approximation',exact=False).wait_for()
 page.locator('#fixed_power_curve img').wait_for()
 badge = page.locator('.otd-status')
 desktop_width = 1440
 for zoom in (0.8, 1, 1.25):
  page.set_viewport_size({'width':round(desktop_width / zoom),'height':880})
  assert page.evaluate('document.documentElement.scrollWidth <= innerWidth')
  assert badge.evaluate("e => getComputedStyle(e).whiteSpace === 'nowrap'")
 results.append({'workflow':'binary planning and layout at zoom-equivalent viewport widths','passed':True})
 page.set_viewport_size({'width':1440,'height':1100})
 page.locator('#endpoint').select_option('normal')
 page.locator('#effect').fill('0.5')
 page.locator('#calculate').click()
 page.get_by_role('tab',name='Group sequential designs',exact=True).click()
 page.locator('#sequential').click()
 page.locator(".otd-technical:has(#sequential_result) > summary").click()
 page.wait_for_function("document.querySelector('#sequential_result').textContent.includes('group sequential design')")
 results.append({'workflow':'sequential design','passed':True})
 page.locator('#settings-toggle').click()
 page.locator('#nsim').fill('20')
 page.get_by_role('tab',name='Adaptive designs',exact=True).click()
 page.locator('#adaptive').click()
 page.locator(".otd-technical:has(#adaptive_result) > summary").click()
 page.wait_for_function("document.querySelector('#adaptive_result').textContent.includes('equality null')")
 results.append({'workflow':'adaptive simulation','passed':True})
 page.get_by_role('tab',name='Survival studies',exact=True).click()
 page.locator('#survival').click()
 page.locator(".otd-technical:has(#survival_result) > summary").click()
 page.wait_for_function("document.querySelector('#survival_result').textContent.includes('Schoenfeld')")
 results.append({'workflow':'survival planning','passed':True})
 page.get_by_role('tab',name='Scientific reporting',exact=True).click()
 with page.expect_download() as info: page.locator('#report').click()
 download=info.value
 path=str(ROOT/'validation/browser-download.html')
 download.save_as(path)
 assert 'Methodological provenance' in Path(path).read_text()
 results.append({'workflow':'HTML report download','passed':True})
 page.get_by_role('tab',name='Group sequential designs',exact=True).click()
 page.screenshot(path=str(ROOT/'validation/shiny-browser.png'),full_page=True)
 page.set_viewport_size({'width':390,'height':844})
 page.locator('#sidebar-toggle').click()
 page.get_by_role('tab',name='Dashboard',exact=True).click()
 assert page.locator('#sidebar-toggle').get_attribute('aria-expanded') == 'false'
 assert page.evaluate('document.documentElement.scrollWidth <= innerWidth')
 results.append({'workflow':'responsive dashboard and sidebar navigation','passed':True})
 module_names = page.locator('#workspace a[data-value]').evaluate_all("tabs => tabs.map(tab => tab.dataset.value)")
 assert len(module_names) == 14
 for zoom in (0.8, 1, 1.25):
  page.set_viewport_size({'width':round(1440 / zoom),'height':round(1000 / zoom)})
  for name in module_names:
   tab = page.get_by_role('tab',name=name.strip(),exact=True)
   tab.click()
   assert tab.get_attribute('aria-selected') == 'true'
   assert page.evaluate('document.documentElement.scrollWidth <= innerWidth'), (name, zoom)
   assert page.locator('.otd-status').evaluate("e => getComputedStyle(e).whiteSpace === 'nowrap'")
   assert page.evaluate("Array.from(document.querySelectorAll('input[id],select[id]')).every(e => document.querySelectorAll('#' + CSS.escape(e.id)).length === 1)")
 results.append({'workflow':'all modules at 80%, 100% and 125% zoom-equivalent viewport widths','passed':True})
 assert not errors, errors
 browser.close()
(ROOT/'validation/browser-smoke.json').write_text(json.dumps({'results':results,'javascript_errors':errors},indent=2)+'\n')
print(json.dumps(results))
