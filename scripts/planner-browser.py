"""Exercise localized planning, frozen data and a real browser JSON export."""
import json
import os
import zipfile
from pathlib import Path
from playwright.sync_api import expect, sync_playwright

out = Path(os.getenv("OTD_ARTIFACTS", "validation"))
out.mkdir(parents=True, exist_ok=True)

with sync_playwright() as p:
    browser = p.chromium.launch(executable_path=os.environ.get("CHROMIUM_PATH") or None,
                                headless=True)
    page = browser.new_page(viewport={"width": 1366, "height": 960})
    errors = []
    page.on("pageerror", lambda error: errors.append(str(error)))
    page.goto(os.getenv("OTD_APP_URL", "http://127.0.0.1:3838"), wait_until="networkidle")
    page.locator("#dashboard_sample").get_by_text("N = 128").wait_for()
    page.locator("#language").select_option("pt-BR")
    page.get_by_role("tab", name="Planejador de estudos", exact=True).click()
    page.locator("#sp_method").select_option("cluster_design")
    page.locator("#sp_screen_failure").fill("0.2")
    page.locator("#sp_calculate").click()
    page.get_by_text("8 grupos por braço", exact=False).wait_for()
    page.get_by_text("BRL 1.780.000,00", exact=True).wait_for()
    page.evaluate("window.scrollTo(0, 0)")
    page.screenshot(path=out / "planner-pt-BR.png", full_page=True)
    page.locator("#language").select_option("en")
    page.get_by_text("8 clusters per arm", exact=False).wait_for()
    for size in (400, 1024, 1366):
        page.set_viewport_size({"width": size, "height": 890})
        assert page.evaluate("document.documentElement.scrollWidth <= innerWidth"), size
    page.locator("#sp_icc").fill("0.15")
    page.get_by_text("Outdated. Recalculate", exact=False).wait_for()
    page.get_by_role("tab", name="Projects and exports", exact=True).click()
    with page.expect_download() as download:
        page.locator("#project").click()
    path = out / "planner-project.json"
    download.value.save_as(path)
    project = json.loads(path.read_text())
    assert project["workflow"] == "cluster_design"
    assert project["parameters"]["icc"] == .05
    assert project["parameters"]["screen_failure"] == .2
    page.get_by_role("tab", name="Study planner", exact=True).click()
    page.locator("#sp_method").select_option("binary_ni_design")
    page.locator("#sp_calculate").click()
    page.get_by_text("Smallest expected count", exact=False).wait_for()
    assert "658" in page.locator("#sp_results").inner_text()
    page.get_by_role("tab", name="Dashboard", exact=True).click()
    page.locator("#design_checks").get_by_text("Binary noninferiority", exact=True).wait_for()
    page.locator("#language").select_option("es")
    page.get_by_role("tab", name="Análisis avanzados", exact=True).click()
    result = page.locator("#advanced_summary")
    for method, label in (
        ("crossover_be", "Potencia para equivalencia"),
        ("bayesian_binary", "Probabilidad posterior de superioridad"),
        ("recruitment_simulation", "Duración mediana en meses"),
        ("dunnett_design", "Potencia por comparación"),
    ):
        page.locator("#advanced_method").select_option(method)
        page.locator("#advanced_go").click()
        result.get_by_text(label, exact=True).wait_for()
    result.get_by_text("328", exact=True).wait_for()
    page.locator("#language").select_option("pt-BR")
    result.get_by_text("Poder por comparação", exact=True).wait_for()
    page.evaluate("window.scrollTo(0, 0)")
    page.screenshot(path=out / "advanced-pt-BR.png", full_page=True)
    page.locator("#dunnett_design_treatments").fill("4")
    result.get_by_text("Desatualizado", exact=False).wait_for()
    page.get_by_role("tab", name="Relatórios científicos", exact=True).click()
    assert page.locator("#report_source").input_value() == "advanced"
    page.locator("#report_format").select_option("docx")
    with page.expect_download() as download:
        page.locator("#report").click()
    path = out / "advanced.docx"
    download.value.save_as(path)
    with zipfile.ZipFile(path) as doc:
        data = doc.read("word/document.xml").decode()
        assert "Relatório do estudo" in data and "328" in data
    page.get_by_role("tab", name="Biblioteca de exemplos", exact=True).click()
    catalog = page.locator("#catalog_table")
    catalog.get_by_text("Superioridade com médias normais", exact=True).wait_for()
    page.locator("#example_search").fill("sobrevida com perdas")
    catalog.get_by_text("TD-023", exact=True).wait_for()
    expect(catalog.locator("tbody tr")).to_have_count(1, timeout=30000)
    page.locator("#example_search").fill("survival dropout")
    page.locator("#language").select_option("es")
    catalog.get_by_text("Supervivencia con pérdidas", exact=True).wait_for()
    page.locator("#example_search").fill("")
    catalog.get_by_text("TD-030", exact=True).wait_for()
    expect(catalog.locator("tbody tr")).to_have_count(30, timeout=30000)
    tabs = page.locator("#workspace a[data-value]")
    assert tabs.count() == 16
    for language in ("pt-BR", "es", "en"):
        page.locator("#language").select_option(language)
        for tab in tabs.all():
            tab.click()
            assert tab.get_attribute("aria-selected") == "true"
            assert page.evaluate("document.documentElement.scrollWidth <= innerWidth"), tab.inner_text()
    assert not errors, errors
    (out / "planner-browser.json").write_text(json.dumps({
        "checks": [{"workflow": label, "passed": True} for label in (
            "localized planner, costs and study checks", "frozen JSON export",
            "four advanced workflows", "localized Word export after editing inputs",
            "translated catalog and bilingual search", "16 tabs in three languages")],
        "javascript_errors": errors}, indent=2))
    browser.close()
    print("Planner and advanced PT-BR/ES/EN, Word, 3 viewports, JSON snapshot, NI and scientific checks and 16 tabs passed.")
