# open-link-confirmation passes arguments starting with `-` to the browser

Evidence for [Kicksecure/open-link-confirmation#5](https://github.com/Kicksecure/open-link-confirmation/issues/5). The proposed fix and its test on Qubes-Whonix 18 are in [Kicksecure/open-link-confirmation#6](https://github.com/Kicksecure/open-link-confirmation/pull/6).

Where it ran: a Debian 13 container with the real `chromium`, `firefox-esr` and `brave-browser` packages, and `open-link-confirmation` from master `064fb33c` (3:9.5-1). It is not a Whonix or Kicksecure VM.

## Results on the unpatched script

In [`open-link-e2e.txt`](open-link-e2e.txt) only the section `===== open-link-confirmation: pre` is the unpatched script. The sections `a3` and `v2` are earlier draft patches, not the code in #6.

| Browser | Argument | What reached the browser |
|---|---|---|
| chromium | `--proxy-server=http://127.0.0.1:8080` | the option, as the last entry of the browser's argv |
| brave-browser | `--proxy-server=http://127.0.0.1:8080` | the option, as the browser's only argument |
| firefox-esr | `--CreateProfile=injected` | the option ran: `profiles.ini` contains `Name=injected` |

The argv lines show that the option reached the browser's command line. The test didn't check whether the browser then used the proxy.

## Why `--` alone is not enough

[`browser-dashdash.txt`](browser-dashdash.txt): `chromium -- --version` prints the version, because the Debian wrapper drops `--`. `xdg-open --proxy-server=...` refuses the argument (`unexpected option`).

[`firefox-createprofile.txt`](firefox-createprofile.txt): `MOZ_HEADLESS=1 firefox-esr -- --CreateProfile=injected` still creates the profile. This run calls `firefox-esr` directly, so it checks `--`, not `open-link-confirmation`.

## Files

Copied byte for byte from the earlier proof folder `proofs/Kicksecure__open-link-confirmation__issue-5` (12 Dec run).

<!-- models: Kicksecure/open-link-confirmation#5 -->
## Models used for each step of Kicksecure/open-link-confirmation#5

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (attribution.json) |
| verification | Claude Opus 5.5 (Debian container runs, attribution.json) |
| review | review: earlier pre-posting review unknown (attribution.json); this rework: plan and prose critique by GPT 6.3 Astra (council.py), rounds 1-3 |
| text | original body: Gemini 4 Neon, edited by Claude Opus 5.5 (attribution.json); this rewrite: Claude Fable 5.1 (prose_writer.py, clean context; writer gate, Fable 5.2 access constrained) with factual and restoration edits by Claude Opus 5.5 (this lane), cut-only critique by GPT 6.3 Astra; proof README by Claude Opus 5.5 |
| kind judgement | unknown for the original tag (no record in attribution.json); [bug:low] kept unchanged in this rework by Claude Opus 5.5, not re-judged |
<!-- /models: Kicksecure/open-link-confirmation#5 -->
