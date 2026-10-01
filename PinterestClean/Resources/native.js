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
    html, body { touch-action: pan-x pan-y; }
    input:not([type="checkbox"]):not([type="radio"]):not([type="range"]), textarea, select,
    [contenteditable="true"] { font-size: max(16px, 1em) !important; }
    [data-pinterest-clean-hidden="true"] { display: none !important; }
  `;
  const pixel = document.createElement('canvas');
  pixel.width = pixel.height = 1;
  const context = pixel.getContext('2d', { willReadFrequently: true });
  let lastPalette = '';
  function rgba(value) {
    context.clearRect(0, 0, 1, 1);
    context.globalAlpha = 1;
    context.fillStyle = value;
    context.fillRect(0, 0, 1, 1);
    const bytes = context.getImageData(0, 0, 1, 1).data;
    return [bytes[0], bytes[1], bytes[2], bytes[3] / 255];
  }
  function over(front, back) {
    const alpha = front[3] + back[3] * (1 - front[3]);
    if (!alpha) return [0, 0, 0, 0];
    return [0, 1, 2].map(index => (front[index] * front[3] + back[index] * back[3] * (1 - front[3])) / alpha).concat(alpha);
  }
  function backgroundAt(x, y) {
    const groups = [{ element: null, opacity: 1, colour: rgba('Canvas') }];
    function closeGroup() {
      const group = groups.pop();
      const colour = group.colour.slice();
      colour[3] *= group.opacity;
      const parent = groups[groups.length - 1];
      parent.colour = over(colour, parent.colour);
    }
    // CSS opacity composites a whole subtree, not each descendant independently.
    for (const element of document.elementsFromPoint(x, y).reverse()) {
      while (groups.length > 1 && !groups[groups.length - 1].element.contains(element)) closeGroup();
      const computed = getComputedStyle(element);
      const opacity = Number(computed.opacity);
      if (opacity < 1) groups.push({ element, opacity, colour: [0, 0, 0, 0] });
      const group = groups[groups.length - 1];
      group.colour = over(rgba(computed.backgroundColor), group.colour);
    }
    while (groups.length > 1) closeGroup();
    return groups[0].colour.slice(0, 3).map(value => Math.round(value));
  }
  function edgeColour(y) {
    const colours = [0.12, 0.5, 0.88].map(fraction => backgroundAt(innerWidth * fraction, y));
    const keys = colours.map(colour => colour.join(','));
    const winner = keys.find(key => keys.filter(other => other === key).length > 1);
    return winner ? colours[keys.indexOf(winner)] : colours[1];
  }
  function reportChrome() {
    if (!context || !config.chromeHandler || innerWidth < 1 || innerHeight < 1) return;
    const palette = { top: edgeColour(0.5), bottom: edgeColour(innerHeight - 0.5) };
    const encoded = JSON.stringify(palette);
    if (encoded === lastPalette) return;
    const handler = window.webkit?.messageHandlers?.[config.chromeHandler];
    if (handler) { handler.postMessage(palette); lastPalette = encoded; }
  }
  let chromeQueued = false;
  function scheduleChrome() {
    if (chromeQueued) return;
    chromeQueued = true;
    setTimeout(() => { chromeQueued = false; reportChrome(); }, 50);
  }
  function hasGenericAdMarker(card) {
    const footer = card.querySelector('[data-test-id="pinrep-footer"]');
    if (footer && /Sponsored/i.test(footer.textContent || '') && footer.querySelector('a[href]')) return true;
    const nodes = card.querySelectorAll('[aria-label], [data-test-id], [data-testid], [data-ad], [data-promoted], [class]');
    for (const node of nodes) {
      const values = [node.getAttribute('aria-label'), node.getAttribute('data-test-id'), node.getAttribute('data-testid'), node.getAttribute('data-ad'), node.getAttribute('data-promoted'), node.getAttribute('class')].filter(Boolean).join(' ').toLowerCase();
      if (/\b(sponsored|promoted|advertisement|advertising|promoted-pin|ad-pin)\b/.test(values)) return true;
    }
    return false;
  }
  function genericAdMarkerValues(card) {
    const values = [];
    const nodes = card.querySelectorAll('[aria-label], [data-test-id], [data-testid], [data-ad], [data-promoted], [class]');
    for (const node of nodes) {
      const value = [node.getAttribute('aria-label'), node.getAttribute('data-test-id'), node.getAttribute('data-testid'), node.getAttribute('data-ad'), node.getAttribute('data-promoted'), node.getAttribute('class')].filter(Boolean).join(' ');
      if (value) values.push(value);
      if (values.length >= 12) break;
    }
    return values;
  }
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
    // Lock browser zoom; minimum input sizing also avoids focus-scale changes.
    const viewportValue = 'width=device-width, initial-scale=1, minimum-scale=1, maximum-scale=1, user-scalable=no, viewport-fit=cover';
    if (viewport.content !== viewportValue) viewport.content = viewportValue;
    const cosmeticHidden = new Set();
    for (const rule of config.cosmeticRules.filter(rule => rule.hosts.includes(host))) {
      try { document.querySelectorAll(rule.selector).forEach(el => cosmeticHidden.add(el)); } catch (_) {}
    }
    const textHidden = new Set();
    for (const rule of rules) {
      let cards;
      try { cards = document.querySelectorAll(rule.container); } catch (_) { continue; }
      for (const card of cards) {
        let labels;
          try { labels = rule.label === ':scope' ? [card] : card.querySelectorAll(rule.label); } catch (_) { continue; }
        for (const label of labels) {
          const text = rule.pseudo ? getComputedStyle(label, rule.pseudo).content : label.textContent;
          if (rule.regex.test(text || '')) { textHidden.add(card); break; }
        }
      }
    }
    const hidden = new Set([...cosmeticHidden, ...textHidden]);
    const genericMarkerSamples = [];
    document.querySelectorAll('[data-grid-item="true"]').forEach(card => {
      if (hasGenericAdMarker(card)) {
        hidden.add(card);
        if (genericMarkerSamples.length < 20) genericMarkerSamples.push(genericAdMarkerValues(card));
      }
    });
    // Virtualized grids reuse DOM nodes: restore a former ad when it becomes organic.
    document.querySelectorAll('[data-pinterest-clean-hidden="true"]').forEach(el => {
      if (!hidden.has(el)) el.removeAttribute('data-pinterest-clean-hidden');
    });
    hidden.forEach(el => {
      if (el.getAttribute('data-pinterest-clean-hidden') !== 'true') el.setAttribute('data-pinterest-clean-hidden', 'true');
    });
    // Diagnostics contain rule and match counts only: never page text, URLs,
    // cookies, or references to page elements.
    window.__pinterestCleanFilterDebug = Object.freeze({
      enabled: config.filteringEnabled === true,
      host,
      cosmeticRules: config.cosmeticRules.filter(rule => rule.hosts.includes(host)).length,
      textRules: rules.length,
      cosmeticMatches: cosmeticHidden.size,
      textMatches: textHidden.size,
      hiddenMatches: hidden.size
      , genericMatches: genericMarkerSamples.length
      , genericMarkerSamples
    });
    try {
      console.log('[PinterestClean filter-debug]', JSON.stringify(window.__pinterestCleanFilterDebug));
      window.webkit?.messageHandlers?.filterDebug?.postMessage(window.__pinterestCleanFilterDebug);
    } catch (_) {}
    reportChrome();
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
  document.addEventListener('scroll', scheduleChrome, { passive: true, capture: true });
  window.addEventListener('resize', scheduleChrome);
  window.visualViewport?.addEventListener('resize', scheduleChrome);
  window.matchMedia('(prefers-color-scheme: dark)').addEventListener('change', scheduleChrome);
  document.addEventListener('transitionend', scheduleChrome, true);
  document.addEventListener('animationend', scheduleChrome, true);
  document.addEventListener('gesturestart', event => event.preventDefault(), { passive: false });
  document.addEventListener('gesturechange', event => event.preventDefault(), { passive: false });
  update();
})();
