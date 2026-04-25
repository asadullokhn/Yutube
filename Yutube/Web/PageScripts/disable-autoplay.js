(function () {
  'use strict';

  function killAutoplayToggle() {
    const toggle = document.querySelector('.ytp-autonav-toggle-button[aria-checked="true"]');
    if (toggle) toggle.click();
  }

  function killEndScreen() {
    document.querySelectorAll('.ytp-ce-element, .ytp-endscreen-content, .ytp-pause-overlay').forEach(el => {
      el.style.display = 'none';
    });
  }

  document.addEventListener('yt-navigate-finish', () => {
    setTimeout(killAutoplayToggle, 1000);
    setTimeout(killEndScreen, 1500);
  });

  setTimeout(killAutoplayToggle, 2000);
})();
