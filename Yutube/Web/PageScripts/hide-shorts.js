(function () {
  'use strict';

  const HIDE_SELECTORS = [
    // Shelves / sections
    'ytd-rich-shelf-renderer[is-shorts]',
    'ytd-reel-shelf-renderer',
    'ytd-shorts',
    'ytm-rich-section-renderer[data-content-type="shorts"]',
    'ytm-reel-shelf-renderer',
    'ytm-shorts-lockup-view-model',
    'ytm-shorts-lockup-view-model-v2',
    'ytm-pivot-bar-item-renderer[tab-identifier="FEshorts"]',
    'ytd-mini-guide-entry-renderer[aria-label="Shorts" i]',
    'ytd-mini-guide-entry-renderer[aria-label*="Shorts" i]',
    'ytd-guide-entry-renderer[title*="Shorts" i]',
    'tp-yt-paper-tab[aria-label*="Shorts" i]',
    'a[title*="Shorts" i][href^="/shorts"]',
    'a[href^="/shorts/"]',
    'a[href^="/shorts"]',
    // Ads — desktop
    'ytd-display-ad-renderer',
    'ytd-promoted-sparkles-text-search-renderer',
    'ytd-promoted-video-renderer',
    'ytd-ad-slot-renderer',
    'ytd-banner-promo-renderer',
    'ytd-statement-banner-renderer',
    'ytd-in-feed-ad-layout-renderer',
    'ytd-action-companion-ad-renderer',
    'ytd-merch-shelf-renderer',
    'ytd-engagement-panel-section-list-renderer[target-id*="ads" i]',
    // Ads — mobile
    'ytm-promoted-sparkles-web-renderer',
    'ytm-companion-slot',
    'ytm-companion-ad-renderer',
    'ytm-promoted-video-renderer',
    'ytm-banner-promo-renderer',
    'ytm-display-ad-renderer',
    'ytm-mealbar-promo-renderer',
    'ytm-statement-banner-renderer',
    // Player overlays
    '.ytp-ad-module',
    '.ytp-ad-overlay-slot',
    '.ytp-ad-text-overlay',
    '.ytp-ad-overlay-container',
    '.ytp-ad-image-overlay',
    '.ytp-suggested-action',
    '#player-ads',
    '#masthead-ad',
    '.video-ads'
  ];

  const STYLE_ID = 'yutube-hide-style';
  function ensureStyle() {
    if (document.getElementById(STYLE_ID)) return;
    const style = document.createElement('style');
    style.id = STYLE_ID;
    style.textContent = HIDE_SELECTORS.join(',') + '{display:none!important;visibility:hidden!important;height:0!important;width:0!important;}';
    (document.head || document.documentElement).appendChild(style);
  }

  function isShortsLabel(value) {
    if (!value) return false;
    const v = String(value).trim().toLowerCase();
    return v === 'shorts' || v.startsWith('shorts ') || v.endsWith(' shorts') || v.includes(' shorts ');
  }

  function killShortsByAria() {
    // Kill anything labeled "Shorts" — pivot bar entries, side nav entries, chips.
    document.querySelectorAll('[aria-label], [role="tab"], [role="link"]').forEach(el => {
      const label = el.getAttribute('aria-label') || el.textContent || '';
      if (!isShortsLabel(label)) return;
      // Walk up to a sensible removal target (pivot bar item, guide entry, tab).
      let target = el;
      let walker = el;
      for (let i = 0; i < 6 && walker; i++) {
        const tag = walker.tagName ? walker.tagName.toLowerCase() : '';
        if (
          tag === 'ytm-pivot-bar-item-renderer' ||
          tag === 'ytd-mini-guide-entry-renderer' ||
          tag === 'ytd-guide-entry-renderer' ||
          tag === 'tp-yt-paper-tab' ||
          (walker.getAttribute && walker.getAttribute('role') === 'tab')
        ) {
          target = walker;
          break;
        }
        walker = walker.parentElement;
      }
      target.style.setProperty('display', 'none', 'important');
    });
  }

  function killShortsByHref() {
    document.querySelectorAll('a[href*="/shorts"], a[href^="/shorts"]').forEach(a => {
      // First rewrite shorts/<id> links so the user can't navigate there.
      const href = a.getAttribute('href') || '';
      const m = href.match(/\/shorts\/([\w-]+)/);
      if (m) {
        a.setAttribute('href', '/watch?v=' + m[1]);
      } else if (href === '/shorts' || href.startsWith('/shorts?') || href.startsWith('/shorts#')) {
        a.style.setProperty('display', 'none', 'important');
        let pivot = a.closest('ytm-pivot-bar-item-renderer, ytd-mini-guide-entry-renderer, ytd-guide-entry-renderer');
        if (pivot) pivot.style.setProperty('display', 'none', 'important');
      }
    });
  }

  function killTrendingChips() {
    // Search-result and home filter chips — some users want this off too.
    document.querySelectorAll('yt-chip-cloud-chip-renderer, ytm-chip-cloud-chip-renderer').forEach(chip => {
      const t = (chip.textContent || '').trim().toLowerCase();
      if (t === 'shorts') chip.style.setProperty('display', 'none', 'important');
    });
  }

  function tick() {
    ensureStyle();
    killShortsByHref();
    killShortsByAria();
    killTrendingChips();
  }

  ensureStyle();
  document.addEventListener('DOMContentLoaded', tick);
  document.addEventListener('yt-navigate-finish', tick);
  document.addEventListener('yt-page-data-updated', tick);
  document.addEventListener('state-navigateend', tick);

  let last = location.href;
  setInterval(() => {
    if (location.href !== last) {
      last = location.href;
      tick();
    }
  }, 400);

  // Debounce: YouTube fires hundreds of mutations during hydration; running our walker
  // synchronously on each one slows the page enough to break video playback start-up.
  let scheduled = false;
  function scheduleTick() {
    if (scheduled) return;
    scheduled = true;
    setTimeout(() => {
      scheduled = false;
      killShortsByHref();
      killShortsByAria();
    }, 250);
  }
  const obs = new MutationObserver(scheduleTick);
  obs.observe(document.documentElement, { childList: true, subtree: true });

  // First sweep slightly after load — YouTube hydrates async.
  setTimeout(tick, 200);
  setTimeout(tick, 800);
  setTimeout(tick, 2000);
})();
