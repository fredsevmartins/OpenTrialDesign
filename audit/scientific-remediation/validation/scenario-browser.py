"""Check the batch plot reflects relevant scientific axes."""
import json
import os
import pathlib
from playwright.sync_api import sync_playwright

root = pathlib.Path(__file__).parent
with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path=os.environ.get("CHROMIUM_PATH"))
    page = browser.new_page(viewport={"width": 1440, "height": 1000})
    page.goto(os.environ.get("OTD_APP_URL", "http://127.0.0.1:3838/"))
    page.wait_for_function("window.Shiny?.shinyapp?.$socket?.readyState === 1")
    page.get_by_role("tab", name="Scenario comparison", exact=True).click()
    page.locator("#settings-toggle").click()
    page.locator("#nsim").fill("30")
    page.locator("#grid_simulate").check()
    page.locator("#grid_null").check()
    page.locator("#compare").click()
    page.locator("#comparison_empty").get_by_text("Differences between rows reflect Monte Carlo variation.", exact=False).wait_for()
    page.locator("#comparison table").wait_for()
    assert not page.locator("#scenario_heatmap").is_visible()
    page.locator("#grid_null").uncheck()
    page.locator("#compare").click()
    page.locator("#scenario_heatmap img").wait_for()
    page.locator("#comparison_empty").get_by_text("target power does not alter the simulation.", exact=False).wait_for()
    (root/"scenario-browser.json").write_text(json.dumps({
        "equality_null_table_retained": True, "irrelevant_null_heatmap_hidden": True,
        "alternative_effect_plot_visible": True, "independent_target_power_axes_explicit": True
    }, indent=2))
    browser.close()
