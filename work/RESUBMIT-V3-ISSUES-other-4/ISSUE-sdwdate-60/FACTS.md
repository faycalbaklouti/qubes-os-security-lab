# FACTS for Kicksecure/sdwdate#60 (rewrite of our own issue body; no PR exists or is planned)

Title (unchanged): Time accepted inside the valid-until grace is persisted as the replay-protection floor [bug:low]

- Symptom first: after one sdwdate run accepts a time several hours ahead, sdwdate rejects every correct time source as `slow` until real time catches up with the stored minimum.
- Mechanism: after a successful run, `time_replay_protection_file_write()` stores the current clock in /var/lib/sdwdate/time-replay-protection-utc-unixtime. `static_time_sanity_check()` reads that value (through minimum-unixtime-show) and calls any earlier time `slow`. Since commit e9663cc ("Grace Tor consensus valid-until by 8h"), sdwdate accepts times up to 8 hours past `consensus/valid-until`, so the stored minimum can end up that far ahead.
- Precondition: the accepted time is the median of the three pools, so two of the three pools must report a time that far ahead in the same run.
- Versions: the grace is in sdwdate 3:29.7-1 (master 8bc75a5) and not in 3:29.6-1. The whonix-gateway-18 template checked had 3:28.5-1, which has no grace; there the stored minimum is limited by valid-until itself.
- On Qubes OS, sys-whonix keeps /var/lib/sdwdate on its private volume (a bind-dir). Not tested: what happens at the next boot with a stored minimum in the future. Also not tested against real onion services.
- Cause permalink: https://github.com/Kicksecure/sdwdate/blob/8bc75a5fcfb5cd74986b5029e59433d64b862c76/usr/lib/python3/dist-packages/sdwdate/sdwdate.py#L338-L358
- Evidence fold 1 (harness that imports the real sdwdate modules from master 8bc75a5, 3:29.7-1; real UTC 15:00, consensus valid 14:00-17:00, accepted time valid-until + 7h50m), verbatim:
```
$ python3 test_replay_floor.py sdwdate
[FAIL] T1_colluding_grace_does_not_lockout_honest_servers: persisted_floor=1765587000 (ahead of real_utc by 35400s); honest server rejected with static_status='slow'
[PASS] T2_regression_normal_replay_floor_advances: floor advanced 1765544400 -> 1765551720
```
  (The log on the proof page shows the same run under the file's working name test_f07.py; it's fine to show the command as `python3 test_replay_floor.py sdwdate` only if you say so; simplest: quote only the two result lines.)
- Evidence fold 2 (read-only, running sys-whonix on Qubes OS 4.3.2, whonix-gateway-18 template, sdwdate 3:28.5-1), verbatim:
```
sdwdate	3:28.5-1
+ cat /var/lib/sdwdate/time-replay-protection-utc-unixtime
1797092522
+ /usr/bin/minimum-unixtime-show
2026-12-12 16:22:02
1797092522
+ findmnt /var/lib/sdwdate
/var/lib/sdwdate /dev/xvdb[/bind-dirs/var/lib/sdwdate] ext4   rw,nosuid,nodev,relatime,discard
```
  (Two folds are allowed for this issue because it has two separate observations; keep both short.)
- One possible change, in words: store at most `consensus/valid-after` (which Tor has authenticated) and never lower an existing minimum. Its cost: the stored minimum can then trail the real clock by the age of the current consensus, so it protects a little less against replayed times. In the harness it passes: `persisted_floor=1765548000 <= valid_after=1765548000, honest server accepted`, and a normal run still moves the minimum forward. A patch is on the proof page. Not offered as a pull request.
- End with a direct question to the maintainers: Should a time accepted only through the 8-hour grace also raise the stored minimum?
- Full logs, harness and patch: PROOF_URL
- Don't offer to send a PR. Don't say the CONSENSUS_FAST_GRACE_SECONDS comment mentions replay protection (it doesn't).
- Disclosure facts: AI models found this, ran the harness and the live check and wrote this text; nobody re-ran them by hand.

Format rules for this text:
- Kicksecure has no issue template: plain paragraphs, no headings. Steps as a short numbered list or one code block. Expected and Actual one line each.
- Exactly one plain <details><summary>...</summary> fold (non-bold summary) with the decisive lines below; no "Testing and verification" spoiler (that is for PRs).
- The proof link is written literally as PROOF_URL (the publisher replaces it). Use it once, e.g. "Full logs: PROOF_URL".
- No security claim of any kind (this is a bug, tagged [bug:low]).
- Last line, exactly one sentence: Written with AI assistance: <what the AI did and what was checked by hand>.
- Name the issue's pull request as "#N" (same repository).
