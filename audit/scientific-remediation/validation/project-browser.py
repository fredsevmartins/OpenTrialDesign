"""Check project/context isolation and reports on the running Shiny app."""
import io
import csv
import json
import os
import pathlib
from playwright.sync_api import sync_playwright

root = pathlib.Path(__file__).parent
fixture = json.loads((root / "../../scientific-review/validation/browser-project.json").resolve().read_text())
with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path=os.environ.get("CHROMIUM_PATH"))
    page = browser.new_page(viewport={"width": 1440, "height": 1000}, accept_downloads=True)
    page.goto(os.environ.get("OTD_APP_URL", "http://127.0.0.1:3838/"))
    page.wait_for_function("window.Shiny?.shinyapp?.$socket?.readyState === 1")

    def navigate(name):
        page.get_by_role("tab", name=name, exact=True).click()

    def upload(title, effect):
        project = json.loads(json.dumps(fixture))
        project.update(title=title)
        project["parameters"]["effect"] = effect
        page.locator("#project_file").set_input_files({
            "name": "remediation-fixture.json", "mimeType": "application/json",
            "buffer": json.dumps(project).encode()
        })
        page.locator("#project_metadata").get_by_text(title, exact=True).first.wait_for()

    def capture_download(selector):
        with page.expect_download(timeout=60000) as info:
            page.locator(selector).click()
        return pathlib.Path(info.value.path()).read_bytes()

    page.locator("#dashboard_sample").get_by_text("N = 128").wait_for()
    page.locator("#dashboard_power img").wait_for()
    page.set_viewport_size({"width": 1152, "height": 800})
    widths = []
    for delay in (0, 30, 150, 500):
        if delay:
            page.wait_for_timeout(delay)
        widths.append(page.evaluate("() => [innerWidth, document.documentElement.scrollWidth]"))
    assert all(view == doc for view, doc in widths), widths
    navigate("Projects and exports")
    upload("Replayed project A", .8)
    page.locator("#report_source").select_option("imported")
    page.locator("#runproject").click()
    exported_a = json.loads(capture_download("#project"))
    rows = {r["metric"]: r["value"] for r in csv.DictReader(io.StringIO(capture_download("#csv").decode()))}
    assert exported_a["title"] == "Replayed project A" and rows["n_total"] == "52"
    assert page.locator("#header_project").inner_text() == "Working design"
    navigate("Dashboard")
    page.locator("#dashboard_sample").get_by_text("N = 128").wait_for()
    navigate("Scientific reporting")
    report = capture_download("#report").decode()
    assert "Frozen project: Replayed project A" in report and "project_fingerprint" in report
    navigate("Projects and exports")
    upload("Replayed project B", .3)
    page.locator("#downloads").get_by_text("No result selected").wait_for()
    assert page.locator("#csv").count() == 0
    page.locator("#runproject").click()
    exported_b = json.loads(capture_download("#project"))
    assert exported_b["title"] == "Replayed project B"
    (root/"project-browser.json").write_text(json.dumps({
        "working_header": "Working design", "working_n": 128, "replayed_a_n": int(rows["n_total"]),
        "first_export_title": exported_a["title"], "second_export_title": exported_b["title"],
        "report_identity_and_fingerprint_verified": True,
        "new_project_previous_export_absent_before_replay": True,
        "resize_width_pairs": widths
    }, indent=2))
    browser.close()
