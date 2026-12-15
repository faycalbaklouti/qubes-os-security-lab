# raffaeleflorio/qubes-url-redirector: VERDICT

Recommendation: DO_NOT_SEND (reason: no real impact). `[low priority]`: would be yes if ever sent.

- Upstream https://github.com/raffaeleflorio/qubes-url-redirector `master` HEAD
  `f2d953621378a4c8a87bc687628c81f9f7dce166` (2026-01-25), unchanged since the audit. Lightly maintained
  (merged community PRs #46/#48 in Oct 2025/Jan 2026; open issue #47 "Update to Manifest V3").
- Still present at HEAD (`common/js/backend/req_handler.js` `anti_rdr`): for a top-level
  `https://www.google.<tld>/url?...` request without a `url=` parameter, `anti_rdr` returns
  `{redirectUrl: null}`, which the dispatcher treats as a decision, so that one request skips the
  whitelist/firewall step; with `url=data:...` it redirects to a `data:` URL, which `data_fix` permits.
- Impact: only the Google redirect page itself (or an opaque-origin `data:` page) loads in the browser
  qube. Every following top-level navigation and every sub-resource request goes through the firewall
  again and is redirected/blocked as configured, and Firefox blocks top-level `data:` navigations from
  web content. The `qvm-open-in-vm` local-file claim was already refuted and withdrawn in advisory 56.
  No demonstrated leak of anything the whitelist is meant to keep out of the qube.
- Evidence tier: source reading + earlier Node.js harness (advisory 56, rank 8). Not re-run here.
- Tracker note: "Not sent upstream: one-hop whitelist skip on Google redirect URLs; subsequent requests are
  still filtered; no impact demonstrated."
