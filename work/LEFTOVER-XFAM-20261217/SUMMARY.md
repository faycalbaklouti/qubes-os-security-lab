# LEFTOVER-XFAM-20261217: Claude check of four Gemini-raised `bug:low` leftovers

None of the four has a security impact, so nothing goes to the judge queue. Two are confirmed as stated and one is confirmed with a wider scope (gntdev, which also breaks on the stock kernel). The cr2 half of EXP-U71-N02 is refuted. All four stay tracker or lane notes, under the 14 Dec stop on non-security submissions and the 13 Dec rule that non-security Linux fixes stay in the tracker.

skills loaded: qubes-code-quality, qubes-description-quality (opening sections) 2026-12-17T22:10:42Z. No repository was edited and no submitted text was written.

## Verdicts

| Item | Raised by (model) | Verdict | Evidence | Kind:priority | Where it goes |
|---|---|---|---|---|---|
| EXP-U70-ver-NEW-01: gntdev `int << PAGE_SHIFT` overflow | EXP-U70-ver (Gemini 4 Neon) | **Confirmed, scope widened.** It doesn't need the `[XXX]` limit commit `1abce737b99d`. The stock R4.3 VM kernel with the stock limit breaks once one gntdev fd holds 2 GiB of maps. | live on perf2bm, `logs/run.log` CHECK 2; source below | `bug:low` | tracker note only (upstream Linux, non-security) |
| EXP-U72-ver-N1: major-Xen-upgrade check reads UpdateVM-chosen file names | EXP-U72-ver (Gemini 4 Neon) | **Confirmed**, availability only, within what a compromised UpdateVM can already do | live on perf2bm, `logs/n1.log`; source below | `bug:low` | tracker note only |
| EXP-U71-N02, cr2 part: `fatal_trap()` reads `%cr2` under FRED | EXP-U71 (Gemini 4 Neon); EXP-U71-ver (Opus 5.5) left it unverified | **Refuted.** FRED delivery still writes CR2. The bounce-frame part stays as EXP-U71-ver recorded it. | Intel FRED spec rev 9.0; Xen and Linux source | N02 stays `bug:low` (bounce frame only) | lane note; drop the cr2 paragraph from `EXP-U71/notes/note-fred-bounce-ss.md` |
| ENTRY-VMDATA-ver note: `mic.py` uses `check_with_netvm` | ENTRY-VMDATA-20261217-ver (Gemini 4 Neon) | **Confirmed.** A compromised netvm of a networked audio qube can make mic attach fail, and mic detach fail with the mic left attached. | live on perf2bm, `logs/run.log` CHECK 1; source below | `bug:low` | tracker note only |

For the orchestrator: no security impact was found in any of the four. The closest is item 4, where a compromised netvm of a non-default networked audio qube can block a microphone detach. dom0 shows an error, and the netvm gets no audio. Not shown end to end, and judged `bug:low`.

## 1. EXP-U70-ver-NEW-01 (gntdev)

Source at linux-next `qubes-dev` `3d13cb0c61f3`: `struct gntdev_grant_map` keeps `int index` and `int count` (`drivers/xen/gntdev-common.h:50-51`). `gntdev_add_map()` places each new map after the previous ones (`add->index = map->index + map->count`, `gntdev.c:222-236`), and `op.index = map->index << PAGE_SHIFT` (line 672) shifts the `int`. So the overflow depends on the total pages held on one fd, not on one request's count. The `[XXX]` commit only lets a single request reach it. Gemini's single-request log (`EXP-U70-ver/logs/targeted-stock-run2.log`, `T2_MAP2 ... index=0xffffffff80000000`) agrees with this reading.

Live run on perf2bm: a throwaway AppVM on kernel `6.18.66-2.qubes.fc41`, `gntdev limit=65536`, root in that qube, 17 maps of 65,536 dummy refs on one fd (`scripts/gntdev_cumulative.c`):

```
MAP08 count=65536 rc=0 errno=0 index=0x70000000
MAP09 count=65536 rc=0 errno=0 index=0xffffffff80000000
MAP17 count=65536 rc=0 errno=0 index=0
UNMAP09_WITH_RETURNED_INDEX index=0xffffffff80000000 rc=-1 errno=2
UNMAP17_WITH_RETURNED_INDEX index=0 rc=0 errno=0
MAP18 (first free slot) rc=0 errno=0 index=0x10000000
```

From map 9 on, the returned index can't be used: unmap fails with ENOENT, and Gemini's log shows mmap fails with EINVAL. At 4 GiB the index wraps to 0, which names map 1. The unmap "of map 17" succeeded, but map 17 stayed: MAP18 landed after it, at page 1,114,112, which shows as `0x10000000` after the wrap. So the unmap removed map 1. An mmap with that index would map map 1's grants; that follows from the source, and I didn't run it.

Impact: only the process that owns the fd is affected, and it confuses only its own maps. Reaching another domain's grants would need one process that maps grants from several domains on one fd past 4 GiB, and I found no such use (not checked in detail). Whether a guest can push dom0's GUI daemon past 2 GiB of maps on one fd wasn't checked either. `bug:low`, an upstream Linux bug in `drivers/xen/gntdev.c`. A fix would use `u64` or `unsigned long` for the index arithmetic, or cap the total pages per fd below 2^19.

## 2. EXP-U72-ver-N1 (qubes-dom0-update file names)

Source at qubes-core-admin-linux `release4.3` `261db2e`:
- `dom0-updates/qubes-dom0-update:361-392` takes the Xen version from `ls .../rpm/xen-libs-[1-9]*` file names.
- `qubes-receive-updates` checks only the name regex (line 41) and the RPM signature (`rpmkeys -K`, lines 105-127).
- `createrepo_c` builds the metadata from the package headers, so dnf still installs the real package.

Live check on perf2bm dom0, in a temp dir with no update state touched: a Qubes-signed `qubes-artwork-4.3.9-1.fc41.noarch.rpm` renamed to `xen-libs-5.0-1.fc41.x86_64.rpm` gives:

```
qubes-receive-updates package_regex accepts name: True
.../xen-libs-5.0-1.fc41.x86_64.rpm: digests signatures OK
header NAME-VERSION: qubes-artwork-4.3.9
parsed xen_in_update: 5.0-1
xen_running: 4.19
```

The UpdateVM is running during an update, so `xl list | wc -l` is above 2 and the script enters the warning branch.
- Without `--force-xen-upgrade`, it prints a false "major Xen upgrade" warning and asks `[y/N]`. At EOF it exits 1 (update aborted); on `y` it runs `qvm-shutdown --all`. The GUI updater calls `qubes-dom0-update -y` without the flag (`vmupdate/update_manager.py:485`). I didn't check what stdin it passes.
- With `--force-xen-upgrade`, `REBOOT_REQUIRED=1` is set. On `release4.3` the `[Y/n]` restart prompt (line 470) reboots on an empty read. `f2120f69` fixes that, but it is on `main` only, not on `release4.3`.

A compromised UpdateVM can already withhold or break dom0 updates, so this adds a misleading message and, in the forced case, a restart. That is availability only. `bug:low`.

## 3. EXP-U71-N02, cr2 part (Xen FRED)

Intel FRED specification, revision 9.0 (346446-009US, June 2025):
- Page 18: "page faults and debug exceptions update CR2 and DR6, respectively, in the normal way."
- Page 21: the #PF event data is "the same value that the #PF loads into CR2".

So `fatal_trap()`'s `show_page_walk(read_cr2())` (`xen/arch/x86/traps.c:1119-1120` at `dev-qubes` `119f9b8f47`) reads the same address under FRED as under IDT. Xen's FRED handlers pass `fi->edata` to `handle_PF()` (lines 2332 and 2621), and Linux does the same with `fred_event_data()` (`58c80cc55e07`, "to avoid the problem of transient state"). Both only avoid a nested fault overwriting CR2 first, a race the IDT path has too. The cr2 claim is refuted. No live run: a fatal Xen #PF under Bochs would only re-show what the spec states.

The bounce-frame part (64-bit `ssx` copied to the PV guest stack) stays as EXP-U71-ver recorded it: confirmed, `bug:low`, the guest's own event data only.

## 4. ENTRY-VMDATA-ver note (`mic.py` `check_with_netvm`)

Source:
- qubes-gui-daemon `main` `cd07ead` `qubesguidaemon/mic.py:144-146` and `179-181` (lines 135 and 170 in the installed `qubes-gui-daemon-4.3.20-1.fc41`) choose the legacy `qubes.AudioInput{Enable,Disable}` RPC when `audiovm.features.check_with_netvm("supported-rpc....", False)` is true.
- `check_with_netvm` falls back to the netvm's features (`qubes/features.py:202-205`).
- Any qube can claim `supported-rpc.*` for itself (`qubes/ext/supported_features.py`).
- No `AudioInput` service exists in qubes-gui-agent-linux HEAD `2ff799a`, so the call fails, and `mic.py` raises `QubesVMError`.
- An exception in `device-pre-detach` stops the detach (`qubes/devices.py:383-387`).

Live check in perf2bm dom0: `e2e-xfam-aud` with `netvm=e2e-xfam-net`, and the feature set only on the netvm:

```
SERVER check_with_netvm(supported-rpc.qubes.AudioInputDisable, False) = '1'
SERVER check_with_template(supported-rpc.qubes.AudioInputDisable, False) = False
SERVER own value present = False
```

Effect: if a user gives a non-default audio qube a netvm, a compromised netvm can claim the feature. Then mic attach fails, and mic detach fails with an error and leaves the microphone attached to the qube the user chose. The netvm gets no audio, and shutting the qube down still ends access. Default setups aren't affected: the default audio qube is dom0, and `sys-audio` and `sys-gui*` are created with `netvm: ""`. Not run end to end with a real audio qube. `bug:low`. The fix, described here and not written: look the feature up on the audio qube itself or with `check_with_template`, in both handlers.

## Lab use and cleanup

- perf2bm, boot_id `e9a577f1-113b-43c8-89f9-a1968ce39ff8`, KSM off (`run=0`), dom0 `qubes-core-dom0-4.3.53-1`, Xen 4.19.6-9.
- Three throwaway AppVMs (`e2e-xfam-gnt`, `e2e-xfam-aud`, `e2e-xfam-net`), created and removed. No package swap, no qubesd restart, no LOCK taken (none needed). START and END lines are in `/root/e2e/SWAP.log`.
- After the run: `qubes left: 0`, and `/root/e2e/LEFTOVER-XFAM-20261217` was removed.
- perf3bm was skipped: another lane held its LOCK for a `qubes-core-dom0` swap.

Files in this lane dir: `logs/run.log` (items 1 and 4), `logs/n1.log` (item 2), `scripts/gntdev_cumulative.c`, `scripts/run_live.sh`, `scripts/n1_check.sh`.

## Style check

`style-check --kind issue` on this file gives 63 FAIL and 19 WARN. Every FAIL is a public-text rule: lane and item IDs, lab host and qube names, model names outside the disclosure, the KSM line, and the missing `Written with AI assistance:` sentence. The brief asks this internal record to carry exactly those things, and it is never published, so they stay. The WARNs are identifier density and parenthetical notes in source-reference lines, kept for exact citations. A tracker note written from these verdicts must drop the IDs, host names and model names, and pass its own check.

## Model record

| Step | Model |
|---|---|
| Reading the four lead records and their evidence | Claude Opus 5.5 (`anthropic/claude-opus-5-5`) |
| Source checks (Linux gntdev, qubes-core-admin-linux, Xen, qubes-gui-daemon, qubes-core-admin) and the FRED spec lookup | Claude Opus 5.5 |
| Test program and scripts, live runs on perf2bm | Claude Opus 5.5 |
| Verdicts and this SUMMARY.md | Claude Opus 5.5 |

This session's transcript has 20 assistant turns, all `anthropic/claude-opus-5-5`, with no refusal fallback. All four items were raised by Gemini 4 Neon lanes, so these verdicts come from another model family.

STATUS: done
