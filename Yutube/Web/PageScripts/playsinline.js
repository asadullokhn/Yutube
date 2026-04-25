(function () {
  'use strict';

  // PiP on iOS WKWebView only fires if the <video> has `playsinline`. We patch each new <video>
  // exactly once when it's first added to the DOM. We deliberately do NOT observe attribute
  // changes — YouTube's player rewrites these attributes constantly and a re-fix loop would
  // freeze the JS thread (player never hydrates, page hangs).

  const fixed = new WeakSet();

  function fix(video) {
    if (!video || fixed.has(video)) return;
    fixed.add(video);
    try {
      video.setAttribute('playsinline', 'true');
      video.setAttribute('webkit-playsinline', 'true');
      video.playsInline = true;
    } catch (e) {}
  }

  function fixAll() {
    document.querySelectorAll('video').forEach(fix);
  }

  fixAll();
  document.addEventListener('DOMContentLoaded', fixAll);
  document.addEventListener('yt-navigate-finish', () => setTimeout(fixAll, 250));

  // Watch only for ADDED nodes, not attribute mutations.
  const obs = new MutationObserver((mutations) => {
    for (const m of mutations) {
      if (!m.addedNodes) continue;
      m.addedNodes.forEach(n => {
        if (n && n.tagName === 'VIDEO') fix(n);
        else if (n && n.querySelectorAll) n.querySelectorAll('video').forEach(fix);
      });
    }
  });
  obs.observe(document.documentElement, { childList: true, subtree: true });
})();
