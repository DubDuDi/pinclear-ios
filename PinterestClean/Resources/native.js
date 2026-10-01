(() => {
  'use strict';
  if (window.top !== window.self) return;
  const host = location.hostname.toLowerCase();
  let config = window.__pinterestCleanConfig;
  if (!config || !config.hosts.includes(host)) return;
  if (window.__pinterestCleanInstalled) { window.__pinterestCleanUpdate(config); return; }
  window.__pinterestCleanInstalled = true;
  const buildRules = () => config.textRules.filter(rule => rule.hosts.includes(host)).map(rule => {
    try { return { ...rule, regex: new RegExp(rule.pattern, 'iu') }; } catch (_) { return null; }
  }).filter(Boolean);
  let rules = buildRules();
  const style = document.createElement('style');
  style.id = 'pinterest-clean-presentation';
  style.textContent = `
    html { -webkit-text-size-adjust: 100%; background: Canvas; }
    body { overscroll-behavior-x: none; }
    input:not([type="checkbox"]):not([type="radio"]):not([type="range"]), textarea, select,
    [contenteditable="true"] { font-size: max(16px, 1em) !important; }
    [data-pinterest-clean-hidden="true"] { display: none !important; }
  `;
  let queued = false;
  function update() {
    queued = false;
    if (!document.documentElement) return;
    if (!style.isConnected) (document.head || document.documentElement).appendChild(style);
    let viewport = document.querySelector('meta[name="viewport"]');
    if (!viewport) {
      viewport = document.createElement('meta'); viewport.name = 'viewport';
      (document.head || document.documentElement).appendChild(viewport);
    }
    // Keep pinch zoom available. 16px controls prevent iOS focus zoom.
    const viewportValue = 'width=device-width, initial-scale=1, viewport-fit=cover';
    if (viewport.content !== viewportValue) viewport.content = viewportValue;
    const hidden = new Set();
    for (const rule of config.cosmeticRules.filter(rule => rule.hosts.includes(host))) {
      try { document.querySelectorAll(rule.selector).forEach(el => hidden.add(el)); } catch (_) {}
    }
    for (const rule of rules) {
      let cards;
      try { cards = document.querySelectorAll(rule.container); } catch (_) { continue; }
      for (const card of cards) {
        let labels;
        try { labels = card.querySelectorAll(rule.label); } catch (_) { continue; }
        for (const label of labels) {
          const text = rule.pseudo ? getComputedStyle(label, rule.pseudo).content : label.textContent;
          if (rule.regex.test(text || '')) { hidden.add(card); break; }
        }
      }
    }
    // Virtualized grids reuse DOM nodes: restore a former ad when it becomes organic.
    document.querySelectorAll('[data-pinterest-clean-hidden="true"]').forEach(el => {
      if (!hidden.has(el)) el.removeAttribute('data-pinterest-clean-hidden');
    });
    hidden.forEach(el => {
      if (el.getAttribute('data-pinterest-clean-hidden') !== 'true') el.setAttribute('data-pinterest-clean-hidden', 'true');
    });
  }
  function schedule() {
    if (queued) return;
    queued = true;
    setTimeout(update, 100);
  }
  window.__pinterestCleanUpdate = next => { config = next; rules = buildRules(); schedule(); };
  const observer = new MutationObserver(records => {
    if (records.some(record => record.type !== 'attributes' || record.attributeName !== 'data-pinterest-clean-hidden')) schedule();
  });
  observer.observe(document, { subtree: true, childList: true, characterData: true,
    attributes: true });
  document.addEventListener('DOMContentLoaded', update, { once: true });
  document.addEventListener('visibilitychange', schedule);
  update();
})();
