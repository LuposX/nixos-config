const TARGETS = {
  podcasts: browser.runtime.getURL("podcasts.html"),
  articles: `${MINIFLUX}/unread`,
};

function detour({ tabId, frameId, url }) {
  const to = frameId === 0 && destination(url);
  if (to) browser.tabs.update(tabId, { url: TARGETS[to] });
}

// Page loads. Not webRequest: old-reddit-redirect's declarativeNetRequest rules
// match every reddit address and win over it.
browser.webNavigation.onBeforeNavigate.addListener(detour);

// In-page navigation, e.g. clicking the YouTube logo while on a video.
browser.webNavigation.onHistoryStateUpdated.addListener(detour);
