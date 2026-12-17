# REV-1438-MARMAREK-TEST-20261217 lane notes

model: anthropic/claude-opus-5-5 (lane.conf "anthropic/claude-opus-5-5 max"; family.note: Fable unavailable at start)
skills loaded: qubes-submission-council, qubes-description-quality, clear-human-communication, qubes-code-quality, qubes-maintainer-review 2026-12-17T15:48:25.388Z
guide read: qubes-core-admin 2026-12-17T15:48:25.388Z (read before any edit there; no edit made yet)

## Progress (2026-12-17T16:32:00.049Z)
- Duplicate check: logs/dup-check.log (only marmarek's comment on #1438, no review comments, no grant-table issue or PR in qubes-core-admin, no REV-1438 item in JUDGE-QUEUE).
- Network trial (stock 6.18.66-2, 6 kill/restart + 6 detach/attach rounds under flood ping, client capped 20%): gnttab_add_deferred 0 calls, gnttab_handle_deferred 0 calls (kprobe_profile), 0 grant-table warnings; one netfront warning (mm.h:1497 in xennet_disconnect_backend, qubes-issues#10969). Positive control same boot: 15,361 add_deferred calls, 15 handler runs in 15 s.
- Synthetic load (gnt_victim.py/gnt_peer.py, cap 5%, lead 20 ms, unmap 0.2 ms after predicted fire): stock 6.18.66-2 pool 8192: 5/5 60 s trials warned, 9/280 timer runs; pool 16384: 5/5 trials, 14/271 timer runs (plus tune16k 4/54). Every warning: <IRQ> same CPU, _raw_spin_unlock_irqrestore from gnttab_add_deferred+0xfc, RAX -1.
- Fix build 7.3.9-104 from PR head da2c23d0 (tree 0e92e566), Patch41 present, rpmbuild rc=0 on the lab host; RPMs staged on the test host with official 7.3.9-1 for one LOCK session.
- Plan council round 1 (GPT 6.3 Astra): choice B, 3 blocking points accepted (RESPONSES.md).
- Script-overwrite rule kept: no script was replaced while a copy ran (pkg.sh left untouched on the test host while its waiter runs).

## Progress (2026-12-17T18:10Z)
- 7.3.9 arms done: official 7.3.9-1 5/5 runs warned (36 warnings), 7.3.9-104 0/5 (0 in 271 cycles); network run on 7.3.9-1 0 deferrals. perf3bm cleaned (SWAP.log 660-663).
- Reply: Fable 5.1 draft, reply council rounds 1-2 clean; final = round-2 cut text (sha256 def50b3c...). Edits by Opus 5.5: skimmed timer sentence deleted, "same stack" corrected to "same offset".
- Reproducer review (GPT 6.3 Astra) rounds 1-3 blocking (8, 4, 4 points), every point fixed: validate_runs.py and check_warns.py with --selftest, unique qube names in the scrub, config diff, control readouts, wording. Round 3 was the last allowed: item queued and held for GRANT-ROUND-4 (SUMMARY.md, STATUS).
- style-check reply 0 FAIL / 1 WARN; proof README 0 FAIL / 9 WARN; render_md --check 0/0.
