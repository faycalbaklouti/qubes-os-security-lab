# XV-023 summary: second review of the libxl chunks X44-0215 to X44-0224

All 19 leads of the ten Gemini 4 Neon finder lanes (XF44-0215 to XF44-0224) have a verdict from the code. Four need a lab test, one is confirmed from source, ten are real but either dom0-only or unreachable in Qubes, four are duplicates, and none is refuted. The variant search found how a fifth needs-lab item is reached in every Qubes driver domain (V-023-01). All 30 sampled clean rows hold up, all ten ledgers pass the gate, and one lane needs a redo of two rows.

## Verdicts

| Verdict | Count | Leads |
|---|---:|---|
| needs-lab | 4 | X44-0216-01, X44-0218-01, X44-0218-02, X44-0219-03 |
| confirmed-source | 1 | X44-0216-03 |
| code-note | 10 | X44-0216-02, X44-0216-04, X44-0216-05, X44-0218-03, X44-0218-04, X44-0218-05, X44-0218-06, X44-0219-04, X44-0223-01, X44-0223-02 |
| duplicate | 4 | X44-0219-01 and X44-0219-02 (tracker EXP-U29 libxl-disk-eject, mailed 16 Dec), X44-0220-01 (of X44-0219-03), X44-0220-02 (tracker EXP-U29 finding-04) |
| refuted | 0 | |

Leads per lane: XF44-0216 5, XF44-0218 6, XF44-0219 4, XF44-0220 2, XF44-0223 2. XF44-0215, -0217, -0221, -0222 and -0224 had none.

Variants (VARIANTS.md): V-023-01 needs-lab, V-023-02 code-note, V-023-03 duplicate (tracker patch evidence, fix dbebc8f), V-023-04 code-note, V-023-05 code-note.

## What the lab should look at first

1. xl devd in driver domains (V-023-01, X44-0218-02, X44-0218-01). Qubes patch 605 makes libxl__initiate_device_generic_remove read the backend path from dom0-only /libxl. Inside sys-net, sys-firewall or sys-usb that read is refused, so every removal of a client's vif or vbd exits at once. That exit frees the nested ao that remove_device and backend_watch_callback still use, which is the use-after-free of X44-0218-02 on every client shutdown. It also skips the vif hotplug "offline" step, which removes the client's entries from the netvm's nft anti-spoofing map, and it leaves the backend directory, so dom0 waits 10 s for it. Separately, a client qube that cycles its own frontend state makes xl devd leak one nested ao per backend state write (X44-0218-01). The root cause of V-023-01 is already in the tracker (k7-gemini finding, fix bdfab84, harness only, not submitted); the effects are not.
2. Soft reset of any HVM qube with the Linux stubdomain closes fd 0 of the libvirt daemon (X44-0216-01), on every soft reset, because the soft-reset state is never initialised before the error path that Qubes always takes.
3. Qubes 4.4 only: during a dom0 CD-ROM media change on a running stubdomain HVM qube, the stubdomain can make libxl_cdrom_insert complete while its PV disk step still has timers and watches registered, which is a use-after-free in the libvirt daemon (X44-0219-03). Closing the QMP channel after the remove-fd reply is enough, with no timing.

None of these is claimed as a security issue here: each needs the lab observation that VERIFY.md or VARIANTS.md describes. If the nft entries left by V-023-01 can be used by a later qube that reuses the domid and the vif name, that would be a spoofing question for the lab to settle, not a shown result.

## Sample of clean rows

30 rows, 3 per lane, drawn with `awk -F'\t' '$7=="clean"' R/<lane>/LEDGER.tsv | shuf -n 3 --random-source=<(yes 023)` (spotcheck-sample.txt). I re-read each function and agree with all 30 (SPOTCHECK.tsv). Two of them hold the place where a lead's defect shows up, but they are correct by themselves: libxl__domain_build_state_dispose (X44-0216-01 is in its caller) and cdrom_insert_lock_acquired (X44-0219-03 is in the done and timeout path).

## Ledger checks

- `ledger_check.py` passes on all ten ledgers (ledger-check.txt: `OK X44-02nn rows=<n>`, exit 0).
- Every LEDGER.times has exactly one line per ledger function. Each spans 4.4 to 11.7 minutes of a 15 to 21 minute session, starting 2 to 9 minutes after the session start on aws2 (ledger-times.tsv). None was written in one go, so there is no redo for times. Densest: XF44-0221 wrote 16 of its 20 rows within two minutes (04:17 to 04:18) after a 4-minute gap, and XF44-0217 has 7 rows with the same second. Both are noted, not redone; my three sampled rows of each agreed.
- The aws lane dirs of XF44-0216, -0222 and -0224 were created after their last LEDGER.times line (copied in at the end), so I took session starts from started.at on aws2.

## Redo

REDO.tsv: XF44-0217, rows libxl__live_device_backend_path and libxl__initiate_device_generic_remove. They were found outside the random sample, while checking X44-0218-02. Both rows assume only dom0 runs this code, but xl devd runs it in every driver domain, where the /libxl read fails. They should be leads (V-023-01).

## Follow-ups outside this lane

- Tracker work/EXP-U29-ver/proof/xenproject__xen__libxl-disk-eject-libxl-path, patch 0002: it adds two `goto out` exits after `evg` is allocated but doesn't call libxl__ev_xswatch_init, so by the code those exits crash in xs_unwatch(NULL) instead of returning ERROR_INVAL as its README and commit text state (X44-0219-04). The kit went out as a bug report without a patch, so nothing sent is wrong, but the tracker patch should init the watch after the memset.
- V-023-01: the earlier fix bdfab84 is unsubmitted, and non-security submissions are stopped (14 Dec). The lab result decides whether it stays a tracker item or becomes a security item (point 1 above).
- X44-0218-06: the finder's claim that the userdata lock is held across the device wait is wrong (VERIFY.md); the ignored return value stands.

## Method and hosts

- Code review only: no tests, no test code, no lab VM, nothing posted, no subagents.
- Trees: aws2 /srv/lanes/xenwave/trees/r44 and r43. Newer code: lab host /srv/qubes-lab/repos/xen, dev-qubes 119f9b8f47 (presence-dev-qubes.txt). External callers: libvirt v12.8.0 src/libxl (the qubes-core-libvirt `version`, fetched from GitHub), qubes-core-admin fb2b66d8, qubes-core-agent-linux 573c5c05. Earlier records: tracker 4ac330eff and R/ lane dirs. One anonymous GitHub search (QubesOS/qubes-issues, "timed out while waiting ... to be removed") and one web page read (qubes-issues#8881).
- Variant searches: for every lead and V-023-01, one `similar` run and two `query` runs at k=10, through xenidx.py's own Index.find, Index.rank and print_hits in one process so the model loads once (variant_runs.py, variant-runs.tsv).
- Hosts: aws2 `qubes-lab-aws2` boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636 (reading, index runs); lab host `<cloud-host>` boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88 (read-only reads, plus writing this lane dir).
- skills loaded: qubes-code-quality repository guide references/repos/xen.md 2026-12-21T04:33Z. No submitted text, tracker note or proof README was written, so the description skills and style-check were not needed.

## Model record

| Step | Model |
|---|---|
| Lead verification (code, reach, effect, newer code, earlier reports) | Claude Opus 5.5 (anthropic/claude-opus-5-5) |
| Variant searches and their review | Claude Opus 5.5 |
| Clean-row sample re-review | Claude Opus 5.5 |
| Ledger gate and LEDGER.times checks | Claude Opus 5.5 |
| This lane's notes (VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, SUMMARY.md) | Claude Opus 5.5 |

Source: every assistant message in this lane's transcript (out.jsonl, 327 messages, and the session file, 82) has provider anthropic and model claude-opus-5-5. No refusal-fallback model answered. The finder lanes whose leads this reviews ran on Gemini 4 Neon, so this review is from another model family.

## Files

VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, SUMMARY.md, STATUS; evidence: ledger-check.txt, ledger-times.tsv, spotcheck-sample.txt, presence-r44.txt, presence-r43.txt, presence-dev-qubes.txt (from presence.sh), variant_runs.py, variant-runs.tsv.
