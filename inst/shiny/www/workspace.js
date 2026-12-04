(() => {
  const shell = document.getElementById("otd-shell");
  const sidebar = document.getElementById("sidebar");
  const sidebarToggle = document.getElementById("sidebar-toggle");
  const sidebarClose = document.getElementById("sidebar-close");
  const main = document.getElementById("main-content");
  const workArea = document.getElementById("otd-workspace");
  const nav = document.getElementById("workspace");
  const settings = document.getElementById("shared-settings");
  const settingsToggle = document.getElementById("settings-toggle");
  const review = document.getElementById("scientific-contract");
  const binaryGuidance = document.getElementById("binary_guidance");
  const fixedControls = document.getElementById("fixed-controls");
  const controlsHome = document.getElementById("fixed-controls-home");
  const sampleInputs = document.getElementById("sample-input-slot");
  const sampleReview = document.getElementById("sample-review-slot");
  const designInputs = document.getElementById("design-input-slot");
  const designReview = document.getElementById("design-review-slot");
  const simulationControls = document.getElementById("simulation-controls");
  const simulationHome = document.getElementById("simulation-controls-home");
  const simulationSlot = document.getElementById("simulation-controls-slot");
  const reportSource = document.getElementById("report-source-control");
  const reportSourceHome = document.getElementById("report-source-home");
  const reportSourceSlot = document.getElementById("report-source-slot");
  const jobStatus = document.getElementById("job_status");
  const jobBadge = jobStatus.closest(".otd-status");

  const mobile = window.matchMedia("(max-width: 760px)");
  const tabs = Array.from(nav.querySelectorAll("a[data-value]"));

  document.getElementById("sidebar-nav").append(nav);
  nav.setAttribute("role", "tablist");
  nav.setAttribute("aria-label", "Clinical trial workflows");
  nav.setAttribute("aria-orientation", "vertical");

  const labels = document.getElementById("sidebar-labels");
  for (const group of labels.children) {
    const heading = document.createElement("li");
    heading.className = "otd-nav-heading";
    heading.setAttribute("role", "presentation");
    heading.textContent = group.dataset.group;
    nav.append(heading);
    for (const entry of group.children) {
      const tab = tabs.find(link => link.dataset.value === entry.dataset.page);
      const label = document.createElement("span");
      label.className = "otd-nav-label";
      label.textContent = tab.dataset.value;
      tab.replaceChildren(entry.firstElementChild.cloneNode(true), label);
      const pane = document.getElementById(tab.hash.slice(1));
      tab.id ||= pane.id + "-tab";
      tab.setAttribute("role", "tab");
      tab.setAttribute("aria-label", tab.dataset.value);
      tab.setAttribute("aria-controls", pane.id);
      pane.setAttribute("role", "tabpanel");
      pane.setAttribute("aria-labelledby", tab.id);
      tab.title = tab.dataset.value;
      tab.parentElement.setAttribute("role", "presentation");
      nav.append(tab.parentElement);
    }
  }

  labels.remove();

  function syncNavigation() {
    const drawerOpen = mobile.matches && shell.classList.contains("otd-drawer-open");
    sidebar.inert = mobile.matches && !drawerOpen;
    workArea.inert = drawerOpen;
    sidebarToggle.setAttribute("aria-expanded", String(
      mobile.matches ? drawerOpen : !shell.classList.contains("otd-sidebar-collapsed")
    ));
  }

  function closeDrawer(restoreFocus) {
    shell.classList.remove("otd-drawer-open");
    syncNavigation();
    if (restoreFocus) sidebarToggle.focus();
  }

  sidebarToggle.addEventListener("click", () => {
    if (mobile.matches) {
      shell.classList.add("otd-drawer-open");
      syncNavigation();
      sidebarClose.focus();
    } else {
      shell.classList.toggle("otd-sidebar-collapsed");
      syncNavigation();
    }
  });
  sidebarClose.addEventListener("click", () => closeDrawer(true));
  document.getElementById("sidebar-backdrop").addEventListener("click", () => closeDrawer(true));
  mobile.addEventListener("change", () => closeDrawer(false));
  syncNavigation();

  settings.addEventListener("toggle", () => {
    settingsToggle.setAttribute("aria-expanded", String(settings.open));
  });
  settingsToggle.addEventListener("click", () => {
    settings.open = !settings.open;
    if (settings.open) settings.querySelector("summary").focus();
  });

  $(jobStatus).on("shiny:value", event => {
    jobBadge.title = event.value || "";
  });

  function selectTab(tab) {
    tabs.forEach(link => {
      link.setAttribute("aria-selected", String(tab === link));
      link.tabIndex = tab === link ? 0 : -1;
    });
    const page = tab.dataset.value;
    shell.dataset.workspace = page;
    const pane = document.getElementById(tab.hash.slice(1));
    (page === "Monte Carlo simulation" ? simulationSlot : simulationHome).append(simulationControls);
    (page === "Scientific reporting" ? reportSourceSlot : reportSourceHome).append(reportSource);
    if (page === "Sample size and power" || page === "Design configuration") {
      const sample = page === "Sample size and power";
      (sample ? sampleInputs : designInputs).append(fixedControls);
      (sample ? sampleReview : designReview).append(binaryGuidance, review);
      pane.querySelector(".otd-page-heading").after(settings);
    } else {
      controlsHome.append(fixedControls);
      if (page === "Dashboard") {
        main.prepend(settings, binaryGuidance);
        main.append(review);
      } else {
        pane.querySelector(".otd-page-heading").after(settings, binaryGuidance, review);
      }
    }
  }
  selectTab(tabs.find(link => link.classList.contains("active") ||
    link.parentElement.classList.contains("active")) || tabs[0]);

  $(nav).on("shown.bs.tab", "a[data-value]", event => {
    const tab = event.target;
    selectTab(tab);
    settings.open = false;
    if (shell.classList.contains("otd-drawer-open")) {
      closeDrawer(false);
      main.focus();
    }
    window.scrollTo(0, 0);
  });

  document.addEventListener("click", event => {
    const button = event.target.closest("button[data-workspace]");
    const reviewButton = event.target.closest("button[data-review]");
    const exampleButton = event.target.closest("button[data-example]");
    if (exampleButton) {
      const select = document.getElementById("example");
      select.value = exampleButton.dataset.example;
      select.dispatchEvent(new Event("change", { bubbles: true }));
      select.focus();
    } else if (reviewButton) {
      review.open = true;
      const summary = review.querySelector("summary");
      summary.focus({ preventScroll: true });
      summary.scrollIntoView({ block: "start" });
    } else if (button) {
      tabs.find(link => link.dataset.value === button.dataset.workspace)?.click();
      main.focus();
    } else if (mobile.matches && event.target.closest("#workspace a") &&
               shell.classList.contains("otd-drawer-open")) {
      closeDrawer(false);
      main.focus();
    }
  });

  nav.addEventListener("keydown", event => {
    const index = tabs.indexOf(event.target);
    if (index < 0) return;
    let next;
    if (event.key === "ArrowDown") next = (index + 1) % tabs.length;
    else if (event.key === "ArrowUp") next = (index + tabs.length - 1) % tabs.length;
    else if (event.key === "Home") next = 0;
    else if (event.key === "End") next = tabs.length - 1;
    else return;
    event.preventDefault();
    event.stopPropagation();
    tabs[next].click();
    if (!sidebar.inert) tabs[next].focus();
  });
  document.addEventListener("keydown", event => {
    if (event.key === "Escape" && shell.classList.contains("otd-drawer-open")) {
      closeDrawer(true);
    }
  });
})();
