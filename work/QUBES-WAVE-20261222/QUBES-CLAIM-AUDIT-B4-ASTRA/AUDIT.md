# Batch 4 evidence audit

Four rows support a narrower source-level finding. Two need live verification, two are code notes, one duplicates an earlier report, and one overstates a failed allocation as exhaustion. None of the ten logs establishes a new security impact on a running Qubes installation.

I counted the rows in `QUBES-HARNESS-BATCH4/RESULTS.md`, not individual IDs. Rows 7 and 12 were already marked duplicate and are excluded. Row 11 is graded on its remaining claim. The tags grade the supported behavior, not the worst case proposed in the batch. A tag on a refuted row is for sorting only, not a recommendation to file it.

`r44_verified` and `r43_verified` describe what I checked in source. In `VERDICTS.tsv`, `yes` refers only to the narrowed finding, `unknown` means the reported effect is not established, and `no` rejects the stated inference. `partial` means some observations are valid but not the claimed system outcome. `no` means the fixture cannot establish the central claim, not that every observation is false.

| lead_id | verdict | tag | r44_verified | r43_verified | harness_valid | precondition | duplicate_of | downgrade_or_correction |
|---|---|---|---|---|---|---|---|---|
| Q44-G-0071-01 | needs-live-verification | [bug:mid] | helper and rule | identical | partial | Eligible block event and parent refresh | EXP-U2-06, same expansion only | Local marker, not a privilege transition |
| Q44-G-0145-01 | needs-live-verification | [bug:mid] | rules and worker | identical | partial | Shared forwarding environment with existing state | none found | Interface capture only; NAT case changed policy |
| Q44-G-0002-01 + Q43-D-0001-01 | code-note | [bug:low] | watch and wait | wait only | partial | Waiting status and simulated peer lifetime | XF43-0081, client branch only | Scripted retries, no service or domain lifetime measurement |
| Q44-G-0088-01 | confirmed-source | [bug:mid] | helpers and FileVolume | same relevant code | partial | File driver, snapshots enabled, overlapping volumes | none found | Mixed block reads, not a demonstrated VM boot or lasting leak |
| Q44-G-0055-01 + Q44-G-0005-01 | code-note | [bug:low] | I/O and callers | same callers, different waits | no | Concurrent channel I/O; GUI case requires permitted paste | vchan #48 and entry-points, related only | Unserved socket and test-owned lock |
| Q44-G-0064-01 | confirmed-source | [bug:low] | converter and menu caller | same relevant code | partial | Service I/O or image parsing fails | none found | Missing explicit cleanup, not measured qrexec or grant accumulation |
| Q44-G-0087-01 | duplicate | [bug:low] | validator and readers | same conversion | partial | Selected preload value exceeds interpreter limit | audit/phase1/core-admin.md L2 | Conversion reproduced, restore and suspend not run |
| Q44-G-0090-01 | refuted | [bug:low] | draws 1–9999 | draws 0–9999 | no | High recent-ID occupancy under a frozen clock | none found | Fixture fills the remaining IDs after the first miss |
| Q44-G-0023-02 | confirmed-source | [bug:low] | agent data fork | same fork | partial | Pending local request overlaps direct data fork | none found | Descriptor inheritance, not a service or restart test |
| Q43-D-0011-01 + Q43-D-0011-04 | confirmed-source | [bug:low] | event recursion and cache | same, no connection cap | partial | Pending icons and queued X events | 0011-01 only: audit/phase1/gui-daemon.md F4 | Repeated refresh confirmed; eviction by design, exit not shown for recursion |

## Findings

Source references below are relative to `<lanes>/qubeswave/trees/{r44,r43}`. Paired line numbers are r44 first. Test numbers refer to the corresponding `work/test_NN_*` script and `.log` in the source batch.

### 1. Q44-G-0071-01: block device metadata

`qubes-linux-utils/udev/udev-block-add-change:58–64` collects properties at 61–62 and expands them at **63**. The calls at 87 and 97 refresh another device. `udev-qubes-block.rules:4–29` filters events before dispatch, including a Xen frontend exclusion. Test 01 uses host udev data, then invokes the r44 helper manually with a constructed environment, a marker on its own search path and substitute QubesDB tools (60–102, 118–144). All three runs return 1. The marker and changed child environment support a parsing difference; the reported UID is the fixture's execution context. No Qubes attachment, privilege change or real QubesDB update was observed. `work/EXP-U2-ver/SUMMARY.md:200–207` and `docs/uncovered-territories-coverage-2026-12-12.md:113` cover glob loss at the same expansion, not this tab observation. Keep the new evidence with that record.

### 2. Q44-G-0145-01: firewall observations

`qubes-core-agent-linux/network/qubes-ipv4.nft:22–28`, `qubes-ipv6.nft:28–34`, `qubes-antispoof.nft` and `qubesagent/firewall.py` match across releases. The worker installs its own forwarding chain at 650–680. Test 02 loads the r44 files, but substitutes QubesDB and overrides address, DNS and connection methods (141–176). In particular, the normal update pass at 638–642 sees an empty connection list. The first policies at 283–294 differ from those at 435–450. The marker check at 329–336 uses packet sockets (355–358), not an application receiver. The negative results are time-bounded non-observations, not kernel traces. Neither bidirectional throughput nor default Qubes behavior follows from these logs. The earlier `proofs/QubesOS__qubes-core-agent-linux__704/README.md` and `__705/README.md` address policy tightening and uplink forwarding respectively, not this observation.

### 3. Q44-G-0002-01 + Q43-D-0001-01: channel state

`qubes-core-vchan-xen/vchan/io.c` distinguishes waiting from connected in `libvchan_is_open` (460/249). `libvchan_wait` (320/113) periodically rechecks peer life while waiting. Only r44 has the additional privileged watch and epoll path (89–214, 438–446); r43 did not wake on that watch. Normal close (409/204) releases channel resources. Test 03 uses stack objects, pipes, invented domain and event status, and wrapped polling (41–112, 119–188). It returns a synthetic interruption and marks the peer dying on call four. The logged `-1` is an exit from the wait, not a measured kill. It neither sends SIGTERM nor exercises normal domain teardown or a daemon. `work/XF43-0081/CHECKLIST.md:27` already describes the client return value for a live peer. `docs/qubes-issue-9717-dev-xen-permissions-research.md:174–175` distinguishes waiting from established connections. No indefinite retention or global stall is demonstrated.

### 4. Q44-G-0088-01: file-backed snapshots

`qubes-core-admin/qubes/storage/file.py` builds an origin name from the base alone and a leaf name from three files (563–581/583–601). `linux/system-config/create-snapshot:51–72` creates the intermediate mapping. `destroy-snapshot:38` tests a name with the leaf suffixes still present. The separate dependency cleanup at 61–72 removes a mapper dependency without that check. Test 04 uses matching names and real r44 helpers. Its second leaf returned one old block and one newer block while the origin was open (log 3–6). This is a storage consistency defect, not evidence that the first consumer supplied the newer bytes. The driver serializes helper calls, not whole volume lifetimes (277–281/289–293, 461–531/481–551). The test omits leaf file removal and final source `commit()` (373–385/393–405). Its loop count is a point observation before fixture cleanup. No filesystem boot, persistent resource count or cross-qube data exposure was measured. The relevant condition is the `file` driver with snapshots enabled, not ext4 alone.

### 5. Q44-G-0055-01 + Q44-G-0005-01: simulated daemon and GUI waits

The real functions are `qubes-core-qubesdb/daemon/db-cmds.c:145–155,707–786` and `qubes-gui-daemon/gui-common/txrx-vchan.c:56–91`. The Linux daemon dispatches channel and local clients in `db-daemon.c:471–591`. The GUI holds a lock across policy-checked paste in `gui-daemon/xside.c:1842–1917/1615–1663`. Test 05 does not run either caller. Its wrappers force state changes, including changing the writer's **producer**, not the consumer described in the report (45–62). It assigns the same ring orientation for both roles. The test takes its own lock (223–284). It writes and immediately polls one socket endpoint without connecting the other to a responder (332–353). A healthy system would give that same zero. Both logs also report invalid peer data. The helper waits are real under the substitutions, but the claimed qubesd freeze and global GUI stall are not measured. The prior `proofs/QubesOS__qubes-core-vchan-xen__48-blocking-toctou/README.md` and `docs/audits/entry-points-2026-12-17.md:81–90` cover different callers or clipboard modes; their live results cannot be transferred here.

### 6. Q44-G-0064-01: image service cleanup

`qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:273–297` writes and closes stdin before the `try`. The `finally` closes stdout, but a parsing exception skips `wait()`. The caller in `qubes-desktop-linux-common/qubesappmenus/receive.py:333–355` catches icon errors and continues. `qubes-core-admin/qubes-rpc-policy/90-default.policy:64` allows menu synchronization to dom0. That does not establish the child process lifetime. Test 06 retains every `Popen`, holds Python children on a separate pipe, reaps the broken-pipe child before returning it and shrinks the stderr pipe to 4096 bytes (24–43, 63–110, 132–173). Even the successful control still has an open stderr object. The wait label is inferred from child state, not a parent stack. The missing explicit cleanup is real. The pinned trees lack the synchronous `qubesadmin` client implementation; the test measures neither actual qrexec-client counts nor Xen mappings. `audit/phase1/linux-utils.md:103–113` concerns local conversion; `work/ENTRY-VMDATA-20261217/FINDINGS.md:20–25` concerns stored icons.

### 8. Q44-G-0087-01: preload conversion

`audit/phase1/core-admin.md:88–97` (L2) already records this validator, conversion and suspend caller. `qubes-core-admin/qubes/vm/mix/dvmtemplate.py:219–270/219–269` checks feature support and decimal characters, not the interpreter conversion limit. `linux/aux-tools/preload-dispvm:15–60` converts during selection before dispatch. `qubes/vm/dispvm.py:106/84` performs the same conversion, called from `qubes/api/internal.py:304,464/280,435`. The post-resume call comes after VM resume and notification. Test 08 supplies fake domains, forces support and preloads the dictionary before calling the pre-set hook. It calls neither the complete setter nor the suspend APIs. The tagged restore permission in `85-admin-backup-restore.policy:18/15` is not evidence of import or persistence. The oneshot also has a boot condition (`linux/systemd/qubes-preload-dispvm.service:3`). Keep the startup observation under L2; do not claim a failed host suspend.

### 9. Q44-G-0090-01: disposable ID allocation

`qubes-core-admin/qubes/app.py:891–912/614–635` samples at most 100 times; a miss is not an exhaustive search. r43 includes zero, which the truth test at 846/569 does not record. The one-week delay is intentional (733–734/456–457; `qubes/tests/app.py:240–255/420–435`). Test 09 freezes time, inserts fake objects directly and prints the cycle count as the blacklist length. After the first miss it **manually adds the remaining nonzero IDs** (34–36) before the 20 failures. The r44 first miss still left 387 candidates. Expiry follows each deletion, not the first miss. Real failed-start cleanup is conditional (`qubes/vm/dispvm.py:1191–1223/989–1010`); service-specific disposable permissions are not a blanket rule. The allocator can miss under load, but the claimed deterministic, system-wide seven-day outage after about 9,600 requests is refuted as an inference from this test.

### 10. Q44-G-0023-02: agent descriptor inheritance

`qubes-core-qrexec/agent/qrexec-agent.c:691–709/689–707` can return through a fork server instead. The direct fork in `agent/qrexec-agent-data.c:331/326` retains unrelated descriptors in the data process. `libqrexec/exec.c:222–300` closes extra descriptors in the separate service child, not its parent. A pending trigger socket is kept for the decision (927–929/925–927); refusal closes the agent's copy (730/728), and `agent/qrexec-client-vm.c:286–290` interprets a zero read as refusal. Test 10 genuinely observes inherited inodes, but uses socket pairs instead of an accepted client and Xen control channel. `libqrexec/unix-server.c:63–75` uses plain `accept()`. The stub pauses and then fails HELLO (log 6,15); the command is null and `UpdatesProxy` is only a logging string. It polls for readiness rather than reading EOF. The duplicate control lines are not independent trials. No running service, indefinite refusal delay or control-channel retention across restart was tested.

### 11. Q43-D-0011-01 + Q43-D-0011-04: icon receiver

The request-size case duplicates `audit/phase1/gui-daemon.md:56–67` and `patches/qubes-gui-daemon.patch:2039`. For the other ID, `qubes-gui-daemon/window-icon-updater/icon-receiver:248–288/236–276` re-enters event handling during lookup. The global five-entry cache (335–344/323–332) holds **pending** icons, not installed properties. Eviction is intentional. Test 11 seeds the other domain's entry directly, supplies fake domains and an in-memory stream, and sets the X client list itself. The real Xvfb run counts 50 refresh calls for ten events, not five times the elapsed cost. At 178 it replaces refresh with a no-op for the separate burst and catches recursion outside `main`. Only the X connection exception triggers the explicit exit at 432–436/405–409. Both versions close the writer; r44 alone limits concurrent connections per domain. `common/90-default-gui-daemon.policy:12–14` covers dom0, not every GuiVM. `window-icon-updater/Makefile:10` installs XDG autostart, not evidence of a systemd restart policy.

## Scope and provenance

This is a static evidence review dated 2026-12-23. I compared the pinned sources and existing logs, not installed packages. I did not run the batch, test exploitation, verify attacker reachability, inspect a live host or check external upstream status. In particular, the network review covers rule parity, fixture substitutions, policy changes and measurement boundaries, not packet construction or kernel attribution. Sanitizer compile flags are not sanitizer findings. The logs are the batch author's observations.

| Repository | r44 HEAD | r43 HEAD |
|---|---|---|
| qubes-linux-utils | fc239137 | 252cbdb3 |
| qubes-core-agent-linux | 8966e19c | e1cf5585 |
| qubes-core-vchan-xen | 866285ad | a1337c28 |
| qubes-core-admin | f4313e56 | d092db8b |
| qubes-core-qubesdb | ec6e8299 | ec6e8299 |
| qubes-gui-daemon | cd07eadd | 89e98a40 |
| qubes-core-qrexec | b36b2519 | 205db68a |

Duplicate checks used `qubeswave/history.tsv` and the local `qubeswave/ref/tracker` snapshot `8ec8443487f3`. I searched by ID, helper, symptom and component across advisories, proofs, docs, audit notes including all seven phase-one Markdown files, patches and working notes. “None found” is limited to that search. I treated matching causes as stronger evidence than shared component names.
