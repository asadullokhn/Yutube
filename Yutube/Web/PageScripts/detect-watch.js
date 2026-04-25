(function () {
  'use strict';

  let lastReportedId = null;

  function videoIdFromLocation() {
    if (location.pathname === '/watch') {
      const u = new URL(location.href);
      return u.searchParams.get('v');
    }
    if (location.pathname.startsWith('/shorts/')) {
      return location.pathname.replace('/shorts/', '').split(/[/?#]/)[0];
    }
    return null;
  }

  function report() {
    const id = videoIdFromLocation();
    if (!id || id === lastReportedId) return;
    lastReportedId = id;
    const title = (document.querySelector('meta[name="title"]') || {}).content || document.title || '';
    try {
      window.webkit.messageHandlers.yutube.postMessage({
        kind: 'watch',
        videoId: id,
        title: title
      });
    } catch (e) {}
  }

  document.addEventListener('yt-navigate-finish', () => setTimeout(report, 500));
  setTimeout(report, 1500);

  let last = location.href;
  setInterval(() => {
    if (location.href !== last) {
      last = location.href;
      report();
    }
  }, 1000);
})();
