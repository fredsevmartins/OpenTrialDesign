"""Independent runtime and scientific UX probes; creates no production changes."""
import json
import os
import pathlib
import time
from playwright.sync_api import sync_playwright

root = pathlib.Path(os.environ.get("OTD_AUDIT_OUT", pathlib.Path(__file__).parent))
log = []
base = os.environ.get("OTD_APP_URL", "http://127.0.0.1:3838/")
with sync_playwright() as pw:
    browser = pw.chromium.launch(headless=True, executable_path=os.environ.get("CHROMIUM_PATH"))
    page = browser.new_page(viewport={"width": 1440, "height": 1000}, accept_downloads=True)
    errors = []
    page.on("pageerror", lambda error: errors.append(str(error)))
    page.goto(base)
    page.wait_for_function("window.Shiny?.shinyapp?.$socket?.readyState === 1")

    def navigate(name):
        page.get_by_role("tab", name=name, exact=True).click()
        page.get_by_role("heading", name=name, exact=True).first.wait_for()

    def probe(name, callback):
        try:
            log.append({"probe": name, "status": "PASS", "evidence": callback()})
        except Exception as error:
            log.append({"probe": name, "status": "FAIL", "evidence": str(error)})
        finally:
            (root / "browser.json").write_text(json.dumps({"checks": log, "page_errors": errors}, indent=2))

    def layout():
        names = page.locator("#workspace a[data-value]").evaluate_all("r=>r.map(x=>x.dataset.value)")
        assert len(names) == 14
        reports = []
        for zoom in (.8, 1, 1.25):
            width = round(1440 / zoom)
            page.set_viewport_size({"width": width, "height": round(1000/zoom)})
            for name in names:
                navigate(name)
                detail = page.evaluate("""() => ({
                    width: innerWidth, actual: document.documentElement.scrollWidth,
                    duplicateInputs: [...document.querySelectorAll('input[id],select[id]')].map(e=>e.id)
                        .filter(id=>document.querySelectorAll('#'+CSS.escape(id)).length>1),
                    wrapping:getComputedStyle(document.querySelector('.otd-status')).whiteSpace,
                    nulls: [...document.querySelectorAll('pre')].filter(e => e.getBoundingClientRect().height>0 && e.innerText.trim()==='NULL').length
                })""")
                reports.append({"module": name, "zoom_equivalent": zoom, **detail})
        (root / "browser-layout.json").write_text(json.dumps(reports, indent=2))
        bad = [row for row in reports if row["actual"] > row["width"] or row["duplicateInputs"] or row["nulls"] or row["wrapping"] != "nowrap"]
        assert not bad, bad
        return f"{len(reports)} navigation/layout checks at zoom-equivalent widths; browser zoom itself not changed"

    def fixed():
        navigate("Sample size and power")
        page.get_by_text("No sample size calculation yet").wait_for()
        page.locator("#calculate").click()
        page.get_by_text("Frozen results from the last successful calculation.").wait_for()
        sample = page.locator(".otd-sample-kpi .otd-metric-value").all_text_contents()
        assert sample[:2] == ["128", "64"], sample
        page.locator("#fixed_power_curve img").wait_for()
        page.locator("#effect").fill(".8")
        page.get_by_text("Outdated", exact=True).wait_for()
        assert sample == page.locator(".otd-sample-kpi .otd-metric-value").all_text_contents()
        page.locator("#effect").fill(".5")
        page.get_by_text("Calculated", exact=True).wait_for()
        return sample

    def dashboard():
        navigate("Dashboard")
        page.locator("#dashboard_power img").wait_for()
        page.locator("#dashboard_sample").get_by_text("N = 128").wait_for()
        return page.locator(".otd-metrics").inner_text()

    def sequential():
        navigate("Group sequential designs")
        page.locator("#sequential").click()
        page.locator("#sequential_plot img").wait_for()
        page.locator("#sequential_spending_plot img").wait_for()
        page.locator("#seqsample").click()
        page.locator("#seqsample_table table").wait_for()
        return page.locator("#sequential_summary").inner_text()[:1000]

    def adaptive():
        navigate("Adaptive designs")
        page.locator("#settings-toggle").click()
        page.locator("#nsim").fill("30")
        page.locator("#adaptive").click()
        page.locator("#adaptive_plot img").wait_for()
        return page.locator("#adaptive_summary").inner_text()[:350]

    def survival():
        navigate("Survival studies")
        page.locator("#survival").click()
        page.locator("#survival_profiles img").wait_for()
        page.locator("#survsim").click()
        page.locator("#survival_summary").get_by_role("heading", name="Survival simulation", exact=True).wait_for()
        return page.locator("#survival_summary").inner_text()[:550]

    def nonph():
        navigate("Non-PH survival")
        page.locator("#nph_simulate").click()
        page.locator("#nonph_profiles img").wait_for()
        return page.locator("#nonph_summary").inner_text()[:450]

    def means():
        navigate("Margins and allocation")
        page.locator("#mean_calculate").click()
        page.locator("#means_margin_plot img").wait_for()
        return page.locator("#means_summary").inner_text()[:450]

    def mc():
        navigate("Monte Carlo simulation")
        badge = page.locator(".otd-status")
        start_box = badge.bounding_box()
        page.locator("#nsim").fill("100000")
        page.locator("#simulate").click()
        page.wait_for_function("document.querySelector('#job_status').textContent.includes('Running')")
        running_box = badge.bounding_box()
        page.locator("#cancel").click()
        page.wait_for_function("document.querySelector('#job_status').textContent.includes('cancelled')")
        page.locator("#nsim").fill("30")
        page.locator("#simulate").click()
        page.wait_for_function("document.querySelector('#job_status').textContent.includes('Completed')")
        finish_box = badge.bounding_box()
        page.locator("#simulation_plot img").wait_for()
        assert abs(start_box["height"] - running_box["height"]) <= 1
        assert abs(start_box["height"] - finish_box["height"]) <= 1
        page.locator("#nsim").fill("1")
        page.locator("#simulate").click()
        page.wait_for_function("/failed/i.test(document.querySelector('#job_status').textContent)")
        failed = page.locator("#job_status").inner_text()
        page.locator("#nsim").fill("30")
        return {"boxes": [start_box, running_box, finish_box], "failed": failed}

    def scenario():
        navigate("Scenario comparison")
        page.locator("#compare").click()
        page.locator("#scenario_heatmap img").wait_for()
        page.locator("#scenario_power_plot img").wait_for()
        with page.expect_download() as info:
            page.locator("#comparison_bundle").click()
        info.value.save_as(root/"scenario-bundle.zip")
        return page.locator("#comparison").inner_text()[:350]

    def export():
        navigate("Projects and exports")
        page.locator("#report_source").select_option("fixed")
        with page.expect_download() as info:
            page.locator("#project").click()
        info.value.save_as(root/"browser-project.json")
        page.locator("#project_file").set_input_files(root/"browser-project.json")
        page.locator("#runproject").click()
        page.locator("#report_source").select_option("imported")
        with page.expect_download() as info:
            page.locator("#csv").click()
        info.value.save_as(root/"browser-replayed.csv")
        assert "n_per_arm" in (root/"browser-replayed.csv").read_text()
        navigate("Scientific reporting")
        for fmt in ("html", "pdf"):
            page.locator("#report_format").select_option(fmt)
            with page.expect_download(timeout=60000) as info:
                page.locator("#report").click()
            info.value.save_as(root/f"browser-report.{fmt}")
        assert "Methodological provenance" in (root/"browser-report.html").read_text()
        assert (root/"browser-report.pdf").read_bytes().startswith(b"%PDF")
        return "JSON replay, CSV, HTML and PDF generated"

    def examples():
        navigate("Example library")
        page.locator("#example_search").fill("TD-001")
        page.get_by_role("button", name="Select TD-001", exact=True).click()
        page.locator("#runexample").click()
        page.wait_for_function("document.querySelector('#example_summary').textContent.includes('Frozen analysis result')")
        navigate("User guide")
        with page.expect_download() as info:
            page.locator("#guide").click()
        info.value.save_as(root/"browser-user-guide.html")
        return "Catalog selection, executed example and installed guide download"

    def binary_review():
        navigate("Design configuration")
        page.locator("#endpoint").select_option("binary")
        page.locator("#effect").fill(".15")
        navigate("Monte Carlo simulation")
        page.locator("#binary_test").select_option("fisher")
        review = page.locator("#scientific-contract")
        if review.get_attribute("open") is None:
            review.locator("summary").first.click()
        page.wait_for_function("document.querySelector('#scientific_review')?.textContent.includes('Fisher exact')")
        content = page.locator("#scientific_review").inner_text()
        (root/"fisher-review.txt").write_text(content)
        return ("Contradictory method wording observed" if "asymptotic score approximation" in content else "No contradiction observed")

    def blank():
        navigate("Sample size and power")
        page.locator("#endpoint").select_option("normal")
        page.locator("#effect").fill("0.8")
        page.locator("#calculate").click()
        page.wait_for_function("document.querySelector('#fixed_result_summary').textContent.includes('52')")
        page.locator("#effect").fill("")
        page.locator("#calculate").click()
        page.wait_for_timeout(500)
        return {"input": page.locator("#effect").input_value(), "result": page.locator("#fixed_result_summary").inner_text()}

    for name, run in [("42 layout checks",layout),("Dashboard",dashboard),("Fixed sample",fixed),("Sequential",sequential),
        ("Adaptive",adaptive),("Survival",survival),("Non-PH",nonph),("Margins",means),("Monte Carlo states",mc),
        ("Scenario",scenario),("Replay and reporting",export),("Examples and guide",examples),("Fisher review content probe",binary_review),("Blank field input probe",blank)]:
        probe(name,run)
    browser.close()
