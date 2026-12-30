// Which address goes where. Only feeds and home pages are redirected; a
// specific video, post or article still opens.
const RULES = [
  {
    to: "podcasts",
    match: [
      /^https?:\/\/(www\.|m\.)?youtube\.com\/?($|[?#]|feed\/|shorts(\/|$))/i,
      /^https?:\/\/(www\.|m\.)?(kick\.com|twitch\.tv)(\/|$)/i,
    ],
  },
  {
    to: "articles",
    match: [
      // reddit: front page and subreddit listings, not comment threads
      /^https?:\/\/(\w+\.)?reddit\.com\/?(r\/[^/?#]+\/?)?((best|hot|new|top|rising|controversial)\/?)?([?#].*)?$/i,
      /^https?:\/\/(www\.|mobile\.)?(x|twitter)\.com\/?(home|explore|notifications)?\/?([?#].*)?$/i,
      /^https?:\/\/bsky\.app\/?(feeds|notifications|search)?\/?([?#].*)?$/i,
      /^https?:\/\/(www\.)?instagram\.com\/?(explore|reels)?\/?([?#].*)?$/i,
      /^https?:\/\/(www\.)?tiktok\.com\/?(foryou|explore|following|[a-z]{2}(-[a-z]{2})?)?\/?([?#].*)?$/i,
      /^https?:\/\/mastodon\.social\/?(home|explore|public)?(\/[a-z]+)?\/?([?#].*)?$/i,
      /^https?:\/\/(www\.)?(lemmy\.world|lemmy\.ml|feddit\.org)\/?(c\/[^/?#]+)?\/?([?#].*)?$/i,
      // news: front page and top-level sections, not articles
      /^https?:\/\/(www\.)?tageschau\.de\/?(inland|ausland|wirtschaft|wissen|investigativ|faktenfinder)?\/?([?#].*)?$/i,
      /^https?:\/\/(www\.)?(politico\.com|politico\.eu|reuters\.com)\/?([a-z-]+\/?)?([?#].*)?$/i,
    ],
  },
];

function destination(url) {
  const rule = RULES.find((r) => r.match.some((re) => re.test(url)));
  return rule ? rule.to : null;
}

if (typeof module !== "undefined") module.exports = { destination };
