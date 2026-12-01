(() => {
  'use strict';
  if (window.top !== window.self) return;
  const actualHost = location.hostname.toLowerCase();
  // Länder-Subdomains (de.pinterest.com …) verwenden die Regeln von www.pinterest.com.
  const host = /^[a-z]{2}\.pinterest\.com$/.test(actualHost) ? 'www.pinterest.com' : actualHost;
  let config = window.__pinterestCleanConfig;
  if (!config || !config.hosts.includes(host)) return;
  if (window.__pinterestCleanInstalled) { window.__pinterestCleanUpdate(config); return; }
  window.__pinterestCleanInstalled = true;
  // This identity belongs to this document's isolated world and is immutable
  // across live configuration updates, including updates of its generation.
  const documentID = typeof crypto.randomUUID === 'function' ? crypto.randomUUID()
    : Array.from(crypto.getRandomValues(new Uint32Array(4)), value => value.toString(16)).join('-');
  window.__pinterestCleanDocumentID = documentID;
  const buildRules = () => (config.textRules || []).filter(rule => rule.hosts.includes(host)).map(rule => {
    try { return { ...rule, regex: new RegExp(rule.pattern, 'iu') }; } catch (_) { return null; }
  }).filter(Boolean);
  let rules = buildRules();
  let cosmetics = (config.cosmeticRules || []).filter(rule => rule.hosts.includes(host));
  const style = document.createElement('style');
  style.id = 'pinterest-clean-presentation';
  style.textContent = `
    html { -webkit-text-size-adjust: 100%; background: Canvas; }
    body { overscroll-behavior-x: none; }
    html, body { touch-action: pan-x pan-y; }
    input:not([type="checkbox"]):not([type="radio"]):not([type="range"]), textarea, select,
    [contenteditable="true"] { font-size: max(16px, 1em) !important; }
    [data-pinterest-clean-hidden="true"] { display: none !important; }
    [data-pinterest-clean-masonry="true"] { transition: none !important; animation: none !important; }
    [role="dialog"]:has([data-test-id="appUpsell-iframe"]),
    [data-test-id="appUpsell-iframe"] { display: none !important; }
    /* Liquid-Glass-Look für die untere Leiste: schwebende Kapsel mit echtem Backdrop-Blur. */
    [data-pinterest-clean-glass-bar="true"] {
      left: 16px !important; right: 16px !important; width: auto !important; max-width: none !important;
      bottom: calc(env(safe-area-inset-bottom, 0px) + 8px) !important;
      border-radius: 32px !important; overflow: hidden !important;
      background: rgba(255, 255, 255, 0.34) !important;
      -webkit-backdrop-filter: blur(24px) saturate(190%) brightness(1.04) !important;
      backdrop-filter: blur(24px) saturate(190%) brightness(1.04) !important;
      border: 1px solid rgba(255, 255, 255, 0.55) !important;
      box-shadow: 0 10px 30px rgba(0, 0, 0, 0.16), 0 2px 6px rgba(0, 0, 0, 0.08),
        inset 0 1px 0 rgba(255, 255, 255, 0.75), inset 0 -1px 0 rgba(255, 255, 255, 0.18) !important;
      transform: translateZ(0);
    }
    [data-pinterest-clean-glass-wrap="true"] { background: transparent !important; box-shadow: none !important; border: 0 !important; }
    html[data-pinterest-clean-glass="true"] body { padding-bottom: calc(env(safe-area-inset-bottom, 0px) + 16px) !important; }
    /* Native Liquid-Glass-Leiste übernimmt: Pinterests eigene Leiste bleibt klickbar für .click(), ist aber unsichtbar. */
    /* Inhalt reicht unter die Statusleiste; obere fixierte Leiste wird um die Safe Area nach unten gesetzt. */
    html[data-pinterest-clean-edge="true"] { padding-top: env(safe-area-inset-top, 0px) !important; box-sizing: border-box; }
    [data-pinterest-clean-top-bar="true"] {
      top: calc(var(--pc-top-shift, 0px) - 10px) !important;
      clip-path: inset(var(--pc-clip, 0px) 0 0 0) !important;
    }
    [data-pinterest-clean-top-bar-hidden="true"] { visibility: hidden !important; }
    /* Merken-Auswahl ("Auf Pinnwand merken"): bildschirmfüllendes Overlay, unterhalb der Dynamic Island als Glas-Fläche. */
    [data-pinterest-clean-overlay="true"] {
      top: var(--pc-top-shift, 0px) !important;
      height: calc(100% - var(--pc-safe-top, 0px)) !important; max-height: calc(100% - var(--pc-safe-top, 0px)) !important;
      border-radius: 28px 28px 0 0 !important; overflow: hidden !important;
      background: rgba(255, 255, 255, 0.58) !important;
      -webkit-backdrop-filter: blur(28px) saturate(190%) !important; backdrop-filter: blur(28px) saturate(190%) !important;
      box-shadow: 0 -8px 30px rgba(0, 0, 0, 0.14), inset 0 1px 0 rgba(255, 255, 255, 0.75) !important;
    }
    [data-pinterest-clean-overlay="true"] :is(div, section, ul, li, header, footer, form, nav):not(button):not([role="button"]) { background-color: transparent !important; }
    /* Liquid-Glass-Popups (Merken-/Board-Auswahl, Drei-Punkte-Menü): kleiner, schwebend, nahe am Knopf oder mittig. */
    [data-pinterest-clean-sheet="true"] { background-color: rgba(0, 0, 0, 0.16) !important; }
    [data-pinterest-clean-sheet-panel="true"] {
      position: fixed !important; right: auto !important; bottom: auto !important; margin: 0 !important;
      box-sizing: border-box !important; overflow-x: hidden !important; overflow-y: auto !important;
      overscroll-behavior: contain; -webkit-overflow-scrolling: touch;
      border-radius: 28px !important;
      background: rgba(255, 255, 255, 0.42) !important;
      -webkit-backdrop-filter: blur(28px) saturate(190%) brightness(1.04) !important;
      backdrop-filter: blur(28px) saturate(190%) brightness(1.04) !important;
      border: 1px solid rgba(255, 255, 255, 0.55) !important;
      box-shadow: 0 14px 40px rgba(0, 0, 0, 0.20), 0 2px 8px rgba(0, 0, 0, 0.10),
        inset 0 1px 0 rgba(255, 255, 255, 0.75), inset 0 -1px 0 rgba(255, 255, 255, 0.18) !important;
      z-index: 2147483000 !important;
    }
    [data-pinterest-clean-sheet-panel="true"] :is(div, section, ul, li, header, footer, form, nav):not(button):not([role="button"]) {
      background-color: transparent !important;
    }
    /* Merken-Hinweis ("Pin gemerkt auf ..."): über der nativen Leiste, als Liquid-Glass-Kapsel. */
    [data-pinterest-clean-toast="true"] {
      border-radius: 26px !important; overflow: hidden !important;
      background: rgba(255, 255, 255, 0.42) !important;
      -webkit-backdrop-filter: blur(28px) saturate(190%) brightness(1.04) !important;
      backdrop-filter: blur(28px) saturate(190%) brightness(1.04) !important;
      border: 1px solid rgba(255, 255, 255, 0.55) !important;
      box-shadow: 0 14px 40px rgba(0, 0, 0, 0.20), 0 2px 8px rgba(0, 0, 0, 0.10),
        inset 0 1px 0 rgba(255, 255, 255, 0.75), inset 0 -1px 0 rgba(255, 255, 255, 0.18) !important;
      color: #111 !important;
    }
    [data-pinterest-clean-toast="true"] * { background-color: transparent !important; color: inherit !important; fill: currentColor; }
    [data-pinterest-clean-toast-block="true"] { visibility: hidden !important; pointer-events: none !important; }
    [data-pinterest-clean-native-hidden="true"] { visibility: hidden !important; pointer-events: none !important; }
    html[data-pinterest-clean-native-bar="true"] body { padding-bottom: calc(env(safe-area-inset-bottom, 0px) + 24px) !important; }
    @media (prefers-color-scheme: dark) {
      [data-pinterest-clean-overlay="true"] { background: rgba(28, 28, 30, 0.58) !important; box-shadow: 0 -8px 30px rgba(0, 0, 0, 0.5), inset 0 1px 0 rgba(255, 255, 255, 0.18) !important; }
      [data-pinterest-clean-toast="true"] {
        background: rgba(28, 28, 30, 0.46) !important; border-color: rgba(255, 255, 255, 0.18) !important;
        color: #fff !important;
        box-shadow: 0 14px 40px rgba(0, 0, 0, 0.55), 0 2px 8px rgba(0, 0, 0, 0.3),
          inset 0 1px 0 rgba(255, 255, 255, 0.22), inset 0 -1px 0 rgba(255, 255, 255, 0.05) !important;
      }
      [data-pinterest-clean-sheet-panel="true"] {
        background: rgba(28, 28, 30, 0.46) !important;
        border-color: rgba(255, 255, 255, 0.18) !important;
        box-shadow: 0 14px 40px rgba(0, 0, 0, 0.55), 0 2px 8px rgba(0, 0, 0, 0.3),
          inset 0 1px 0 rgba(255, 255, 255, 0.22), inset 0 -1px 0 rgba(255, 255, 255, 0.05) !important;
      }
      [data-pinterest-clean-glass-bar="true"] {
        background: rgba(28, 28, 30, 0.38) !important;
        border-color: rgba(255, 255, 255, 0.18) !important;
        box-shadow: 0 10px 30px rgba(0, 0, 0, 0.5), 0 2px 6px rgba(0, 0, 0, 0.3),
          inset 0 1px 0 rgba(255, 255, 255, 0.22), inset 0 -1px 0 rgba(255, 255, 255, 0.05) !important;
      }
    }
    @media (prefers-reduced-transparency: reduce) {
      [data-pinterest-clean-sheet-panel="true"], [data-pinterest-clean-toast="true"], [data-pinterest-clean-overlay="true"] {
        background: Canvas !important; -webkit-backdrop-filter: none !important; backdrop-filter: none !important;
      }
      [data-pinterest-clean-glass-bar="true"] {
        background: Canvas !important; -webkit-backdrop-filter: none !important; backdrop-filter: none !important;
      }
    }
  `;
  // Vorab-Verstecken der Web-Leiste (aus dem letzten Seitenaufbau), damit sie bei einem
  // Neuladen nicht aufblitzt. Das Muster wird streng geprüft.
  try {
    const savedHint = sessionStorage.getItem('pinterestCleanBarHint') || '';
    if (window.webkit?.messageHandlers?.bottomBar && /^(\[data-test-id="[A-Za-z0-9_-]{1,80}"\]|#[A-Za-z][A-Za-z0-9_-]{0,80})$/.test(savedHint)) {
      style.textContent += '\n' + savedHint + ' { visibility: hidden !important; pointer-events: none !important; }\n';
    }
  } catch (_) {}
  const pixel = document.createElement('canvas');
  pixel.width = pixel.height = 1;
  const context = pixel.getContext('2d', { willReadFrequently: true });
  const colourCache = new Map();
  let lastPalette = '';
  let contentReady = false;
  let readinessRoute = location.href;
  let readinessFrame = 0;
  let readinessSignature = '';
  let readinessStableFrames = 0;
  let gridGapCount = 0;
  function rgba(value) {
    if (colourCache.has(value)) return colourCache.get(value);
    const rgb = value.match(/^rgba?\(\s*([\d.]+)[,\s]+([\d.]+)[,\s]+([\d.]+)(?:\s*[,/]\s*([\d.]+))?\s*\)$/);
    if (rgb) {
      const colour = [Number(rgb[1]), Number(rgb[2]), Number(rgb[3]), rgb[4] === undefined ? 1 : Number(rgb[4])];
      if (colourCache.size > 256) colourCache.clear();
      colourCache.set(value, colour);
      return colour;
    }
    context.clearRect(0, 0, 1, 1);
    context.globalAlpha = 1;
    context.fillStyle = value;
    context.fillRect(0, 0, 1, 1);
    const bytes = context.getImageData(0, 0, 1, 1).data;
    const colour = [bytes[0], bytes[1], bytes[2], bytes[3] / 255];
    if (colourCache.size > 256) colourCache.clear();
    colourCache.set(value, colour);
    return colour;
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
  function pageColour() {
    // Page paint and system-bar edge paint are separate: a pin/image at an
    // edge must never become the remembered background behind the WebView.
    const canvas = rgba('Canvas');
    if (!document.documentElement) return canvas.slice(0, 3).map(value => Math.round(value));
    const rootStyle = getComputedStyle(document.documentElement);
    let colour = rgba(rootStyle.backgroundColor).slice();
    if (document.body) {
      const bodyStyle = getComputedStyle(document.body);
      const foreground = rgba(bodyStyle.backgroundColor).slice();
      foreground[3] *= Number(bodyStyle.opacity);
      colour = over(foreground, colour);
    }
    // Root opacity composites the entire html/body group, not just html's
    // own background paint.
    colour[3] *= Number(rootStyle.opacity);
    colour = over(colour, canvas);
    return colour.slice(0, 3).map(value => Math.round(value));
  }
  function checkReadinessRoute() {
    if (readinessRoute === location.href) return;
    readinessRoute = location.href;
    contentReady = false;
    readinessSignature = '';
    readinessStableFrames = 0;
  }
  function reportChrome() {
    if (!context || !config.chromeHandler || innerWidth < 1 || innerHeight < 1) return;
    checkReadinessRoute();
    const palette = { top: edgeColour(0.5), bottom: edgeColour(innerHeight - 0.5), page: pageColour(), ready: contentReady, url: location.href, generation: Number(config.nativeGeneration || 0), documentID };
    const encoded = JSON.stringify(palette);
    if (encoded === lastPalette) return;
    const handler = window.webkit?.messageHandlers?.[config.chromeHandler];
    if (handler) { handler.postMessage(palette); lastPalette = encoded; }
  }
  let chromeQueued = false;
  function scheduleChrome() {
    if (chromeQueued) return;
    chromeQueued = true;
    setTimeout(() => requestAnimationFrame(() => { chromeQueued = false; reportChrome(); }), 80);
  }
  // Native binds this document only after didCommit. Replaying the current
  // palette then also covers a readiness message emitted before that binding.
  window.__pinterestCleanReportChrome = () => { lastPalette = ''; reportChrome(); };
  const advertiserHosts = new Set(['temu.com', 'www.temu.com', 'daellia.com', 'taazur-aldarb.sa', 'sa.arabianoud.com', 'tanatel.com.sa', 'archifol.io']);
  function hasGenericAdMarker(card) {
    for (const link of card.querySelectorAll('a[href]')) {
      try {
        const target = new URL(link.href, location.href);
        if (advertiserHosts.has(target.hostname.toLowerCase())) return true;
        if (target.hostname.toLowerCase() === 'ad.doubleclick.net' && target.pathname.startsWith('/ddm/trackclk/')) return true;
        if (target.searchParams.get('_x_ads_channel') === 'pinterest'
          || target.searchParams.get('_x_vst_scene') === 'adg'
          || target.searchParams.has('adg_ctx')) return true;
      } catch (_) {}
    }
    const footer = card.querySelector('[data-test-id="pinrep-footer"]');
    if (footer && /Sponsored/i.test(footer.textContent || '') && footer.querySelector('a[href]')) return true;
    const ownValues = [card.getAttribute('aria-label'), card.getAttribute('data-test-id'), card.getAttribute('data-testid'), card.getAttribute('data-ad'), card.getAttribute('data-promoted'), card.getAttribute('class')].filter(Boolean).join(' ').toLowerCase();
    if (/\b(sponsored|promoted|advertisement|advertising|promoted-pin|ad-pin)\b/.test(ownValues)) return true;
    const nodes = card.querySelectorAll('[aria-label], [data-test-id], [data-testid], [data-ad], [data-promoted], [class]');
    for (const node of nodes) {
      const values = [node.getAttribute('aria-label'), node.getAttribute('data-test-id'), node.getAttribute('data-testid'), node.getAttribute('data-ad'), node.getAttribute('data-promoted'), node.getAttribute('class')].filter(Boolean).join(' ').toLowerCase();
      if (/\b(sponsored|promoted|advertisement|advertising|promoted-pin|ad-pin)\b/.test(values)) return true;
    }
    return false;
  }
  function continueInBrowser() {
    // Sprachunabhängig: Der Zwischenscreen („Jetzt kannst du loslegen!“ / „Woohoo! You’re ready to go.“)
    // wird an seinen data-test-id-Buttons erkannt, nicht an seinem Text.
    for (const skip of document.querySelectorAll('[data-test-id="skip-app-install-button"]')) {
      let sheet = skip;
      for (let depth = 0; sheet && depth < 10; depth++, sheet = sheet.parentElement) {
        if (!sheet.querySelector('[data-test-id="app-install-button"]')) continue;
        const control = skip.querySelector('button, [role="button"], a') || skip;
        if (control.dataset.pinterestCleanAutoContinued === 'true') return false;
        control.dataset.pinterestCleanAutoContinued = 'true';
        // Kommt der Screen kurz nach dem Neuladen erneut, wird stattdessen der Button geklickt,
        // damit keine Endlosschleife aus Neuladen entsteht.
        let last = 0;
        try { last = Number(sessionStorage.getItem('pinterestCleanContinueAt') || 0); } catch (_) {}
        try { sessionStorage.setItem('pinterestCleanContinueAt', String(Date.now())); } catch (_) {}
        if (Date.now() - last < 15000) { control.click(); return true; }
        window.webkit?.messageHandlers?.[config.continueHandler]?.postMessage('continueInBrowser');
        return true;
      }
    }
    return false;
  }
  const appConversionAttempts = new WeakMap();
  function blockAppConversions() {
    const roots = new Set();
    document.querySelectorAll('[data-test-id="appUpsell-iframe"]').forEach(upsell => {
      // The live app-conversion dialog owns both its sheet and backdrop.
      // mobile-signup-mask is shared with login, so never select it globally.
      const root = upsell.closest('[role="dialog"]') || upsell;
      roots.add(root);
      const dismiss = upsell.querySelector('[data-test-id="appUpsell-continue"] button');
      if (!dismiss || dismiss.disabled) return;
      const attempt = appConversionAttempts.get(dismiss) || { count: 0, next: 0 };
      const now = Date.now();
      if (attempt.count >= 6 || now < attempt.next) return;
      attempt.count++;
      attempt.next = now + 500;
      appConversionAttempts.set(dismiss, attempt);
      // Retry a bounded number of times because markup can arrive before
      // React attaches its close handler. Closing releases Pinterest's modal
      // scroll lock without changing unrelated page or login containers.
      dismiss.click();
      if (attempt.count < 6) setTimeout(schedule, 500);
    });
    return roots;
  }
  const masonryState = new WeakMap();
  const masonryGutters = new WeakMap();
  const searchHeaderState = new WeakMap();
  function stabilizeSearchHeader() {
    for (const tab of document.querySelectorAll('[data-test-id="default-tab"]')) {
      const hero = tab.querySelector('[data-test-id="carousel-bubble-wrapper-slp_immersive_header"]');
      const heroContainer = hero?.closest('[data-test-id="search-story-suggestions-container"]') || hero;
      const active = config.filteringEnabled === true && heroContainer && getComputedStyle(heroContainer).display === 'none';
      let state = searchHeaderState.get(tab);
      if (!active) {
        if (state && tab.style.paddingTop === state.applied) tab.style.paddingTop = state.original;
        searchHeaderState.delete(tab);
        continue;
      }
      const root = tab.closest('[data-layout-shift-boundary-id="PageContainer"]');
      const header = root?.querySelector('[data-test-id="header"]') || tab.querySelector('[data-test-id="header"]');
      if (!header || !tab.getClientRects().length) continue;
      if (!state || tab.style.paddingTop !== state.applied) {
        state = { original: tab.style.paddingTop, applied: tab.style.paddingTop };
        searchHeaderState.set(tab, state);
      }
      const overlap = header.getBoundingClientRect().bottom - tab.getBoundingClientRect().top;
      const desired = overlap > 0 ? `${Math.ceil(Math.max(parseFloat(state.original) || 0, overlap + 8))}px` : state.original;
      if (tab.style.paddingTop !== desired) tab.style.paddingTop = desired;
      state.applied = tab.style.paddingTop;
    }
  }
  const masonryObserved = new Set();
  let layoutPending = false;
  let masonryTopFrame = 0;
  const masonryResize = typeof ResizeObserver === 'function' ? new ResizeObserver(entries => {
    if (document.hidden) { schedule(); return; }
    applyGridLayout(entries.map(entry => entry.target));
    schedule();
  }) : null;
  function gridScrollOwner(element) {
    let owner = element;
    while (owner && !(owner.scrollHeight > owner.clientHeight && /auto|scroll/.test(getComputedStyle(owner).overflowY))) owner = owner.parentElement;
    return owner || document.scrollingElement;
  }
  function masonryPosition(transform) {
    try {
      const matrix = new DOMMatrixReadOnly(transform);
      if (!matrix.is2D || !Number.isFinite(matrix.m41) || !Number.isFinite(matrix.m42)) return null;
      return { x: matrix.m41, y: matrix.m42 };
    } catch (_) { return null; }
  }
  function translatedMasonry(original, y) {
    if (/translateY\(\s*[-+]?\d*\.?\d+px\s*\)/.test(original)) {
      return original.replace(/translateY\(\s*[-+]?\d*\.?\d+px\s*\)/, `translateY(${y}px)`);
    }
    const matrix = new DOMMatrix(original);
    matrix.m42 = y;
    return matrix.toString();
  }
  let visibilityRefreshFrame = 0;
  let dispatchingVisibilityRefresh = false;
  function scheduleVisibilityRefresh() {
    if (visibilityRefreshFrame || document.hidden) return;
    visibilityRefreshFrame = requestAnimationFrame(() => {
      visibilityRefreshFrame = 0;
      // Pinterest decides when to assign lazy sources. A masonry transform can
      // move a card into view after its own scroll callback already ran, so
      // give its visibility observers one coalesced post-layout notification.
      for (const image of document.images) {
        if (!visibleRect(image)) continue;
        if (image.loading === 'lazy') image.loading = 'eager';
        if ((image.currentSrc || image.src) && image.complete && image.naturalWidth > 0 && typeof image.decode === 'function') image.decode().catch(() => {});
      }
      dispatchingVisibilityRefresh = true;
      try {
        window.dispatchEvent(new Event('scroll'));
        document.dispatchEvent(new Event('scroll'));
      } finally { dispatchingVisibilityRefresh = false; }
    });
  }
  function reflowMasonry() {
    let visualChange = false;
    const cards = new Set(document.querySelectorAll('[data-grid-item="true"][role="listitem"]'));
    for (const card of masonryObserved) {
      if (cards.has(card)) continue;
      const state = masonryState.get(card);
      if (state && card.style.transform === state.applied && state.applied !== state.original) {
        card.style.transform = state.original;
        visualChange = true;
      }
      card.removeAttribute('data-pinterest-clean-masonry');
      masonryResize?.unobserve(card);
      masonryObserved.delete(card);
      masonryState.delete(card);
    }
    const groups = new Map();
    const visible = [];
    gridGapCount = 0;
    for (const card of cards) {
      const current = card.style.transform;
      const list = card.closest('[role="list"]') || card.parentElement;
      const width = list.clientWidth;
      const identity = card.getAttribute('data-item-index') || card.getAttribute('data-index') || card.getAttribute('data-test-pin-id')
        || card.querySelector('[data-test-pin-id]')?.getAttribute('data-test-pin-id') || '';
      let state = masonryState.get(card);
      const stableOrigin = state?.managed === true && current === state.applied
        && state.route === location.href && state.width === width && state.identity === identity;
      // Pinterest owns the baseline. A new transform means its virtualizer
      // moved/reused the cell, so never reapply a stale cached position.
      if (!state || current !== state.applied) {
        state = { original: current, applied: current, height: state?.height || 0 };
        masonryState.set(card, state);
      }
      state.route = location.href;
      state.width = width;
      state.identity = identity;
      if (!current || current === 'none') continue;
      const position = masonryPosition(state.original);
      if (!position) continue;
      const height = card.offsetHeight || parseFloat(card.style.height) || state.height;
      if (height > 0) state.height = height;
      if (!masonryObserved.has(card)) { masonryObserved.add(card); masonryResize?.observe(card); }
      const hidden = card.getAttribute('data-pinterest-clean-hidden') === 'true' || getComputedStyle(card).display === 'none';
      if (!groups.has(list)) groups.set(list, []);
      const item = { card, state, ...position, height: state.height, hidden, stableOrigin };
      groups.get(list).push(item);
      const rect = card.getBoundingClientRect();
      if (!hidden && rect.bottom > 0 && rect.top < innerHeight) visible.push({ card, top: rect.top });
    }
    const anchor = visible.sort((a, b) => a.top - b.top)[0];
    const scroller = gridScrollOwner(anchor?.card.parentElement);
    const preserveAnchor = anchor && scroller && scroller.scrollTop > 0;
    for (const [list, items] of groups) {
      const columns = [];
      for (const item of items) {
        let column = columns.find(column => Math.abs(column[0].x - item.x) < 2);
        if (!column) { column = []; columns.push(column); }
        column.push(item);
      }
      columns.forEach(column => column.sort((a, b) => a.y - b.y));
      // Estimate the actual small card gutter across the whole grid, so a
      // column containing only a reserved ad gap can borrow a measured gutter
      // from an intact neighbouring column. Never use a large vacant span as
      // the gutter. Independent lists (headers/sections included) stay apart.
      const gaps = columns.flatMap(column => column.slice(1).map((item, index) => {
        const before = column[index];
        return before.height > 0 ? item.y - before.y - before.height : -1;
      })).filter(gap => gap >= 0 && gap <= 32);
      const cachedGutter = masonryGutters.get(list);
      const gap = gaps.length ? Math.min(...gaps) : cachedGutter?.route === location.href ? cachedGutter.gap : 1;
      if (gaps.length) masonryGutters.set(list, { route: location.href, gap });
      const owner = gridScrollOwner(list);
      const listRect = list.getBoundingClientRect();
      const ownerRect = owner === document.scrollingElement ? { top: 0, bottom: innerHeight } : owner?.getBoundingClientRect();
      // Reserved first slots may have no mounted node at all. Only infer a
      // zero origin when this grid's start is visible in an unscrolled owner;
      // an offscreen grid or virtualized mid-feed range keeps its source y.
      const startsAtGridTop = owner && owner.scrollTop <= 1 && ownerRect
        && listRect.top >= Math.max(0, ownerRect.top) - 1
        && listRect.top < Math.min(innerHeight, ownerRect.bottom) && listRect.bottom > 0;
      for (const column of columns) {
        // A virtualizer may mount only a mid-feed window. Preserve its source
        // origin, but pack every visible cell after it consecutively. At the
        // grid's initial range, leading reserved/hidden slots also collapse.
        const firstVisible = column.find(item => !item.hidden && item.height > 0);
        const preserved = firstVisible?.stableOrigin ? masonryPosition(firstVisible.state.applied) : null;
        // A mere scroll must not undo a known packed origin. A source change,
        // identity reuse, route/width change, or genuinely new mounted range
        // invalidates that local mapping and falls back to the native origin.
        let nextY = startsAtGridTop ? 0 : preserved?.y ?? column[0].y;
        let lastKnownBottom = null;
        for (const [index, item] of column.entries()) {
          const managed = config.filteringEnabled === true && item.height > 0;
          if (managed) {
            if (item.card.getAttribute('data-pinterest-clean-masonry') !== 'true') item.card.setAttribute('data-pinterest-clean-masonry', 'true');
          } else item.card.removeAttribute('data-pinterest-clean-masonry');
          const packedY = managed && !item.hidden ? nextY : item.y;
          const desired = packedY === item.y ? item.state.original : translatedMasonry(item.state.original, packedY);
          if (item.card.style.transform !== desired) {
            item.card.style.transform = desired;
            visualChange = true;
          }
          item.state.applied = item.card.style.transform;
          item.state.appliedStyle = item.card.getAttribute('style');
          item.state.managed = managed;
          if (item.hidden) continue;
          if (item.height <= 0) {
            // Unmeasured placeholders define a source boundary; do not stack
            // resolved neighbours on top of a card whose height is unknown.
            nextY = column[index + 1]?.y ?? item.y;
            continue;
          }
          const gapStart = lastKnownBottom === null ? startsAtGridTop ? 0 : null : lastKnownBottom + gap;
          const viewportTop = Math.max(0, ownerRect?.top || 0);
          const viewportBottom = Math.min(innerHeight, ownerRect?.bottom ?? innerHeight);
          // Only unresolved gaps intersecting this viewport can hold initial
          // readiness. Unknown far-offscreen placeholders are irrelevant.
          if (gapStart !== null && packedY - gapStart > 1
            && listRect.top + packedY > viewportTop && listRect.top + gapStart < viewportBottom) gridGapCount++;
          lastKnownBottom = packedY + item.height;
          nextY = lastKnownBottom + gap;
        }
      }
    }
    // Keep Pinterest's virtualized list height: rendered cells alone do not
    // describe its offscreen extent. Preserve the user's visible anchor.
    if (preserveAnchor && anchor.card.isConnected) {
      const delta = anchor.card.getBoundingClientRect().top - anchor.top;
      if (Math.abs(delta) > 0.5) scroller.scrollTop += delta;
    }
    if (visualChange) scheduleVisibilityRefresh();
  }
  function shouldHideGridCard(card) {
    if (config.filteringEnabled !== true) return false;
    for (const rule of cosmetics) {
      try { if (card.matches(rule.selector) || card.querySelector(rule.selector)) return true; } catch (_) {}
    }
    for (const rule of rules) {
      let containers;
      try {
        containers = card.matches(rule.container) ? [card] : card.querySelectorAll(rule.container);
      } catch (_) { continue; }
      for (const container of containers) {
        let labels;
        try { labels = rule.label === ':scope' ? [container] : container.querySelectorAll(rule.label); } catch (_) { continue; }
        for (const label of labels) {
          const text = rule.pseudo ? getComputedStyle(label, rule.pseudo).content : label.textContent;
          if (rule.regex.test(text || '')) return true;
        }
      }
    }
    return hasGenericAdMarker(card);
  }
  function applyGridLayout(affected) {
    layoutPending = true;
    let visibilityChanged = false;
    try {
      for (const card of affected) {
        if (!card.isConnected || !card.matches('[data-grid-item="true"]')) continue;
        if (shouldHideGridCard(card)) {
          if (card.getAttribute('data-pinterest-clean-hidden') !== 'true') {
            card.setAttribute('data-pinterest-clean-hidden', 'true');
            visibilityChanged = true;
          }
        } else if (card.hasAttribute('data-pinterest-clean-hidden')) {
          card.removeAttribute('data-pinterest-clean-hidden');
          visibilityChanged = true;
        }
      }
      // MutationObserver runs before the browser paints the external change.
      // Only affected cells need reclassification; full rule scans stay idle
      // batched. Repack immediately so even active scrolling shows no flash.
      reflowMasonry();
      if (window.__pinterestCleanFilterDebug) window.__pinterestCleanFilterDebug = Object.freeze({
        ...window.__pinterestCleanFilterDebug,
        gridGapCount,
        hiddenMatches: document.querySelectorAll('[data-pinterest-clean-hidden="true"]').length
      });
    } finally { layoutPending = false; }
    if (visibilityChanged) scheduleVisibilityRefresh();
    scheduleReadiness();
  }
  function scheduleMasonryAtTop(event) {
    const target = event.target === document ? document.scrollingElement : event.target;
    if (!target || target.scrollTop > 1 || masonryTopFrame || !masonryObserved.size) return;
    masonryTopFrame = requestAnimationFrame(() => {
      masonryTopFrame = 0;
      reflowMasonry();
      if (window.__pinterestCleanFilterDebug) window.__pinterestCleanFilterDebug = Object.freeze({
        ...window.__pinterestCleanFilterDebug,
        gridGapCount
      });
    });
  }
  let queued = false;
  let lastScrollAt = -Infinity;
  let scanCount = 0;
  let maxScanMilliseconds = 0;
  const imageReadiness = new WeakMap();
  function visibleRect(element) {
    const rect = element.getBoundingClientRect();
    return rect.width > 0 && rect.height > 0 && rect.bottom > 0 && rect.top < innerHeight && rect.right > 0 && rect.left < innerWidth
      && getComputedStyle(element).visibility !== 'hidden' ? rect : null;
  }
  function hasUsableContent() {
    // A bare logo or app-install interstitial is not the first useful page.
    for (const loading of document.querySelectorAll('[aria-busy="true"], [role="progressbar"], [data-test-id="spinner"]')) {
      // Media timelines are permanent progress controls, not page-loading
      // indicators. Explicit busy/spinner states still hold readiness.
      if (loading.matches('[role="progressbar"]') && !loading.matches('[aria-busy="true"], [data-test-id="spinner"]')
        && loading.closest('video, audio, [data-test-id*="video" i], [data-test-id*="player" i], [data-test-id*="playback" i], [aria-label*="video" i], [aria-label*="playback" i]')) continue;
      if (visibleRect(loading)) return false;
    }
    for (const skip of document.querySelectorAll('[data-test-id="skip-app-install-button"]')) {
      if (visibleRect(skip)) return false;
    }
    for (const card of document.querySelectorAll('[data-grid-item="true"]')) {
      if (visibleRect(card) && (card.querySelector('img, video, a[href], button') || (card.textContent || '').trim())) return true;
    }
    for (const element of document.querySelectorAll('[data-test-id="pin-closeup"] img, [data-test-id="pin-closeup-image"], input[type="email"], input[type="password"], input[autocomplete="username"], [data-test-id="email-signup-button"], [data-test-id="login-button"]')) {
      if (visibleRect(element)) return true;
    }
    for (const form of document.querySelectorAll('form')) {
      if (visibleRect(form) && [...form.querySelectorAll('input:not([type="hidden"]), textarea')].some(visibleRect)) return true;
    }
    if (/^\/search(?:\/|$)/.test(location.pathname)) {
      for (const input of document.querySelectorAll('input[type="search"], input[placeholder]')) if (visibleRect(input)) return true;
    }
    for (const heading of document.querySelectorAll('main h1, [role="main"] h1')) {
      const text = (heading.textContent || '').trim();
      if (visibleRect(heading) && text && !/^pinterest[.!]?$/i.test(text) && !/woohoo/i.test(text)) return true;
    }
    return false;
  }
  function visibleImagesSettled() {
    let settled = true;
    for (const image of document.images) {
      if (!visibleRect(image)) continue;
      if (!image.complete) { settled = false; continue; }
      // A completed failed image is settled too: waiting cannot repair it.
      if (!image.naturalWidth || typeof image.decode !== 'function') continue;
      const source = image.currentSrc || image.src;
      let state = imageReadiness.get(image);
      if (!state || state.source !== source) {
        state = { source, settled: false };
        imageReadiness.set(image, state);
        image.decode().catch(() => {}).then(() => {
          state.settled = true;
          if (imageReadiness.get(image) === state) scheduleReadiness();
        });
      }
      if (!state.settled) settled = false;
    }
    return settled;
  }
  function initialLayoutSignature() {
    // Geometry only; this stays in memory and never captures pin/account text.
    const geometry = [innerWidth, innerHeight, gridGapCount];
    const nodes = document.querySelectorAll('[data-grid-item="true"], main, [role="main"], form, input, img');
    let count = 0;
    for (const node of nodes) {
      const rect = visibleRect(node);
      if (!rect) continue;
      geometry.push(Math.round(rect.x * 2), Math.round(rect.y * 2), Math.round(rect.width * 2), Math.round(rect.height * 2));
      if (++count >= 64) break;
    }
    return geometry.join(',');
  }
  function scheduleReadiness() {
    checkReadinessRoute();
    if (contentReady || readinessFrame || document.hidden) return;
    readinessFrame = requestAnimationFrame(() => {
      readinessFrame = 0;
      checkReadinessRoute();
      // Native also waits for didFinish. Here we wait for a completed filter
      // scan and decoded visible images, then require two stable paint frames.
      if (queued || layoutPending || (config.filteringEnabled === true && gridGapCount > 0) || document.readyState === 'loading' || !hasUsableContent() || !visibleImagesSettled()) {
        readinessSignature = '';
        readinessStableFrames = 0;
        return;
      }
      const signature = initialLayoutSignature();
      readinessStableFrames = signature === readinessSignature ? readinessStableFrames + 1 : 1;
      readinessSignature = signature;
      if (readinessStableFrames < 2) { scheduleReadiness(); return; }
      contentReady = true;
      if (window.__pinterestCleanFilterDebug) window.__pinterestCleanFilterDebug = Object.freeze({ ...window.__pinterestCleanFilterDebug, ready: true });
      reportChrome();
    });
  }
  // Findet die fixierte untere Navigationsleiste ohne feste Selektoren (Pinterest ändert sein
  // Markup häufig): Das oberste fixierte, breite, flache Element am unteren Rand mit mehreren
  // Bedienelementen bekommt den Glas-Look. Dialoge/Sheets werden ausgeschlossen.
  const GLASS_BAR = 'data-pinterest-clean-glass-bar';
  const GLASS_WRAP = 'data-pinterest-clean-glass-wrap';
  let glassBar = null;
  let glassBarCheckedAt = 0;
  const interactiveSelector = 'a[href], button, [role="button"], [role="tab"], [role="link"]';
  function clearGlassBar() {
    if (glassBar) {
      glassBar.removeAttribute(GLASS_BAR);
      glassBar.querySelectorAll('[' + GLASS_WRAP + ']').forEach(el => el.removeAttribute(GLASS_WRAP));
    }
    glassBar = null;
    document.documentElement.removeAttribute('data-pinterest-clean-glass');
  }
  function isGlassBarCandidate(el, alreadyMarked) {
    if (!(el instanceof HTMLElement) || el === document.body || el === document.documentElement) return false;
    if (el.closest('[role="dialog"], [aria-modal="true"], dialog')) return false;
    const position = getComputedStyle(el).position;
    if (position !== 'fixed' && position !== 'sticky') return false;
    const rect = el.getBoundingClientRect();
    if (rect.width < innerWidth * 0.25 || rect.height < 36 || rect.height > 140) return false;
    if (!alreadyMarked && rect.bottom < innerHeight - 140) return false;
    return el.querySelectorAll(interactiveSelector).length >= 2;
  }
  function updateGlassBar(force) {
    const now = performance.now();
    if (!force && now - glassBarCheckedAt < 250) return;
    glassBarCheckedAt = now;
    if (glassBar && (!glassBar.isConnected || !isGlassBarCandidate(glassBar, true))) clearGlassBar();
    if (glassBar) return;
    const adopt = hit => {
      for (let el = hit; el && el !== document.body; el = el.parentElement) {
        if (!isGlassBarCandidate(el, false)) continue;
        glassBar = el;
        el.setAttribute(GLASS_BAR, 'true');
        // Einzelne Wrapper-Ebenen transparent schalten, damit das Glas nicht überdeckt wird.
        let wrap = el;
        for (let depth = 0; depth < 3 && wrap.children.length === 1; depth++) {
          wrap = wrap.children[0];
          if (wrap.matches(interactiveSelector)) break;
          wrap.setAttribute(GLASS_WRAP, 'true');
        }
        document.documentElement.setAttribute('data-pinterest-clean-glass', 'true');
        return true;
      }
      return false;
    };
    // Pinterests Leiste schwebt als einzelne Kacheln mit Abstand zum Rand: deshalb mehrere
    // Höhen und Positionen abtasten, nicht nur die Mitte ganz unten.
    for (const offset of [28, 56, 84, 4]) {
      for (const fraction of [0.5, 0.4, 0.6, 0.3, 0.7, 0.2, 0.8]) {
        let stack = [];
        try { stack = document.elementsFromPoint(innerWidth * fraction, innerHeight - offset); } catch (_) {}
        for (const hit of stack) { if (adopt(hit)) return; }
      }
    }
    try {
      for (const el of document.querySelectorAll('nav, footer, [role="navigation"], [role="tablist"], [data-test-id*="nav" i]')) {
        if (adopt(el)) return;
      }
    } catch (_) {}
  }
  // ---- Native Liquid-Glass-Leiste ----
  // Die gefundene Web-Leiste wird nativ gespiegelt (UIGlassEffect). Taps der nativen Leiste
  // lösen .click() auf dem passenden Original-Element aus; so bleibt jede Pinterest-Funktion erhalten.
  const BAR_HANDLER = 'bottomBar';
  const NATIVE_HIDDEN = 'data-pinterest-clean-native-hidden';
  let barItems = [];
  let barSignature = '';
  let barSyncedAt = 0;
  let barEmptyTimer = 0;
  let barUrgentAt = 0;
  function barHandler() { return window.webkit?.messageHandlers?.[BAR_HANDLER] || null; }
  function isVisibleBox(el) {
    const box = el.getBoundingClientRect();
    return box.width > 4 && box.height > 4;
  }
  function barLabelOf(el) {
    let label = el.getAttribute('aria-label') || el.getAttribute('title') || '';
    if (!label) label = (el.textContent || '').replace(/\s+/g, ' ').trim();
    if (!label) {
      const hint = el.querySelector('img[alt], svg[aria-label], svg title');
      if (hint) label = hint.getAttribute('alt') || hint.getAttribute('aria-label') || hint.textContent || '';
    }
    return String(label).trim().slice(0, 28);
  }
  function barHrefOf(el) {
    const link = el.closest('a[href]') || el.querySelector('a[href]');
    if (!link) return '';
    try { return new URL(link.href, location.href).pathname.slice(0, 120); } catch (_) { return ''; }
  }
  // Profilbild (Avatar) des Eintrags, falls vorhanden; nur Pinterest-Bild-Hosts.
  function barAvatarOf(el) {
    const img = el.querySelector('img[src]');
    if (!img || !img.complete || img.naturalWidth < 8) return '';
    const box = img.getBoundingClientRect();
    if (box.width < 12 || Math.abs(box.width - box.height) > 4) return '';
    const source = img.currentSrc || img.src || '';
    return /^https:\/\/[^/]*pinimg\.com\//.test(source) ? source.slice(0, 300) : '';
  }
  function isMarkedSelected(el) {
    for (const name of ['aria-current', 'aria-selected', 'aria-pressed']) {
      const own = el.getAttribute(name);
      const inner = el.querySelector('[' + name + ']');
      const value = own || (inner ? inner.getAttribute(name) : null);
      if (value && value !== 'false') return true;
    }
    return false;
  }
  function normalisePath(path) {
    const value = String(path || '/');
    return value.length > 1 ? value.replace(/\/+$/, '') : value;
  }
  function selectByPath(hrefs) {
    const current = normalisePath(location.pathname);
    const result = hrefs.map(() => false);
    let best = -1;
    let bestLength = -1;
    hrefs.forEach((href, index) => {
      if (!href) return;
      const target = normalisePath(href);
      const matches = target === current || (target.length > 1 && current.startsWith(target + '/'));
      if (matches && target.length > bestLength) { best = index; bestLength = target.length; }
    });
    if (best >= 0) result[best] = true;
    return result;
  }
  function collectBarItems(bar) {
    const nodes = Array.from(bar.querySelectorAll(interactiveSelector)).filter(isVisibleBox);
    const outer = nodes.filter(node => !nodes.some(other => other !== node && other.contains(node)));
    return outer.slice(0, 6);
  }
  function reportBar(items) {
    const handler = barHandler();
    if (!handler) return;
    if (items.length) { clearTimeout(barEmptyTimer); barEmptyTimer = 0; }
    const signature = JSON.stringify(items);
    if (signature === barSignature) return;
    barSignature = signature;
    try { handler.postMessage({ items }); } catch (_) {}
  }
  // Beim Seitenwechsel fehlt die Leiste für einen Moment: Die native Leiste bleibt stehen
  // und verschwindet erst, wenn sie wirklich nicht wieder auftaucht.
  function reportBarEmptyLater() {
    if (barEmptyTimer) return;
    barEmptyTimer = setTimeout(() => {
      barEmptyTimer = 0;
      if (!(glassBar && glassBar.isConnected)) reportBar([]);
    }, 450);
  }
  function releaseNativeBar() {
    document.querySelectorAll('[' + NATIVE_HIDDEN + ']').forEach(el => el.removeAttribute(NATIVE_HIDDEN));
    document.documentElement.removeAttribute('data-pinterest-clean-native-bar');
    barItems = [];
  }
  function rememberBarHint(bar) {
    // Erlaubt, die Web-Leiste beim nächsten Seitenaufbau schon vor der Erkennung zu verstecken.
    const testId = bar.getAttribute('data-test-id');
    const id = bar.getAttribute('id');
    let hint = '';
    if (testId && /^[A-Za-z0-9_-]{1,80}$/.test(testId)) hint = '[data-test-id="' + testId + '"]';
    else if (id && /^[A-Za-z][A-Za-z0-9_-]{0,80}$/.test(id)) hint = '#' + id;
    try { if (hint) sessionStorage.setItem('pinterestCleanBarHint', hint); } catch (_) {}
  }
  function syncNativeBar(force) {
    if (!barHandler()) return;
    const now = performance.now();
    if (!force && now - barSyncedAt < 150) return;
    barSyncedAt = now;
    if (!glassBar || !glassBar.isConnected) { releaseNativeBar(); reportBarEmptyLater(); return; }
    const nodes = collectBarItems(glassBar);
    if (nodes.length < 3) { releaseNativeBar(); reportBarEmptyLater(); return; }
    // Sofort verstecken, bevor irgendetwas gemalt wird.
    if (glassBar.getAttribute(NATIVE_HIDDEN) !== 'true') glassBar.setAttribute(NATIVE_HIDDEN, 'true');
    document.documentElement.setAttribute('data-pinterest-clean-native-bar', 'true');
    barItems = nodes;
    const hrefs = nodes.map(barHrefOf);
    let selected = nodes.map(isMarkedSelected);
    if (!selected.some(Boolean)) selected = selectByPath(hrefs);
    reportBar(nodes.map((node, index) => ({
      label: barLabelOf(node), href: hrefs[index], selected: selected[index], image: barAvatarOf(node)
    })));
    rememberBarHint(glassBar);
  }
  // Wird direkt im MutationObserver aufgerufen (noch vor dem nächsten Malen), damit eine neu
  // aufgebaute Pinterest-Leiste nie auch nur kurz sichtbar ist.
  function urgentBarCheck() {
    if (!barHandler()) return;
    const now = performance.now();
    if (now - barUrgentAt < 120) return;
    barUrgentAt = now;
    updateGlassBar(true);
    syncNativeBar(true);
  }
  window.__pinterestCleanTapBar = index => {
    const target = barItems[index];
    if (!target || !target.isConnected) { updateGlassBar(true); syncNativeBar(true); return false; }
    target.click();
    // Kein erzwungenes Neuladen: Pinterest wechselt die Seite selbst (auch wenn es etwas dauert).
    setTimeout(() => { barSignature = ''; schedule(); }, 500);
    return true;
  };
  // ---- Inhalt unter der Statusleiste ----
  const EDGE_ATTR = 'data-pinterest-clean-edge';
  const TOP_BAR_ATTR = 'data-pinterest-clean-top-bar';
  let edgeProbe = null;
  function safeTopInset() {
    if (!edgeProbe) {
      edgeProbe = document.createElement('div');
      edgeProbe.style.cssText = 'position:fixed;top:0;left:0;width:0;height:env(safe-area-inset-top,0px);visibility:hidden;pointer-events:none;';
    }
    if (!edgeProbe.isConnected) document.documentElement.appendChild(edgeProbe);
    return edgeProbe.getBoundingClientRect().height;
  }
  let layoutProbe = null;
  // Höhe des Layout-Viewports (position:fixed). Sie ist größer als innerHeight, weil der WebView
  // die obere Safe Area nur als Content-Inset führt.
  function layoutHeight() {
    if (!layoutProbe) {
      layoutProbe = document.createElement('div');
      layoutProbe.style.cssText = 'position:fixed;top:0;bottom:0;left:0;width:0;visibility:hidden;pointer-events:none;';
    }
    if (!layoutProbe.isConnected) document.documentElement.appendChild(layoutProbe);
    const height = layoutProbe.getBoundingClientRect().height;
    return height > 0 ? height : innerHeight;
  }
  function bottomInset() {
    const value = parseFloat(document.documentElement.style.getPropertyValue('--pc-safe-bottom'));
    return value >= 0 ? value : 34;
  }
  let lastTapAt = 0, saveTapAt = 0;
  // Versatz, den native.js-Kopfzeilen brauchen (0 in Ruhe, bis zur Safe Area beim Scrollen), siehe pushTopShift.
  function topShift() {
    const value = parseFloat(document.documentElement.style.getPropertyValue('--pc-top-shift'));
    return value >= 0 ? value : 0;
  }
  // Bildschirm-y = Client-y + screenOffset(): Der Layout-Ursprung liegt in Ruhe unter der Dynamic Island.
  function screenOffset() { return Math.max(0, topInset() - topShift()); }
  function topInset() {
    const value = parseFloat(document.documentElement.style.getPropertyValue('--pc-safe-top'));
    return value > 0 ? value : safeTopInset();
  }
  let topBarTimer = 0, topBarScanAt = 0, lastFullTopScan = 0;
  function scheduleTopBars() {
    if (topBarTimer) return;
    const wait = Math.max(0, 90 - (performance.now() - topBarScanAt));
    topBarTimer = setTimeout(() => { topBarTimer = 0; topBarScanAt = performance.now(); updateTopBars(); }, wait);
  }
  // Fixierte/klebende Kopfzeilen (Pinnwand-Titel mit Zurück-Pfeil, Kategorien beim Hochscrollen) liegen
  // beim Scrollen am Bildschirmrand, also hinter der Dynamic Island. Sie werden markiert und per CSS
  // um die Safe Area nach unten gesetzt.
  function updateTopBars() {
    if (document.documentElement.hasAttribute(EDGE_ATTR)) document.documentElement.removeAttribute(EDGE_ATTR);
    const inset = topInset();
    if (!document.body || inset < 1) return;
    const hits = [];
    const fullScan = performance.now() - lastFullTopScan > 700;
    if (fullScan) lastFullTopScan = performance.now();
    for (const fraction of (fullScan ? [0.1, 0.5, 0.9, 0.3, 0.7] : [])) {
      for (const y of [3, inset * 0.5, inset - 4]) {
        try { hits.push(...document.elementsFromPoint(innerWidth * fraction, y)); } catch (_) {}
      }
    }
    const seen = new Set();
    for (const hit of hits) {
      if (hit.closest('[role="dialog"], [aria-modal="true"], dialog, [data-pinterest-clean-sheet-panel], [data-pinterest-clean-overlay], [data-pinterest-clean-toast-host], [' + GLASS_BAR + ']')) continue;
      let best = null;
      for (let el = hit; el && el !== document.body && el !== document.documentElement; el = el.parentElement) {
        const position = getComputedStyle(el).position;
        if (position !== 'fixed' && position !== 'sticky') continue;
        const box = el.getBoundingClientRect();
        if (box.width < innerWidth * 0.5 || box.height < 28 || box.height > 260 || box.top > inset - 1 || box.bottom < 8) continue;
        best = el;
      }
      if (!best || seen.has(best)) continue;
      seen.add(best);
      if (!best.hasAttribute(TOP_BAR_ATTR)) best.setAttribute(TOP_BAR_ATTR, 'true');
    }
    // Markierte Leisten: Ist eine Leiste (z. B. die Kategorien) weggeschoben, darf sie nicht in den Bereich
    // der Dynamic Island hineinragen. Dort soll nur der Blur des Feeds zu sehen sein.
    let moving = false;
    const shift = Math.max(0, topShift() - 10);
    document.querySelectorAll('[' + TOP_BAR_ATTR + ']').forEach(el => {
      const box = el.getBoundingClientRect();
      const hidden = el.hasAttribute('data-pinterest-clean-top-bar-hidden');
      const nowHidden = box.height < 1 || box.bottom <= shift + 2;
      if (nowHidden && !hidden) el.setAttribute('data-pinterest-clean-top-bar-hidden', 'true');
      else if (!nowHidden && hidden) el.removeAttribute('data-pinterest-clean-top-bar-hidden');
      const clip = Math.max(0, Math.min(box.height, shift - box.top));
      if (clip > 0.5 || el.style.getPropertyValue('--pc-clip')) el.style.setProperty('--pc-clip', Math.round(clip) + 'px');
      if (box.top < shift - 1 && box.bottom > shift + 2) moving = true;
    });
    // Läuft Pinterests Ein-/Ausblend-Animation gerade, schnell erneut prüfen.
    if (moving) setTimeout(scheduleTopBars, 40);
  }
  function updateTopEdge() { updateTopBars(); }
  // ---- Liquid-Glass-Popups ----
  // Merken-/Board-Auswahl und Drei-Punkte-Menü werden als kleines, schwebendes Glas-Fenster
  // dargestellt: neben dem zuletzt angetippten Knopf, sonst mittig.
  const SHEET_ROOTS = '[role="dialog"], [role="menu"], [aria-modal="true"], [data-test-id*="flyout" i], [data-test-id*="popover" i], [data-test-id*="bottomsheet" i], [data-test-id*="modal" i], [data-test-id*="picker" i], [data-test-id*="boardselect" i], [data-test-id*="board-select" i]';
  let lastAnchor = null;
  const sheetAnchors = new WeakMap();
  const sheetHeights = new WeakMap();
  function rememberAnchor(event) {
    lastTapAt = performance.now();
    if (performance.now() - saveTapAt < 25000) [400, 1000, 2000, 3500].forEach(delay => setTimeout(schedule, delay));
    if (event.target instanceof Element && event.target.closest('[data-pinterest-clean-overlay], [role="dialog"]') && performance.now() - saveTapAt < 25000) saveTapAt = performance.now();
    if (event.target instanceof Element) {
      const tapped = event.target.closest('button, [role="button"], a, [tabindex]');
      const text = tapped ? ((tapped.getAttribute('aria-label') || '') + ' ' + (tapped.textContent || '')).slice(0, 80) : '';
      if (/save|speicher|merk|сохран|enregistr|guardar|salva/i.test(text) && !tapped.closest('[data-pinterest-clean-overlay]')) saveTapAt = performance.now();
    }
    if (performance.now() - saveTapAt < 12000) [500, 1300, 2500].forEach(delay => setTimeout(() => overlaySnapshot('tap+' + delay), delay));
    const target = event.target instanceof Element ? event.target.closest('button, [role="button"], a, [tabindex]') : null;
    if (!target || target.closest(SHEET_ROOTS)) return;
    const box = target.getBoundingClientRect();
    if (box.width < 4 || box.height < 4) return;
    const label = ((target.getAttribute('aria-label') || '') + ' ' + (target.textContent || '')).slice(0, 80);
    lastAnchor = { left: box.left, top: box.top, width: box.width, height: box.height, at: performance.now(),
      save: /save|speicher|merk|сохран|enregistr|guardar|salva/i.test(label) };
    // Popups und Hinweise erscheinen kurz nach dem Tippen, oft ohne dass sich die Seite sonst ändert.
    [250, 700, 1500, 2600].forEach(delay => setTimeout(schedule, delay));
  }
  function findSheetPanel(root) {
    const vw = innerWidth, vh = innerHeight;
    const fullScreen = box => box.width >= vw * 0.98 && box.height >= vh * 0.95;
    const usable = el => {
      const box = el.getBoundingClientRect();
      return box.width >= 160 && box.height >= 60 && !fullScreen(box);
    };
    const opaque = el => rgba(getComputedStyle(el).backgroundColor)[3] >= 0.5;
    if (usable(root) && opaque(root)) return root;
    const queue = Array.from(root.children).map(el => [el, 1]);
    let visited = 0;
    while (queue.length && visited++ < 80) {
      const [el, depth] = queue.shift();
      if (usable(el) && opaque(el)) return el;
      if (depth < 5) for (const child of el.children) queue.push([child, depth + 1]);
    }
    // Letzter Ausweg: der Container selbst (auch bildschirmfüllend) wird zum schwebenden Glas-Fenster.
    return root.getBoundingClientRect().height >= 60 ? root : null;
  }
  function placeSheet(panel) {
    const vw = innerWidth, vh = layoutHeight();
    const margin = 12, bottomReserve = 92;
    // Oben immer unterhalb der Dynamic Island/Statusleiste bleiben (plus Luft), egal wie WebKit die Safe Area meldet.
    const topReserve = Math.max(margin, safeTopInset() + 10);
    const width = Math.min(340, vw - margin * 2);
    const maxHeight = Math.max(160, Math.min(vh * 0.6, vh - topReserve - bottomReserve));
    panel.style.setProperty('width', width + 'px', 'important');
    panel.style.setProperty('max-width', width + 'px', 'important');
    panel.style.setProperty('max-height', maxHeight + 'px', 'important');
    panel.style.setProperty('height', 'auto', 'important');
    const height = Math.min(panel.getBoundingClientRect().height, maxHeight);
    const anchor = sheetAnchors.get(panel);
    let x = (vw - width) / 2;
    let y = Math.max(topReserve, topReserve + (vh - topReserve - bottomReserve - height) / 2);
    if (anchor) {
      x = Math.min(Math.max(margin, anchor.left + anchor.width / 2 - width / 2), vw - width - margin);
      const below = vh - bottomReserve - (anchor.top + anchor.height) - 8;
      const above = anchor.top - topReserve - 8;
      if (below >= height) y = anchor.top + anchor.height + 8;
      else if (above >= height) y = anchor.top - 8 - height;
    }
    y = Math.min(Math.max(y, topReserve), Math.max(topReserve, vh - bottomReserve - height));
    panel.style.setProperty('left', Math.round(x) + 'px', 'important');
    panel.style.setProperty('top', Math.round(y) + 'px', 'important');
    // Liegt ein Vorfahre mit Transform darüber, ist „fixed“ relativ zu ihm: Abweichung ausgleichen,
    // statt Pinterests Elemente zu verändern.
    const placed = panel.getBoundingClientRect();
    const dx = x - placed.left, dy = y - placed.top;
    if (Math.abs(dx) > 1 || Math.abs(dy) > 1) {
      panel.style.setProperty('left', Math.round(x + dx) + 'px', 'important');
      panel.style.setProperty('top', Math.round(y + dy) + 'px', 'important');
    }
    sheetHeights.set(panel, height);
  }
  // Auswahl "Auf welche Pinnwand?" nach dem Tippen auf Merken: erscheint nicht immer als Dialog. Ein hohes,
  // fixiertes Element in der Bildschirmmitte, kurz nach dem Tippen, wird dann wie ein Popup behandelt.
  function findUnnamedSaveSheet() {
    if (!lastAnchor || !lastAnchor.save || performance.now() - lastAnchor.at > 6000) return null;
    if (document.querySelector('[data-pinterest-clean-sheet-panel]')) return null;
    for (const [fx, fy] of [[0.5, 0.5], [0.5, 0.75], [0.5, 0.3], [0.5, 0.9]]) {
      let hits = [];
      try { hits = document.elementsFromPoint(innerWidth * fx, innerHeight * fy); } catch (_) {}
      for (const hit of hits) {
        if (hit.closest('[' + GLASS_BAR + '], [data-pinterest-clean-top-bar], [data-pinterest-clean-toast-host]')) continue;
        const host = outermostFixed(hit);
        if (!host) continue;
        const box = host.getBoundingClientRect();
        if (box.height < innerHeight * 0.3 || box.width < 200) continue;
        if (host.querySelector('[data-test-id="pin-closeup"], video, input[type="password"], input[type="email"]')) continue;
        return host;
      }
    }
    return null;
  }
  function updateSheets() {
    let roots;
    try { roots = Array.from(document.querySelectorAll(SHEET_ROOTS)); } catch (_) { return; }
    for (const root of roots) {
      if (!root.isConnected) continue;
      if (root.parentElement?.closest(SHEET_ROOTS)) continue;
      if (root.closest('[data-pinterest-clean-sheet-panel]')) continue;
      if (root.matches('[data-test-id*="appUpsell"]') || root.querySelector('[data-test-id="appUpsell-iframe"], [data-test-id="pin-closeup"], video, input[type="password"], input[type="email"]')) continue;
      const known = root.querySelector('[data-pinterest-clean-sheet-panel]') || (root.hasAttribute('data-pinterest-clean-sheet-panel') ? root : null);
      let panel = known;
      if (!panel) {
        panel = findSheetPanel(root);
        if (!panel) continue;
        if (lastAnchor && performance.now() - lastAnchor.at < 3000) sheetAnchors.set(panel, lastAnchor);
        panel.setAttribute('data-pinterest-clean-sheet-panel', 'true');
        if (panel !== root) root.setAttribute('data-pinterest-clean-sheet', 'true');
        placeSheet(panel);
        // Pinterests Einblend-Animation läuft evtl. noch: nach ihrem Ende erneut positionieren.
        setTimeout(() => { if (panel.isConnected && panel.hasAttribute('data-pinterest-clean-sheet-panel')) placeSheet(panel); }, 450);
        continue;
      }
      const previous = sheetHeights.get(panel) || 0;
      const current = panel.getBoundingClientRect().height;
      if (current < 1) {
        // Pinterest hat das Popup nur ausgeblendet und nutzt es später wieder: Markierung entfernen.
        panel.removeAttribute('data-pinterest-clean-sheet-panel');
        root.removeAttribute('data-pinterest-clean-sheet');
        ['left', 'top', 'width', 'max-width', 'max-height', 'height'].forEach(name => panel.style.removeProperty(name));
        sheetHeights.delete(panel);
        sheetAnchors.delete(panel);
        continue;
      }
      if (Math.abs(current - previous) > 2) placeSheet(panel);
    }
  }
  // ---- Merken-Hinweis (Toast) ----
  const TOAST_SELECTOR = '[data-test-id*="toast" i], [data-test-id*="snackbar" i], [role="alert"], [role="status"]';
  const TOAST_ATTR = 'data-pinterest-clean-toast';
  const TOAST_HOST_ATTR = 'data-pinterest-clean-toast-host';
  const SAVED_TEXT = /gemerkt|gespeichert|\bsaved\b|сохранен|сохранён|sauvegard|guardado|salvato/i;
  const IGNORE_OVERLAY = '[' + GLASS_BAR + '], [data-pinterest-clean-sheet-panel], [data-pinterest-clean-top-bar], [role="dialog"], [aria-modal="true"], dialog';
  function releaseToast(host) {
    host.removeAttribute(TOAST_HOST_ATTR);
    host.removeAttribute(TOAST_ATTR);
    host.querySelectorAll('[' + TOAST_ATTR + ']').forEach(el => el.removeAttribute(TOAST_ATTR));
  }
  function findToastPanel(host) {
    const fits = el => { const b = el.getBoundingClientRect(); return b.width >= 100 && b.height >= 28 && b.height <= 200; };
    const opaque = el => rgba(getComputedStyle(el).backgroundColor)[3] >= 0.5;
    if (fits(host) && opaque(host)) return host;
    const queue = Array.from(host.children).map(el => [el, 1]);
    let visited = 0;
    while (queue.length && visited++ < 40) {
      const [el, depth] = queue.shift();
      if (fits(el) && opaque(el)) return el;
      if (depth < 4) for (const child of el.children) queue.push([child, depth + 1]);
    }
    return host;
  }
  function outermostFixed(start) {
    let host = null;
    let depth = 0;
    for (let n = start; n && n !== document.body && n !== document.documentElement && depth < 9; n = n.parentElement, depth++) {
      if (getComputedStyle(n).position === 'fixed') host = n;
    }
    return host;
  }
  // Hinweis über die native Leiste heben: per "translate" (verändert Pinterests eigenes transform nicht).
  function liftToast(host) {
    const target = layoutHeight() - screenOffset() - bottomInset() - 2 - 64 - 14;
    const current = host.__pcShift || 0;
    const box = host.getBoundingClientRect();
    const natural = box.bottom + current;
    const shift = Math.max(0, Math.round(natural - target));
    if (Math.abs(shift - current) < 2) return;
    host.__pcShift = shift;
    host.style.setProperty('translate', '0 -' + shift + 'px', 'important');
  }
  // Der Hinweis "Pin gemerkt auf ..." liegt sonst hinter der nativen Leiste: nach oben schieben, als Glas-Kapsel.
  function claimToast(host) {
    if (!host.hasAttribute(TOAST_HOST_ATTR)) {
      host.setAttribute(TOAST_HOST_ATTR, 'true');
      findToastPanel(host).setAttribute(TOAST_ATTR, 'true');
      [0, 120, 300, 700, 1500, 2600, 4000].forEach(delay => setTimeout(() => { if (host.isConnected && host.hasAttribute(TOAST_HOST_ATTR)) liftToast(host); }, delay));
    }
    liftToast(host);
  }
  function updateToasts() {
    if (!document.body) return;
    const height = layoutHeight();
    const candidates = [];
    // a) bekannte Auszeichnung
    try {
      for (const el of document.querySelectorAll(TOAST_SELECTOR)) {
        if (el.closest(IGNORE_OVERLAY) || !(el.textContent || '').trim()) continue;
        const box = el.getBoundingClientRect();
        if (box.width < 80 || box.height < 24 || box.height > 200 || box.top < height * 0.4) continue;
        candidates.push(outermostFixed(el) || el);
      }
    } catch (_) {}
    // b) Text-Suche kurz nach dem Tippen auf Merken: kleine Kapsel im unteren Bereich mit "Gemerkt auf ..." o. ä.
    if (!candidates.length && performance.now() - saveTapAt < 25000) {
      const lowest = height - screenOffset() - 220;
      const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
      let node, visited = 0;
      while ((node = walker.nextNode()) && visited++ < 6000) {
        const value = node.nodeValue;
        if (!value || value.length > 100 || !SAVED_TEXT.test(value)) continue;
        let pill = null;
        for (let el = node.parentElement, depth = 0; el && el !== document.body && depth < 7; el = el.parentElement, depth++) {
          const box = el.getBoundingClientRect();
          if (box.height > 110 || box.width > innerWidth * 0.95) break;
          if (box.height >= 24 && box.width >= 100) pill = el;
        }
        if (!pill || pill.closest(IGNORE_OVERLAY) || pill.querySelector('input, textarea, video')) continue;
        if (pill.getBoundingClientRect().bottom < lowest) continue;
        candidates.push(pill);
        break;
      }
    }
    for (const host of candidates) claimToast(host);
    document.querySelectorAll('[' + TOAST_HOST_ATTR + ']').forEach(host => {
      if (!host.isConnected || !(host.textContent || '').trim() || getComputedStyle(host).display === 'none') {
        host.style.removeProperty('translate'); host.__pcShift = 0; releaseToast(host);
      } else liftToast(host);
    });
  }
  // ---- Merken-Auswahl als Overlay ----
  const OVERLAY_ATTR = 'data-pinterest-clean-overlay';
  function updateOverlays() {
    if (!document.body) return;
    document.querySelectorAll('[' + OVERLAY_ATTR + ']').forEach(el => {
      if (el.getBoundingClientRect().height < 1 || getComputedStyle(el).display === 'none') el.removeAttribute(OVERLAY_ATTR);
    });
    if (!saveTapAt || performance.now() - saveTapAt > 9000 || document.querySelector('[' + OVERLAY_ATTR + ']')) return;
    const height = layoutHeight();
    for (const [fraction, y] of [[0.5, 3], [0.5, 14], [0.2, 30], [0.8, 30], [0.5, 50]]) {
      let hits = [];
      try { hits = document.elementsFromPoint(innerWidth * fraction, y); } catch (_) {}
      for (const hit of hits) {
        if (hit.closest('[' + GLASS_BAR + '], [data-pinterest-clean-top-bar], [data-pinterest-clean-toast-host]')) continue;
        const host = outermostFixed(hit);
        if (!host) continue;
        const box = host.getBoundingClientRect();
        if (box.top > 2 || box.height < height * 0.5 || box.width < innerWidth * 0.9) continue;
        if (host.querySelector('[data-test-id="pin-closeup"], video, input[type="password"], input[type="email"]')) continue;
        host.setAttribute(OVERLAY_ATTR, 'true');
        return;
      }
    }
  }
  // Verlauf für die Fehlersuche: kurz nach Taps im Merken-Ablauf wird die Liste fixierter Elemente festgehalten.
  const overlayHistory = [];
  function overlaySnapshot(label) {
    const rows = [];
    for (const el of document.querySelectorAll('body *')) {
      if (rows.length >= 120) break;
      const cs = getComputedStyle(el);
      const big = cs.position === 'absolute' && el.getBoundingClientRect().height > innerHeight * 0.5;
      if (cs.position !== 'fixed' && cs.position !== 'sticky' && !big) continue;
      const b = el.getBoundingClientRect();
      if (b.width < 20 || b.height < 10) continue;
      const marks = Array.from(el.attributes).filter(a => a.name.indexOf('data-pinterest-clean-') === 0).map(a => a.name.slice(21)).join('+');
      rows.push([el.tagName.toLowerCase(), el.getAttribute('data-test-id') || '', el.getAttribute('role') || '',
        String(el.className || '').slice(0, 30), cs.position, 'z' + cs.zIndex, 'top:' + cs.top + ' bottom:' + cs.bottom + ' tr:' + cs.transform.slice(0, 30),
        Math.round(b.left) + ',' + Math.round(b.top) + ' ' + Math.round(b.width) + 'x' + Math.round(b.height),
        marks, (el.textContent || '').trim().replace(/\s+/g, ' ').slice(0, 40)].join(' | '));
    }
    const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
    let node, found = 0;
    while ((node = walker.nextNode()) && found < 6) {
      if (!node.nodeValue || node.nodeValue.length > 100 || !SAVED_TEXT.test(node.nodeValue)) continue;
      found++;
      const chain = [];
      for (let el = node.parentElement, depth = 0; el && el !== document.body && depth < 7; el = el.parentElement, depth++) {
        const b = el.getBoundingClientRect();
        chain.push(el.tagName.toLowerCase() + '[' + getComputedStyle(el).position + ' ' + Math.round(b.left) + ',' + Math.round(b.top) + ' ' + Math.round(b.width) + 'x' + Math.round(b.height) + ']');
      }
      rows.push('TEXT "' + node.nodeValue.trim().slice(0, 40) + '" chain: ' + chain.join(' < '));
    }
    overlayHistory.push('--- ' + label + ' shift=' + topShift() + ' @' + Math.round(performance.now()) + 'ms layoutH=' + Math.round(layoutHeight()) + '\n' + rows.join('\n'));
    if (overlayHistory.length > 6) overlayHistory.shift();
  }
  function frameInfo() {
    const out = [];
    document.querySelectorAll('iframe').forEach(f => {
      const b = f.getBoundingClientRect();
      out.push('iframe ' + (f.src || '').slice(0, 60) + ' ' + Math.round(b.left) + ',' + Math.round(b.top) + ' ' + Math.round(b.width) + 'x' + Math.round(b.height));
    });
    for (const el of document.querySelectorAll('*')) if (el.shadowRoot) out.push('shadow-host ' + el.tagName.toLowerCase() + '#' + (el.id || '') + ' ' + String(el.className || '').slice(0, 30));
    return out.slice(0, 30).join('\n');
  }
  window.__pinterestCleanDump = () => {
    const rows = [];
    for (const el of document.querySelectorAll('body *')) {
      if (rows.length >= 300) break;
      const cs = getComputedStyle(el);
      if (cs.position !== 'fixed' && cs.position !== 'sticky') continue;
      const b = el.getBoundingClientRect();
      if (b.width < 20 || b.height < 10) continue;
      const marks = Array.from(el.attributes).filter(a => a.name.indexOf('data-pinterest-clean-') === 0).map(a => a.name.slice(21)).join('+');
      rows.push([el.tagName.toLowerCase(), el.getAttribute('data-test-id') || '', el.getAttribute('role') || '',
        String(el.className || '').slice(0, 40), cs.position, 'z' + cs.zIndex, 'top:' + cs.top + ' bottom:' + cs.bottom,
        Math.round(b.left) + ',' + Math.round(b.top) + ' ' + Math.round(b.width) + 'x' + Math.round(b.height),
        marks, (el.textContent || '').trim().replace(/\s+/g, ' ').slice(0, 50)].join(' | '));
    }
    return 'safeTopVar=' + document.documentElement.style.getPropertyValue('--pc-safe-top') + ' env=' + safeTopInset() +
      ' vw=' + innerWidth + ' vh=' + innerHeight + ' scrollY=' + Math.round(scrollY) + '\n' + rows.join('\n') + '\n\n=== FRAMES/SHADOW ===\n' + frameInfo() + '\n\n=== TOASTS ===\n' + toastLog.join('\n') + '\n\n=== HISTORY ===\n' + overlayHistory.join('\n');
  };
  document.addEventListener('pointerdown', rememberAnchor, { capture: true, passive: true });
  document.addEventListener('click', rememberAnchor, { capture: true, passive: true });
  function update() {
    queued = false;
    if (!document.documentElement) return;
    const scanStarted = performance.now();
    if (!style.isConnected) (document.head || document.documentElement).appendChild(style);
    let viewport = document.querySelector('meta[name="viewport"]');
    if (!viewport) {
      viewport = document.createElement('meta'); viewport.name = 'viewport';
      (document.head || document.documentElement).appendChild(viewport);
    }
    // Lock browser zoom; minimum input sizing also avoids focus-scale changes.
    const viewportValue = 'width=device-width, initial-scale=1, minimum-scale=1, maximum-scale=1, user-scalable=no, viewport-fit=cover';
    if (viewport.content !== viewportValue) viewport.content = viewportValue;
    updateGlassBar(false);
    syncNativeBar(false);
    updateTopEdge();
    updateSheets();
    updateToasts();
    updateOverlays();
    const cosmeticHidden = new Set();
    for (const rule of cosmetics) {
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
    const appConversions = blockAppConversions();
    // A hidden pin/label inside a positioned cell still leaves an empty grid
    // slot. Promote ad matches to their cell so masonry can remove its span.
    const hidden = new Set([...cosmeticHidden, ...textHidden].map(element => element.closest('[data-grid-item="true"]') || element));
    appConversions.forEach(element => hidden.add(element));
    continueInBrowser();
    let genericMatches = 0;
    document.querySelectorAll('[data-grid-item="true"]').forEach(card => {
      if (config.filteringEnabled === true && hasGenericAdMarker(card)) {
        hidden.add(card);
        genericMatches++;
      }
    });
    // Virtualized grids reuse DOM nodes: restore a former ad when it becomes organic.
    let visibilityChanged = false;
    document.querySelectorAll('[data-pinterest-clean-hidden="true"]').forEach(el => {
      if (!hidden.has(el)) {
        el.removeAttribute('data-pinterest-clean-hidden');
        visibilityChanged = true;
      }
    });
    hidden.forEach(el => {
      if (el.getAttribute('data-pinterest-clean-hidden') !== 'true') {
        el.setAttribute('data-pinterest-clean-hidden', 'true');
        visibilityChanged = true;
      }
    });
    stabilizeSearchHeader();
    // Masonry reflow is applied only when a real Pinterest positioned grid is present.
    reflowMasonry();
    if (visibilityChanged) scheduleVisibilityRefresh();
    // Diagnostics contain rule and match counts only: never page text, URLs,
    // cookies, or references to page elements.
    window.__pinterestCleanFilterDebug = Object.freeze({
      enabled: config.filteringEnabled === true,
      host,
      cosmeticRules: cosmetics.length,
      textRules: rules.length,
      cosmeticMatches: cosmeticHidden.size,
      textMatches: textHidden.size,
      appConversionMatches: appConversions.size,
      hiddenMatches: hidden.size,
      genericMatches,
      gridGapCount,
      ready: contentReady
    });
    reportChrome();
    const lastScanMilliseconds = performance.now() - scanStarted;
    maxScanMilliseconds = Math.max(maxScanMilliseconds, lastScanMilliseconds);
    window.__pinterestCleanPerformance = Object.freeze({ scanCount: ++scanCount, lastScanMilliseconds, maxScanMilliseconds });
    scheduleReadiness();
  }
  function schedule() {
    checkReadinessRoute();
    if (!contentReady) { readinessSignature = ''; readinessStableFrames = 0; }
    if (queued) return;
    queued = true;
    const runWhenIdle = () => {
      if (document.hidden) { queued = false; return; }
      const remaining = 160 - (performance.now() - lastScrollAt);
      if (remaining > 0) { setTimeout(runWhenIdle, remaining); return; }
      requestAnimationFrame(() => {
        if (performance.now() - lastScrollAt < 160) runWhenIdle();
        else update();
      });
    };
    setTimeout(runWhenIdle, 80);
  }
  window.__pinterestCleanUpdate = next => {
    // Each native installation has its own readiness handshake. A previous
    // ready palette cannot reveal a newly configured filter/theme generation.
    contentReady = false;
    readinessSignature = '';
    readinessStableFrames = 0;
    if (readinessFrame) { cancelAnimationFrame(readinessFrame); readinessFrame = 0; }
    config = next;
    rules = buildRules();
    cosmetics = (config.cosmeticRules || []).filter(rule => rule.hosts.includes(host));
    if (window.__pinterestCleanFilterDebug) window.__pinterestCleanFilterDebug = Object.freeze({ ...window.__pinterestCleanFilterDebug, ready: false });
    reportChrome();
    schedule();
  };
  // Sofort beim Einfügen ausblenden: Der Hinweis "Pin gemerkt auf ..." wird erkannt, sobald Pinterest ihn in die
  // Seite schreibt (noch vor dem Zeichnen), egal wann das nach dem Tippen passiert.
  const TOAST_TEXT = /(gemerkt|gespeichert)\s+auf\b|\bsaved\s+(to|in|on)\b|сохранен\S*\s+(в|на)\b/i;
  const toastLog = [];
  function blockSavedToast(node) {
    try {
      const start = node.nodeType === Node.ELEMENT_NODE ? node : node.parentElement;
      if (!start || !start.isConnected) return;
      // Pinterest schreibt den Hinweis oft stückweise ("Gemerkt", "auf", Pinnwand-Name): deshalb auch die Eltern prüfen.
      let match = null;
      for (let n = start, depth = 0; n && n !== document.body && n !== document.documentElement && depth < 6; n = n.parentElement, depth++) {
        const text = n.textContent || '';
        if (text.length > 160) break;
        if (TOAST_TEXT.test(text)) { match = n; break; }
      }
      if (!match || match.closest('[' + GLASS_BAR + '], [data-pinterest-clean-overlay], [data-pinterest-clean-sheet-panel]')) return;
      let pill = null;
      for (let n = match, depth = 0; n && n !== document.body && n !== document.documentElement && depth < 8; n = n.parentElement, depth++) {
        const box = n.getBoundingClientRect();
        if (box.height > 110 || box.width > innerWidth * 0.95) break;
        pill = n;
      }
      if (!pill) pill = match;
      claimToast(pill);
      const chain = [];
      for (let n = match, depth = 0; n && n !== document.body && depth < 6; n = n.parentElement, depth++) {
        const box = n.getBoundingClientRect();
        chain.push(n.tagName.toLowerCase() + '[' + getComputedStyle(n).position + ' ' + Math.round(box.left) + ',' + Math.round(box.top) + ' ' + Math.round(box.width) + 'x' + Math.round(box.height) + ']');
      }
      toastLog.push('CLAIMED "' + (match.textContent || '').trim().slice(0, 50) + '" chain: ' + chain.join(' < '));
      if (toastLog.length > 8) toastLog.shift();
    } catch (_) {}
  }
  const observer = new MutationObserver(records => {
    for (const record of records) {
      if (record.type === 'childList') record.addedNodes.forEach(blockSavedToast);
      else if (record.type === 'characterData') blockSavedToast(record.target);
    }
    if (barHandler() && (!glassBar || !glassBar.isConnected)) urgentBarCheck();
    const affected = new Set();
    let gridChanged = false;
    const addGridNodes = node => {
      if (node.nodeType !== Node.ELEMENT_NODE) return;
      if (node.matches('[data-grid-item="true"]')) { affected.add(node); gridChanged = true; }
      for (const card of node.querySelectorAll('[data-grid-item="true"]')) { affected.add(card); gridChanged = true; }
    };
    const meaningful = records.filter(record => {
      if (record.type !== 'attributes') return true;
      if (['data-pinterest-clean-hidden', 'data-pinterest-clean-masonry', 'data-pinterest-clean-native-hidden', 'data-pinterest-clean-glass-bar', 'data-pinterest-clean-glass-wrap', 'data-pinterest-clean-native-bar', 'data-pinterest-clean-glass', 'data-pinterest-clean-edge', 'data-pinterest-clean-top-bar', 'data-pinterest-clean-sheet', 'data-pinterest-clean-sheet-panel', 'data-pinterest-clean-toast', 'data-pinterest-clean-toast-host', 'data-pinterest-clean-overlay', 'data-pinterest-clean-top-bar-hidden', 'data-pinterest-clean-toast-block'].includes(record.attributeName)) return false;
      if (record.attributeName === 'style' && record.target.hasAttribute?.('data-pinterest-clean-sheet-panel')) return false;
      if (record.attributeName === 'style' && (record.target.hasAttribute?.('data-pinterest-clean-toast-host') || record.target.hasAttribute?.('data-pinterest-clean-top-bar'))) return false;
      if (record.oldValue === record.target.getAttribute(record.attributeName)) return false;
      // Our completed packing writes are already covered by that scan. A
      // Pinterest height/position/style change differs from the recorded full
      // applied style and still schedules a fresh baseline/layout pass.
      if (record.attributeName === 'style' && masonryState.get(record.target)?.appliedStyle === record.target.getAttribute('style')) return false;
      return true;
    });
    for (const record of meaningful) {
      const element = record.target.nodeType === Node.ELEMENT_NODE ? record.target : record.target.parentElement;
      const card = element?.closest('[data-grid-item="true"]');
      if (card) { affected.add(card); gridChanged = true; }
      else if (element && masonryObserved.has(element)) gridChanged = true;
      if (record.type === 'childList') {
        record.addedNodes.forEach(addGridNodes);
        for (const node of record.removedNodes) {
          if (node.nodeType === Node.ELEMENT_NODE && (node.matches('[data-grid-item="true"]') || node.querySelector('[data-grid-item="true"]'))) gridChanged = true;
        }
      }
    }
    if (gridChanged && !document.hidden) applyGridLayout(affected);
    if (meaningful.length) schedule();
  });
  observer.observe(document, { subtree: true, childList: true, characterData: true,
    attributes: true, attributeOldValue: true });
  document.addEventListener('DOMContentLoaded', schedule, { once: true });
  document.addEventListener('visibilitychange', schedule);
  document.addEventListener('scroll', event => {
    if (dispatchingVisibilityRefresh) return;
    lastScrollAt = performance.now();
    scheduleTopBars();
    scheduleMasonryAtTop(event);
  }, { passive: true, capture: true });
  window.addEventListener('resize', () => { scheduleChrome(); schedule(); });
  document.addEventListener('load', schedule, true);
  document.addEventListener('error', schedule, true);
  window.addEventListener('popstate', schedule);
  window.addEventListener('hashchange', schedule);
  window.addEventListener('pagehide', () => { contentReady = false; reportChrome(); });
  window.addEventListener('pageshow', schedule);
  window.visualViewport?.addEventListener('resize', scheduleChrome);
  window.matchMedia('(prefers-color-scheme: dark)').addEventListener('change', () => { colourCache.clear(); lastPalette = ''; scheduleChrome(); });
  document.addEventListener('transitionend', () => { scheduleChrome(); scheduleTopBars(); }, true);
  document.addEventListener('animationend', scheduleChrome, true);
  document.addEventListener('gesturestart', event => event.preventDefault(), { passive: false });
  document.addEventListener('gesturechange', event => event.preventDefault(), { passive: false });
  update();
})();
