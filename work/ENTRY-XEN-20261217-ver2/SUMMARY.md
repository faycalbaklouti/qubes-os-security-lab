# ENTRY-XEN-20261217-ver2: Claude-family verification of ENTRY-XEN-20261217

Internal lane note. Every step of this lane ran on Claude Opus 5.5 (`anthropic/claude-opus-5-5`); Fable was unavailable at lane start (`family.note`).

All four items hold technically, each with a fresh run:

- **FINDING-02:** the leak is real on a live R4.4 system, before and after, with a valid R4.3 control. But the security grounds don't hold. Upstream made the change on purpose, and only domids and timing leak. I rate it `bug:low` for a tracker note, and it shouldn't be mailed to security@xenproject.org.
- **FINDING-01:** confirmed on a clean bare-metal rerun.
- **FINDING-03:** reproduces live on the shipped R4.4 binary, but duplicates our own RFC mailed on 11 Dec.
- **LEAD-01:** the downgrade holds.

perf2bm is clean again and `qvm-create` works there. Nothing was queued.

| Item | Verdict | Evidence from this lane | kind:priority | Where it goes |
|---|---|---|---|---|
| FINDING-02: R4.4 xenstored lets every domain read `@releaseDomain`, so any qube sees other qubes stop | **Mechanism confirmed. Security grounds not confirmed: intended upstream design, metadata only** | Live nested R4.4 run as installed and after restoring `n0` (`logs/r44-finding02-live.log`). Live bare-metal R4.3.2 control (`logs/r43-finding02-control.log`). Source R4.3/R4.4, upstream cover letter, QSB-063, Qubes docs | **`bug:low`** (finder, first verifier and priority judge said `sec:low`) | Tracker note only, built from `proof-for-publish/QubesOS__qubes-vmm-xen__rdevel-4.22.0-releasedomain-watch/`. No mail to security@xenproject.org. Drop the held `new-issue` item of ENTRY-XEN-20261217-ver |
| FINDING-01: R4.3 flushes all CPU caches on every MTRR write from a domain with I/O resources | **Confirmed**, AMD caveat upheld (R4.4 fixes it on Intel only) | Clean bare-metal rerun on perf2bm (`logs/bm-mtrr-rerun.log`), source R4.3/R4.4 | `bug:low` (DoS only) | Tracker note only |
| FINDING-03: R4.4 xenstored NULL dereference on a dom0 socket `XS_SET_PERMS` with `DOMID_ANY` | **Bug confirmed live; duplicate** | Live crash of the shipped R4.4 `xenstored` (`logs/r44-finding03-live.log`). Tracker patch 07 and advisory 60 | `bug:low` (dom0 root only) | Nothing: duplicate of our RFC v2 5/6 to xen-devel, 11 Dec |
| LEAD-01: `task_switch_load_seg()` retry loop without preemption | **Downgrade upheld** | Clean bare-metal rerun: 0 switches over 1 ms in all four phases (`logs/bm-tsrace-rerun.log`) | `bug:low` code note | Tracker note only |
| Latent and known notes | **Confirmed**, two location fixes (below) | Source R4.3/R4.4 | none | none |

## FINDING-02

### What the live runs show

| Run | `@releaseDomain` permission | Watcher result |
|---|---|---|
| R4.3.2 bare metal (perf2bm, Xen 4.19.6-9, KSM off), watcher as uid 1000 with 60 exact watches on domids 405-465 | `n0`; guest read gives `EACCES` | 0 events when the victim (domid 416) shut down |
| R4.4 as installed (nested KVM; Qubes 4.4.1 Rdevel; `xen-hypervisor`/`xen-runtime` 4.22.0-1.18.fc41 from `qubes-vmm-xen` `9b0525d`, signed by the Qubes OS Devel Host Packages Signing Key; stock C `/usr/sbin/xenstored`, sha256 `5b463f35…21dc`, `rpm -V` clean), watcher as uid 1000 in `untrusted` (domid 10), 59 exact watches on domids 1-60, not told any domid | `n0 r32757` (dom0 and guest view) | `@releaseDomain/11` (`vault`), `@releaseDomain/12` (`work`), `@releaseDomain/6` (disposable `disp4877`), each with plain events, each before `qvm-shutdown --wait` returned |
| The same R4.4 system after dom0 `XS_SET_PERMS @releaseDomain n0` | `n0` | 0 events when `vault` (domid 14, inside the window) started, ran `qvm-run` and shut down; qrexec into `vault` and `untrusted` worked |

The R4.4 xenstored is the build that the brief asks about: the package changelog names `qubes-vmm-xen` commit `9b0525d`, the `main` HEAD the finder audited. Pristine upstream `RELEASE-4.22.0` has the same `DOMID_ANY` read entry in `setup_structure()`.

### The four grounds, checked

1. **Attacker:** code in any qube, even as the normal user (uid 1000, group `qubes`, `/dev/xen/xenbus` is `root:qubes 0660`). This is now shown as the normal user. The first verifier wrote "normal user" but its watcher ran as root.
2. **Boundary:** across qubes, but only lifecycle metadata crosses: the domid of each qube that stops, and the time of its shutdown and destruction. No qube names, xenstore values or memory cross. Creation events stay dom0-only (`@introduceDomain` is `n0`; the guest read gives `EACCES`).
3. **Precondition:** R4.4, which isn't released (Rdevel builds), and any upstream Xen 4.22.0 or 4.22.1 host with the C xenstored. R4.3 is not affected.
4. **Shown:** the table above.

### Why I don't rate it `sec`

- **Upstream intent.** The cover letter of "[PATCH v2 0/4] tools/xenstore: fix issue related to XSA-417" says the change "doesn't open a security hole, as the only knowledge which can by gathered from that change is that a domain is gone, not that a domain with a specific domid is existing". It also says the series waited for watch depth, "as with that feature available it is now possible for a guest to handle the death of a specific domain in a sane way". `docs/misc/xenstore.txt` documents watching `@releaseDomain/<domid>`. So per-domid death notices are the intended design.
- **The priority judge's main argument is refuted by that same letter.** It claimed that WATCHDEPTH contradicts the "not that a domain with a specific domid is existing" premise. But the depth feature was a stated precondition of the series. "A domain is gone" includes its domid, and what stays hidden is existence and creation.
- **A correction of my own reading.** The letter's sentence "this issue was discussed by the Xen security team and we decided not to issue an XSA" refers to the XSA-417 corner case that motivated the series. It does not refer explicitly to the `@releaseDomain` exposure. The security reasoning about the exposure is the xenstored maintainer's, in the letter.
- **Weight of the data.** When XSA-115 restricted these watches in 2020, Xen called the data "non-sensitive domain and device lifecycle events", and QSB-063 quotes that. The Qubes docs (data-leaks page) say Qubes OS cannot prevent all leaks between qubes and don't promise to hide lifecycle metadata.
- **No released Qubes OS version is affected.**

Under the claim bar this is no confidentiality, integrity or isolation break beyond lifecycle metadata that the code owner exposes on purpose. So it is `bug:low`: a privacy hardening and design question for R4.4, namely whether R4.4 should keep the dom0-only permission of R4.3.

### Routing

**Tracker note only.** The writer lane ENTRY-XEN-F02-WRITER-20261217 should build a tracker note from the proof folder, not a mail.

- **No mail to security@xenproject.org:** it would ask the Xen security team to revisit a documented upstream decision without a new fact.
- **No issue on QubesOS/qubes-issues now:** non-security submissions have been stopped since 14 Dec, and no user has reported this.
- **If the orchestrator overrules and treats it as `sec`:** the right venue is QubesOS/qubes-issues, because Qubes OS decides whether R4.4 keeps the R4.3 permission. It is not security@xenproject.org.

### Fix direction, in words only

Keep `@releaseDomain` at `n0` in the Qubes OS R4.4 build, either as a `qubes-vmm-xen` patch on `setup_structure()` or as a dom0 boot step that sets `n0`. A dom0 step must not write a `DOMID_ANY` entry over the socket, because that crashes xenstored 4.22 (FINDING-03). The runtime `n0` stand-in stopped the events, and qrexec into two qubes kept working. I did not build or test a package.

### What I did not show

- The depth form of the watch was not run live; it needs a guest kernel module. Linux `xenbus_write_watch()` forwards only path and token, so guest userspace uses exact watches.
- R4.4 ran nested, not on bare metal.
- The after state is a runtime change, not a package.
- No component other than qrexec was checked for depending on guests receiving these events.

## FINDING-01

Clean rerun on perf2bm: Intel, Xen 4.19.6-9, `smt=off`, VT-d Snoop Control enabled, KSM off, only dom0 running before and after, under `/root/e2e/LOCK`. The test domain is a PVH XTF domain on pCPU 4, toggling `MTRRdefType` for 1.5 s.

| Test domain | Changes in 1.5 s | Average per change | dom0 8 MiB scan, passes per 100 ms, outside -> inside the window |
|---|---:|---:|---|
| No I/O resources | 1,523,493 | 984 ns | 794.9 -> 793.1 |
| Unused I/O ports 0x2e8-0x2ef granted (`cache_flush_permitted()` true) | 2,140 | 701,219 ns | 754.3 -> 364.4 (min 151) |

- **Source:** R4.3 `memory_type_changed()` calls `flush_all(FLUSH_CACHE)` whenever the domain has an IOMMU context or I/O resources, with no snoop check. R4.4 flushes only if `cache_flush_permitted()` and either the CPU lacks `X86_FEATURE_XEN_SELFSNOOP` or the IOMMU can't snoop. Only `cpu/intel.c:104` sets `XEN_SELFSNOOP`, so AMD hosts on R4.4 still flush on every MTRR write from `sys-net` or `sys-usb`. That R4.4 AMD point is source only.
- **The first verifier's Intel run doesn't count.** It ran from 21:19:40 to 21:19:56Z on perf2bm, inside another lane's openQA session there (21:16:53 to 21:29:52Z, tests in dom0 under a CPU quota). This rerun replaces it.
- **AMD was not rerun.** The AMD host was busy with another lane's reboots and qubes.
- **My first attempt failed and isn't used.** It used HVM test domains, which need a device model that dom0 doesn't have, so they failed to start (`logs/bm-tsrace-rerun.log`, MTRR part).
- **Raw samples weren't kept.** Only the means and the minimum went into `logs/bm-mtrr-rerun.log`; the 100 ms samples were deleted with the scratch dir.

The kind is `bug:low`, because denial of service alone isn't a security issue under Qubes rules. It goes to a tracker note.

## FINDING-03

- **Live crash.** On the shipped R4.4 `xen-runtime-4.22.0-1.18`, `xenstore-chmod @releaseDomain n0 r32757` run as dom0 root crashed xenstored: SIGSEGV in `domain_alloc_permrefs()` from `do_set_perms()` (systemd-coredump backtrace). The daemon was not restarted. So restoring R4.4's own default permission by hand crashes xenstore.
- **Duplicate.** Our own `patches/verified/ecosystem-xenstored-20261211/07-xen-staging-xenstored-0005-domid-any-null-deref-v2.patch` covers it: "[RFC PATCH v2 5/6] tools/xenstored: fix NULL dereference for DOMID_ANY from socket clients", with the same `feature_available()` fix. It was mailed to xen-devel on 11 Dec, and advisory 60 lists the message-id `<email>` and the row "DOMID_ANY NULL dereference: Downgraded. Only dom0 root can reach it through the 0600 socket." The finder's "zero duplicates" was wrong.
- **Upstream staging not rechecked.** lore is behind a bot check and aws has no upstream staging clone. The first verifier reported staging `5ff7769ab6` unchanged.

Nothing to send: it is a non-security, dom0-only bug, and it is already reported.

## LEAD-01

Clean rerun on perf2bm, same host state as above: a PVH XTF domain with 4 vCPUs pinned to pCPUs 8, 4, 6 and 10, and 300 ms phases.

| Run | Control switches | Race switches | Over 1 ms (control / race) | Worst cycles (control / race) |
|---|---:|---:|---|---|
| 1 | 64,485 | 40,609 | 0 / 0 | 444,024 / 204,526 |
| 2 | 64,296 | 40,545 | 0 / 0 | 633,458 / 127,818 |

The loop converges, and the race's worst case stays below the control's. This matches the finder's and the first verifier's runs. It stays a `bug:low` code note in the tracker.

## Latent and known notes

- **`relocate_portio_handler()`:** the `=`-for-`==` is in `xen/arch/x86/hvm/intercept.c`, at line 317 on R4.3 and line 308 on R4.4, not `io.c:308`. It is latent, as described.
- **`hvm_next_io_handler()`:** it is at `intercept.c:260` on R4.3 and `:251` on R4.4, not `229-240`. It does increment past `NR_IO_HANDLERS` before `domain_crash()`, which is latent.
- **Not rechecked:** I didn't recheck XSA-510, advisories 45 and 06, `XK-e2e2` or the R4.4 XSA gap beyond what the finder and the first verifier cite.

## perf2bm cleanup, step 1 of the brief

These ran under `flock /root/e2e/LOCK`, with START/END lines in `/root/e2e/SWAP.log` (boot_id `e9a577f1-113b-43c8-89f9-a1968ce39ff8`).

- **Checks before removing anything:** neither name was known to qubesd or running in Xen, libvirt showed "shut off", `qubes.xml` had no mention, exactly 8 `vm-e2e-xenver-*` LVs existed and none was open, and both appvms dirs were empty.
- **Removed:**
  - the libvirt definitions `e2e-xenver-watch` and `e2e-xenver-victim` (`virsh undefine`)
  - the LVs `vm-e2e-xenver-{watch,victim}-{private-snap,root-snap,private,volatile}`, snapshots first
  - the empty dirs `/var/lib/qubes/appvms/e2e-xenver-{watch,victim}` (`rmdir`)
- **Kept:** the template LV `vm-fedora-44-xfce-root`, untouched.
- **`qvm-create` check:** it created both freed names again. They started, served as the R4.3 control above, and were removed with 0 LVs, dirs or libvirt definitions left.
- **At the end:** my XTF runs left nothing, only dom0 is running, and my scratch files on perf2bm are deleted (`logs/perf2bm-cleanup.log`).

## Other hygiene

- **R4.4 lab:** a private qcow2 overlay of `/srv/e2e/p855/vm/p855.qcow2` in my lane dir on aws (4 vCPUs, 12 GB, `mem-merge=off`). aws3, aws4 and e2e1 timed out on SSH, and aws had 62 GB available. The overlay was stopped with QMP quit and deleted, and so was my backing-file note. The p855 base mtime is unchanged (18:28:47Z).
- **Aborted first R4.4 run:** my `qrun` helper's `</dev/null` overrode the script copy, so the watcher never ran. It is kept as `logs/r44-finding02-aborted-run.log` and none of its output is used. The real run is `logs/r44-finding02-live.log`.
- **No posts, no subagents, no queue items:** nothing was posted, mailed or queued, and no subagents were started.

## Style-check answers

- **`README.md` of the proof folder** (`--kind issue`): 0 FAIL. The one WARN is `models-line`: this file is the proof page, where the per-step model list belongs.

## Model record (from this lane's `out.jsonl`)

| Step | Model |
|---|---|
| perf2bm cleanup, R4.3 control, R4.4 lab boot and runs, bare-metal reruns | Claude Opus 5.5 |
| Source checks, duplicate check, kind and routing judgement | Claude Opus 5.5 |
| Proof README, SUMMARY.md, verdicts.json | Claude Opus 5.5 |

All 175 assistant messages counted in `out.jsonl` before this file came from `anthropic/claude-opus-5-5`, and no refusal fallback answered. Cross-family status:

- **FINDING-02 and FINDING-03:** found by Gemini 4 Neon and first verified by Gemini 4 Neon/Carbon. This lane is their first non-Gemini check.
- **FINDING-01 and LEAD-01:** found by Claude Opus 5.5, so this lane is the same family as the finder. Their other-family check is the Gemini first verifier, whose Intel run overlapped the openQA session; its AMD run is the remaining Gemini evidence.

## Files

Lane dir on aws: `/srv/qubes-lab/runs/completion-20261212/ENTRY-XEN-20261217-ver2/`.

| Path | Content |
|---|---|
| `proof-for-publish/QubesOS__qubes-vmm-xen__rdevel-4.22.0-releasedomain-watch/` | Proof folder for FINDING-02: README by Claude Opus 5.5, 5 logs, 4 scripts; `git check-ignore` clean |
| `logs/r44-finding02-live.log`, `logs/r43-finding02-control.log` | FINDING-02 runs (raw) |
| `logs/r44-finding03-live.log` | FINDING-03 live crash |
| `logs/bm-mtrr-rerun.log`, `logs/bm-tsrace-rerun.log` | FINDING-01 and LEAD-01 reruns |
| `logs/perf2bm-cleanup.log` | Step 1 |
| `logs/r44-boot.log`, `logs/r44-pkg-keys.txt`, `logs/r44-state-before-rerun.log`, `logs/r44-com1-boot.log`, `logs/r44-finding02-aborted-run.log` | Lab records |
| `scripts/` | Every script and config used |
| `verdicts.json` | Machine-readable verdicts |
