(function () {
  'use strict';

  // In-player ads (pre-roll / mid-roll) can't be blocked at the network layer because they
  // share a streaming origin with real video segments. Two-step approach:
  //  1. Click any visible "Skip Ad" button immediately.
  //  2. If the player is in the ad state and no skip button is up, fast-forward the <video>
  //     to its end (silenced) so the player advances to real content.

  const SKIP_SEL = [
    '.ytp-ad-skip-button',
    '.ytp-ad-skip-button-modern',
    '.ytp-skip-ad-button',
    'button.ytp-skip-ad-button',
    '.videoAdUiSkipButton'
  ].join(',');

  const AD_STATE_SEL = '.ad-showing, .ytp-ad-player-overlay, .ytp-ad-player-overlay-layout';

  function tick() {
    try {
      const skip = document.querySelector(SKIP_SEL);
      if (skip) {
        skip.click();
        return;
      }
      const player = document.querySelector(AD_STATE_SEL);
      if (!player) return;
      const video = document.querySelector('video');
      if (!video) return;
      if (video.duration && !isNaN(video.duration) && isFinite(video.duration)) {
        try { video.muted = true; } catch(e) {}
        try { video.currentTime = video.duration; } catch(e) {}
      }
    } catch (e) {}
  }

  setInterval(tick, 400);
})();
