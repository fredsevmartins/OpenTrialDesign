"""Browser reproduction for dashboard context and resize settling."""
import json
import os
import pathlib
from playwright.sync_api import sync_playwright

root = pathlib.Path(os.environ.get("OTD_AUDIT_OUT", pathlib.Path(__file__).parent))
with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path=os.environ.get("CHROMIUM_PATH"))
    page = browser.new_page(viewport={"width":1440,"height":1000}, accept_downloads=True)
    page.goto(os.environ.get("OTD_APP_URL","http://127.0.0.1:3838"))
    page.locator("#dashboard_power img").wait_for()
    page.set_viewport_size({"width":1152,"height":800})
    trajectory = []
    for delay in (0,30,150,500,1300):
        if delay:
            page.wait_for_timeout(delay)
        trajectory.append({"delay_ms_after_previous":delay, "sizes":page.evaluate("""() => ({
            viewport:innerWidth, scroll:document.documentElement.scrollWidth,
            image:document.querySelector('#dashboard_power img')?.getBoundingClientRect().width,
            plot:document.querySelector('#dashboard_power')?.getBoundingClientRect().width})""")})
    (root/"layout-settle.json").write_text(json.dumps(trajectory,indent=2))
    page.get_by_role("tab",name="Projects and exports",exact=True).click()
    exported = json.loads((root/"browser-project.json").read_text())
    exported["title"] = "Audit imported effect .8"
    exported["parameters"]["effect"] = .8
    page.locator("#project_file").set_input_files({
        "name":"audit-import.json","mimeType":"application/json","buffer":json.dumps(exported).encode()})
    page.locator("#header_project").get_by_text(exported["title"]).wait_for()
    page.locator("#runproject").click()
    page.locator("#report_source").select_option("imported")
    with page.expect_download() as info:
        page.locator("#csv").click()
    imported_result = pathlib.Path(info.value.path()).read_text()
    page.get_by_role("tab",name="Dashboard",exact=True).click()
    page.locator("#dashboard_sample").get_by_text("N = 128").wait_for()
    output = {"header":page.locator("#header_project").inner_text(),
              "working_design":page.locator("#dashboard_overview").inner_text(),
              "working_size":page.locator("#dashboard_sample").inner_text(),
              "imported_result_csv":imported_result}
    (root/"context.json").write_text(json.dumps(output,indent=2))
