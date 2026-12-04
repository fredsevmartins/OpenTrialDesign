"""Axe check of the resting UI on all fourteen Shiny modules."""
import json
import os
import pathlib
from playwright.sync_api import sync_playwright

root = pathlib.Path(os.environ.get("OTD_AUDIT_OUT", pathlib.Path(__file__).parent))
with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path=os.environ.get("CHROMIUM_PATH"))
    page = browser.new_page(viewport={"width":1440,"height":1000})
    page.goto(os.environ.get("OTD_APP_URL","http://127.0.0.1:3838"))
    page.wait_for_function("window.Shiny?.shinyapp?.$socket?.readyState === 1")
    page.add_script_tag(path=os.environ["AXE_CORE_PATH"])
    names = page.locator("#workspace a[data-value]").evaluate_all("r=>r.map(x=>x.dataset.value)")
    assert len(names)==14
    reports = []
    for name in names:
        page.get_by_role("tab",name=name,exact=True).click()
        page.get_by_role("heading",name=name,exact=True).first.wait_for()
        result = page.evaluate("""async () => {
            const result = await axe.run(document,{runOnly:{type:'tag',values:['wcag2a','wcag2aa','wcag21aa']}});
            return {version:axe.version, violations:result.violations.map(v=>({
                rule:v.id,impact:v.impact,targets:v.nodes.map(n=>n.target),evidence:v.nodes[0]?.html
            })), incomplete:result.incomplete.map(x=>x.id)};
        }""")
        reports.append({"module":name,**result})
    (root/"accessibility.json").write_text(json.dumps(reports,indent=2))
    browser.close()
