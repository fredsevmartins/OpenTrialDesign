"""Use Chromium's tabs.setZoom API to check real page zoom in a disposable profile."""
import json
import os
import pathlib
import tempfile
from playwright.sync_api import sync_playwright

root = pathlib.Path(os.environ.get("OTD_AUDIT_OUT", pathlib.Path(__file__).parent))
with tempfile.TemporaryDirectory(prefix="otd-audit-zoom-") as work, sync_playwright() as pw:
    path = pathlib.Path(work)
    extension = path/"extension"
    extension.mkdir()
    (extension/"manifest.json").write_text(json.dumps({
        "name":"OpenTrialDesign audit zoom", "version":"1.0", "manifest_version":3,
        "permissions":["tabs"], "background":{"service_worker":"worker.js"}}))
    (extension/"worker.js").write_text("chrome.runtime.onInstalled.addListener(() => {});")
    browser = pw.chromium.launch_persistent_context(path/"profile", executable_path=os.environ.get("CHROMIUM_PATH"),
        channel="chromium", headless=True, viewport=None,
        args=[f"--disable-extensions-except={extension}", f"--load-extension={extension}", "--window-size=1440,1000"])
    worker = browser.service_workers[0] if browser.service_workers else browser.wait_for_event("serviceworker", timeout=8000)
    page = browser.pages[0]
    base = os.environ.get("OTD_APP_URL","http://127.0.0.1:3838/")
    page.goto(base)
    page.wait_for_function("window.Shiny?.shinyapp?.$socket?.readyState === 1")
    names = page.locator("#workspace a[data-value]").evaluate_all("r=>r.map(x=>x.dataset.value)")
    assert len(names) == 14
    reports = []
    for zoom in (.8,1,1.25):
        achieved = worker.evaluate("""async ([base,z]) => {
            const tabs=await chrome.tabs.query({});
            const tab=tabs.find(x=>x.url?.startsWith(base));
            await chrome.tabs.setZoom(tab.id,z);
            return await chrome.tabs.getZoom(tab.id);
        }""", [base,zoom])
        assert abs(achieved-zoom)<.001
        for name in names:
            page.get_by_role("tab",name=name,exact=True).click()
            page.get_by_role("heading",name=name,exact=True).first.wait_for()
            if name=="Dashboard":
                page.locator("#dashboard_power img").wait_for()
                page.wait_for_timeout(650)
            detail=page.evaluate("""() => ({
                width:innerWidth, scroll:document.documentElement.scrollWidth,
                scale:devicePixelRatio,
                statusWrap:getComputedStyle(document.querySelector('.otd-status')).whiteSpace
            })""")
            reports.append({"module":name, "requested_browser_zoom":zoom, "achieved_browser_zoom":achieved, **detail})
    (root/"browser-real-zoom.json").write_text(json.dumps(reports,indent=2))
    browser.close()
