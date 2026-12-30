// Lists the oldest unread episode of every podcast. The last known list is
// shown immediately, then refreshed from Miniflux.
const $ = (id) => document.getElementById(id);

async function api(key, path) {
  const res = await fetch(`${MINIFLUX}/v1/${path}`, {
    headers: { "X-Auth-Token": key },
    credentials: "omit",
    signal: AbortSignal.timeout(15000),
  });
  if (res.status === 401) throw new Error("unauthorized");
  if (!res.ok) throw new Error(`Miniflux answered ${res.status}`);
  return res.json();
}

async function fetchEpisodes(key) {
  const category = (await api(key, "categories")).find((c) => c.title === PODCAST_CATEGORY);
  if (!category) throw new Error(`no "${PODCAST_CATEGORY}" category in Miniflux`);
  const feeds = await api(key, `categories/${category.id}/feeds`);
  const episodes = await Promise.all(feeds.map(async (feed) => {
    const query = "status=unread&order=published_at&direction=asc&limit=1";
    const [entry] = (await api(key, `feeds/${feed.id}/entries?${query}`)).entries || [];
    return entry && {
      podcast: feed.title,
      title: entry.title,
      url: `${MINIFLUX}/category/${category.id}/entry/${entry.id}`,
      minutes: entry.reading_time,
      heard: Math.floor(Math.max(0, ...(entry.enclosures || []).map((e) => e.media_progression || 0)) / 60),
    };
  }));
  return episodes.filter(Boolean).sort((a, b) => a.podcast.localeCompare(b.podcast));
}

function element(tag, text) {
  const el = document.createElement(tag);
  el.textContent = text;
  return el;
}

function render(episodes) {
  $("list").replaceChildren(...episodes.map((e) => {
    const link = document.createElement("a");
    link.href = e.url;
    const details = [e.minutes > 0 && `${e.minutes} min`, e.heard > 0 && `continue at ${e.heard} min`];
    link.append(element("small", e.podcast), element("b", e.title), element("small", details.filter(Boolean).join(" · ")));
    return link;
  }));
}

async function main() {
  const { key, episodes } = await browser.storage.local.get(["key", "episodes"]);
  $("setup").hidden = Boolean(key);
  if (!key) return;
  if (episodes) render(episodes);
  else $("status").textContent = "Loading…";
  try {
    const fresh = await fetchEpisodes(key);
    if (JSON.stringify(fresh) !== JSON.stringify(episodes)) render(fresh);
    await browser.storage.local.set({ episodes: fresh });
    $("status").textContent = fresh.length ? "" : "Nothing left to listen to.";
  } catch (e) {
    const rejected = e.message === "unauthorized";
    $("setup").hidden = !rejected;
    $("status").textContent = rejected ? "Miniflux rejected the API key." : `Could not refresh: ${e.message}`;
  }
}

$("setup").addEventListener("submit", async (event) => {
  event.preventDefault();
  await browser.storage.local.set({ key: $("key").value.trim() });
  $("status").textContent = "";
  main();
});

main();
