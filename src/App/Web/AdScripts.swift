import Foundation

/// The scripts put into YouTube's pages. Raw strings (`#"""`), so JavaScript's backslashes stay as
/// written. When YouTube renames something, the fix is usually one name in here (see hubs/).
enum AdScripts {
    /// Removes the ad schedule from the player's data before the player reads it. Runs before any
    /// page script, in every frame.
    static let prune = #"""
    (function () {
      const KEYS = ['adPlacements', 'adSlots', 'playerAds', 'adBreakHeartbeatParams'];
      function prune(o) {
        try {
          if (Array.isArray(o)) { o.forEach(prune); return o; }
          if (o && typeof o === 'object') {
            for (const k of KEYS) { if (k in o) delete o[k]; }
            if (o.playerResponse) prune(o.playerResponse);
          }
        } catch (e) {}
        return o;
      }
      const parse = JSON.parse;
      JSON.parse = function () { return prune(parse.apply(this, arguments)); };
      const json = Response.prototype.json;
      Response.prototype.json = function () { return json.apply(this, arguments).then(prune); };
      for (const name of ['ytInitialPlayerResponse', 'playerResponse']) {
        let value;
        try {
          Object.defineProperty(window, name, {
            configurable: true, get() { return value; }, set(v) { value = prune(v); }
          });
        } catch (e) {}
      }
    })();
    """#

    /// Hides ad boxes, skips any video ad that still starts, and removes the "ad blockers are not
    /// allowed" dialog. Checks every 300 ms.
    static let skipper = #"""
    (function () {
      const css = `
        ytd-ad-slot-renderer, ytd-in-feed-ad-layout-renderer, ytd-promoted-sparkles-web-renderer,
        ytd-display-ad-renderer, ytd-banner-promo-renderer, ytd-statement-banner-renderer,
        ytd-promoted-video-renderer, ytd-compact-promoted-video-renderer,
        ytd-player-legacy-desktop-watch-ads-renderer, ytd-merch-shelf-renderer,
        #masthead-ad, #player-ads, .ytp-ad-overlay-container, .ytp-ad-message-container,
        ytd-engagement-panel-section-list-renderer[target-id="engagement-panel-ads"],
        ytd-rich-item-renderer:has(ytd-ad-slot-renderer) { display: none !important; }`;
      function addStyle() {
        if (document.getElementById('joutube-css')) return;
        const s = document.createElement('style');
        s.id = 'joutube-css';
        s.textContent = css;
        (document.head || document.documentElement).appendChild(s);
      }
      let mutedByUs = false;
      setInterval(function () {
        addStyle();
        const player = document.querySelector('.html5-video-player');
        const video = player && player.querySelector('video');
        if (player && video && player.classList.contains('ad-showing')) {
          if (!video.muted) { video.muted = true; mutedByUs = true; }
          if (isFinite(video.duration) && video.duration > 0) video.currentTime = video.duration;
          const skip = player.querySelector('.ytp-skip-ad-button, .ytp-ad-skip-button, .ytp-ad-skip-button-modern');
          if (skip) skip.click();
        } else if (video && mutedByUs) {
          video.muted = false;
          mutedByUs = false;
        }
        const nag = document.querySelector('ytd-enforcement-message-view-model');
        if (nag) {
          (nag.closest('tp-yt-paper-dialog') || nag).remove();
          document.querySelectorAll('tp-yt-iron-overlay-backdrop').forEach(b => b.remove());
          if (video && video.paused) video.play().catch(() => {});
        }
      }, 300);
    })();
    """#

    /// In the YouTube pages: a click on a video link is sent to the app (clean player) instead of
    /// opening YouTube's own watch page; Cmd+click on any YouTube link asks for a new tab.
    /// `__JOUTUBE_WATCH__` becomes true or false.
    static let bridgeTemplate = #"""
    window.__joutubeWatch = __JOUTUBE_WATCH__;
    document.addEventListener('click', function (e) {
      if (e.button !== 0 || e.ctrlKey || e.shiftKey || e.altKey) return;
      const a = e.target && e.target.closest && e.target.closest('a[href]');
      if (!a) return;
      const url = new URL(a.href, location.href);
      if (!/(^|\.)youtube\.com$/.test(url.hostname)) return;
      const video = url.pathname === '/watch' || url.pathname.startsWith('/shorts/');
      const kind = e.metaKey ? 'newTab' : (window.__joutubeWatch && video ? 'watch' : null);
      if (!kind) return;
      e.preventDefault();
      e.stopImmediatePropagation();
      window.webkit.messageHandlers.joutube.postMessage({ kind: kind, url: url.href });
    }, true);
    // Right-click: tell the app which YouTube link is under the pointer, for Open in New Tab.
    document.addEventListener('contextmenu', function (e) {
      const a = e.target && e.target.closest && e.target.closest('a[href]');
      const url = a ? new URL(a.href, location.href) : null;
      const inside = url && /(^|\.)youtube\.com$/.test(url.hostname);
      window.webkit.messageHandlers.joutube.postMessage({ kind: 'contextLink', url: inside ? url.href : '' });
    }, true);
    """#

    static func bridge(watchMode: Bool) -> String {
        bridgeTemplate.replacingOccurrences(of: "__JOUTUBE_WATCH__", with: watchMode ? "true" : "false")
    }

    /// In the clean player: tell the app when the video refuses to play here (the owner turned
    /// embedding off), so it can open the full page instead. Starting playback is done by the app
    /// (`Player.startPlayback`): a page script's `play()` is ignored there (BUG_001).
    static let player = #"""
    (function () {
      let tries = 0;
      const timer = setInterval(function () {
        tries += 1;
        const error = document.querySelector('.ytp-error');
        if (error && error.offsetParent !== null) {
          clearInterval(timer);
          window.webkit.messageHandlers.joutube.postMessage({ kind: 'embedError', text: error.innerText.slice(0, 200) });
        }
        if (tries > 60) clearInterval(timer);
      }, 500);
    })();
    """#
}
