# sdwdate: a time accepted inside the valid-until grace becomes the stored minimum time

Evidence for [Kicksecure/sdwdate#60](https://github.com/Kicksecure/sdwdate/issues/60).

## Versions

The 8-hour grace past `consensus/valid-until` is commit `e9663cc` ("Grace Tor consensus valid-until by 8h"). `git merge-base --is-ancestor` shows it is in tag `29.7-1` and not in tag `29.6-1`. So it ships in sdwdate 3:29.7-1, which is master `8bc75a5`. An earlier README for this harness said "3:29.6-1 and later"; that was wrong.

## Harness ([`sdwdate-harness.log`](sdwdate-harness.log))

[`test_replay_floor.py`](test_replay_floor.py) imports the real `sdwdate` modules from master `8bc75a5`, with small stand-ins for `stem`, `sdnotify`, `guimessages` and `sanitize_string`. Real UTC is 15:00, the consensus is valid 14:00-17:00, and the time accepted from the pool median is `valid-until` + 7 h 50 min, which `time_consensus_sanity_check()` accepts on master. The log names the files by their working names: `test_f07.py` and `sdwdate-replay-floor-clamp.patch` are byte-identical (same SHA-256) to `test_replay_floor.py` and `sdwdate-floor-clamp.patch` here.

| | master `8bc75a5` | with [`sdwdate-floor-clamp.patch`](sdwdate-floor-clamp.patch) |
|---|---|---|
| stored minimum written | `1765587000`, 35400 s ahead of real UTC | `1765548000`, equal to `valid-after` |
| honest server at real time | rejected, `static_status='slow'` | accepted |
| normal run | minimum advances | minimum advances |

The patch stores at most `consensus/valid-after` and never lowers an existing minimum. Its cost: the stored minimum can then trail the real clock by the age of the current consensus, so a replayed time just after `valid-after` is no longer refused by the stored minimum alone. It shows one possible approach for discussion; it isn't offered as a pull request.

The harness doesn't contact real onion services.

## Live read-only check ([`sys-whonix-live.log`](sys-whonix-live.log))

In a running sys-whonix on Qubes OS 4.3.2 (whonix-gateway-18 template, sdwdate 3:28.5-1, which has no grace yet): `minimum-unixtime-show` prints the value of `/var/lib/sdwdate/time-replay-protection-utc-unixtime`, and `/var/lib/sdwdate` is a Qubes bind-dir on the qube's private volume (`/dev/xvdb[/bind-dirs/var/lib/sdwdate]`).

Not tested: what sdwdate does at the next boot of sys-whonix with a stored minimum in the future.

## Files

Copied byte for byte from `proofs/Kicksecure__sdwdate__persisted-fast-grace` (12 Dec run).

<!-- models: Kicksecure/sdwdate#60 -->
## Models used for each step of Kicksecure/sdwdate#60

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon (attribution.json) |
| verification | Gemini 4 Neon and Claude Opus 5.5 (harness and live read-only check, attribution.json); 16 Dec re-check of the release that carries the grace (git tags) by Claude Opus 5.5 (this lane) |
| review | review: earlier pre-posting review unknown (attribution.json); this rework: plan and prose critique by GPT 6.3 Astra (council.py), rounds 1-2 |
| text | original body: Claude Opus 5.5 (attribution.json); this rewrite: Claude Fable 5.1 (prose_writer.py, clean context; writer gate, Fable 5.2 access constrained) with factual and restoration edits by Claude Opus 5.5 (this lane), cut-only critique by GPT 6.3 Astra; proof README by Claude Opus 5.5 |
| kind judgement | unknown for the original tag (no record in attribution.json); [bug:low] kept unchanged in this rework by Claude Opus 5.5, not re-judged |
<!-- /models: Kicksecure/sdwdate#60 -->
