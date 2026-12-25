// Translate static labels only. Project values, input values, and Shiny's
// internal tab identifiers are independent of the display language.
(() => {
  const labels = new Map(Object.entries(
    JSON.parse(document.getElementById("i18n-catalog").textContent)
  ));
  const label = (key, lang) => lang === "en" ? key : labels.get(key)[lang === "es" ? 1 : 0];
  const picker = document.getElementById("language");
  const root = document.getElementById("otd-shell");
  const updates = [];
  const walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT);
  while (walker.nextNode()) {
    const node = walker.currentNode;
    const en = node.data;
    const key = en.trim();
    if (!labels.has(key) || node.parentElement.closest("pre,script,style,textarea")) continue;
    updates.push(lang => { node.data = en.replace(key, label(key, lang)); });
  }
  for (const item of root.querySelectorAll("[aria-label],[title]")) {
    for (const attr of ["aria-label", "title"]) {
      const en = item.getAttribute(attr);
      if (labels.has(en)) updates.push(lang => item.setAttribute(attr, label(en, lang)));
    }
  }
  function update() {
    document.documentElement.lang = picker.value;
    for (const apply of updates) apply(picker.value);
  }
  picker.addEventListener("change", update);
  update();
})();
