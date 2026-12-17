XFAM: 1 confirmed, 9 downgraded, 1 refuted, 0 duplicate

# EXP-U33 cross-family review (EXP-U33-XFAM)

Reviewer: anthropic/claude-opus-5-5 for every step. Every assistant message of this session is Opus; no refusal fallback answered (SUMMARY.md has the count).

Code was re-read at the cited commits:

- xenvbd df4cd2c55715 (upstream master today) and db1af4dede92 (the QWT 4.3.0-1 pin)
- xenbus pin 1647577, xeniface pin 7b8732c, xenvif pin 94853a0
- pvdrivers b3a10ee (libxenvchan), qubes-core-agent-windows 02d51a15
- QWT-NG ad7da1c68d90 and today's HEAD f30bc100

Raw logs were re-read from `EXP-U33-ver/logs/` and `EXP-U33/finding-01/poc/`. Their provenance was checked in both lanes' transcripts (section 5).

"downgraded" means a bug, not a security issue, for the reason in the row. Both lanes already called F02-F09 bugs. I checked the security reading a careful reviewer could make, and the row says why it fails.

| Finding | Verdict | Kind:priority | Reason | Evidence |
|---|---|---|---|---|
| U33-F01 xenvbd: backend changes `sector-size` on a live disk, frontend walks past the SG list | confirmed | sec:mid | A compromised qube that provides a block device to a Windows qube makes the Windows PV disk driver send it pages of unrelated guest memory. All four grounds are shown live on bare metal (section 1). Mid, not high: the setup is opt-in, the attacker can't choose which pages leak, and the read-path write into foreign pages is in the code but was never observed. | `EXP-U33-ver/logs/f01-{control,stock-attack,patched,patched-regression,reverted}.log`; `EXP-U33/finding-01/poc/perf2bm-pv-e2e-3arm.log`, `perf2bm-arm3-bugcheck.log`; xenvbd df4cd2c5 `frontend.c:887-897,1863-1869`, `target.c:232-239`, `ring.c:738-822,849,926-931,1067-1068,1267-1277`, `adapter.c:1675-1692` |
| U33-F08a QWT-NG updates relay: allowlist bypass (userinfo, `?`, `#`) and request pipelining | downgraded | bug:low (lanes: mid) | No Qubes boundary is crossed. The attacker is a process inside the TemplateVM, and Qubes' own updates proxy already lets Linux templates reach any host: `tinyproxy-updates.conf` allows 127.0.0.1 and 10.137.0.0/16 and CONNECT to 443/873, and its blacklist holds only 10.137.255.254 and 127.0.0.1. QWT-NG itself lets winget reach any host (ADR-updater section 18 point 7, arkenoi/qubes-win-idd-driver#4). The WU/DO/BITS allowlist is project policy, not containment. The bypass was shown live; no user has reported it. | `EXP-U33/finding-08/poc/perf2bm-qwtng-3arm.log`; QWT-NG `docs/ADR-updater.md:80,657-668`; qubes-core-agent-linux 4f3a093e `network/tinyproxy-updates.conf`, `network/updates-blacklist` |
| U33-F08b QWT-NG `guest_run_ps`: script hashed, then run, from a user-writable folder | downgraded | bug:low (lanes: mid) | This is user to SYSTEM inside the same Windows qube, which Qubes doesn't treat as a boundary. Our own QubesOS/qubes-issues#11362 (the same kind of SYSTEM escalation in QWT) carries `P: minor` and no security label. QWT-NG creates its user in Administrators (`packaging/dom0/autounattend.xml.in:107`), so by default the swapping process is the admin's own unelevated process, which makes this a UAC bypass. Only the `qwt-ng office-*` commands call it. The race itself was never run (source only). The code is unchanged at HEAD f30bc100. | QWT-NG `packaging/dom0/qwt-ng:126-132` at ad7da1c6 (`:122-128` at HEAD); `docs/ADR-uac.md` section 3 "Cost" and section 9; QubesOS/qubes-issues#11362 |
| U33-F07a qrexec-wrapper logs a peer's stderr chunk with `%S`, without a terminator | downgraded | bug:low | The over-read goes only into the local log (`qrexec-wrapper.c:451`) and never back to the peer qube. The worst cross-qube effect is a crash of that one call, which is DoS. It is already in tracker adv40 as F7; there is no upstream issue or PR. | qubes-core-agent-windows 02d51a15 `src/qrexec-wrapper/qrexec-wrapper.c:434-452`; `EXP-U33/finding-07/poc/srcbound-qrexec-wrapper-3arm.log` |
| U33-F07b Windows libxenvchan: barrier, notify flag, `pos += -1` wrap, event handle leak | downgraded | bug:low | `do_send` returns -1 only when the local `XcEvtchnNotify` call fails (`io.c:140-145,299-302`). The peer controls the notify bits but can't make our own notify fail, so it can't drive the wrap at `io.c:375`. The barrier and flag problems lose wakeups, which means hangs. | pvdrivers b3a10ee `src/libxenvchan/io.c:121-150,279-306,350-395`; `EXP-U33/finding-07/poc/srcbound-libxenvchan-3arm.log` |
| U33-F02 xenvbd: `multi-queue-max-queues = 0` divides by zero | downgraded | bug:low | The block backend crashes the Windows qube it serves. DoS-only isn't security under the Qubes threat model (EXP-RULES, qubes-devel steer). | `EXP-U33/finding-02/poc/srcbound-xenvbd-3arm.log` |
| U33-F03 xenvbd: unbounded `rsp_prod` poll and `__WaitState` without a timeout | downgraded | bug:low | DoS-only (hang). | `EXP-U33/finding-03/poc/before-after.txt` (standalone model only) |
| U33-F04 xenvif: RX fragment leaks and `1 << extra->type` | downgraded | bug:low | The leaks exhaust pool memory, which is DoS. The shift can only forge the GSO or HASH bit (`receiver.c:2128,2222-2235`), and the NetVM can set those with a real extra anyway. No cross-qube read or write. | xenvif pin 94853a0 `src/xenvif/receiver.c:2122-2245`; `EXP-U33/finding-04/poc/srcbound-xenvif-vchan-3arm.log` |
| U33-F05 xenvif: unbounded spins at DISPATCH_LEVEL | downgraded | bug:low | DoS-only (hang). | `EXP-U33/finding-05/poc/before-after.txt` (standalone model only) |
| U33-F09 xennet: uninitialised upper bits of the 802.1Q info | downgraded | bug:low | The uninitialised bits stay inside the Windows qube's NDIS stack, and nothing reaches another qube. Not reproduced (`reproduced: false`). | `EXP-U33/finding-09/report.md` |
| U33-F06 xenbus `StorePermissionToString`: `ASSERT(BufferSize > 1)` only | refuted | none (latent hardening, tracker note) | No attacker can reach it. xeniface rejects more than 255 permissions (`ioctl_store.c:346`, pin 7b8732c). The caller formats into a `XENSTORE_PAYLOAD_MAX` (4096-byte) buffer (`store.c:2159,2182`), and 255 entries need at most 1785 bytes. No backend input is involved, and admin to kernel inside a qube isn't a Qubes boundary. | xenbus pin 1647577 `src/xenbus/store.c:2075-2120,2155-2194`; xeniface pin `src/xeniface/ioctl_store.c:339-359,420` |

## 1. U33-F01 in depth

### Security grounds

A compromised qube that provides a block device to a Windows qube controls its own XenStore backend node `sector-size`. Examples are sys-usb exporting a USB drive, or any qube exporting a disk image with `qvm-block`. By raising the value on a live disk (512 to 4096), it makes the Windows qube's PV disk driver send it pages of unrelated Windows guest memory with each write. That crosses the qube boundary: Windows qube memory reaches the storage qube. The affected driver is xenvbd.sys <public-ip> in Qubes Windows Tools 4.3.0-1; upstream master df4cd2c5 has the same code. The precondition is a Windows qube with QWT and a block device attached from the attacker's qube, which is opt-in and uncommon.

Shown live on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, KSM off) with Windows 11, stock QWT 4.3.0-1 and Driver Verifier off: one 4 KiB raw write reached the backend as 32 KiB carrying 22,594 bytes of other guest memory, 16 KiB of which was another process's buffer. The control and patched runs leaked nothing.

### What each run shows

| Run (lane, host) | xenvbd.sys | Backend change | 4 KiB write: foreign bytes at the backend | 512 B write at +0xE00: foreign bytes | Victim lines at the backend | Reads |
|---|---|---|---|---|---|---|
| control (ver, perf3bm 14:14) | <public-ip> stock | none | 0, data at the right offset | 0 | 0 | zeros, right offset |
| stock-attack (ver, perf3bm 14:17) | <public-ip> stock | 512 to 4096 | 22,594 in 7 extra pages, data at 8x the offset | 1,579 | 256 (4 pages) | attacker data from 8x the offset |
| patched (ver, perf3bm 14:20) | <public-ip> (finder's patch) | 512 to 4096, ignored | 0, right offset | 0 | 0 | zeros, right offset |
| reverted (ver, perf3bm 14:33) | <public-ip> stock | 512 to 4096 | 2,328, 8x the offset | 1,643 | 0 | attacker data from 8x the offset |
| finder arms (perf2bm 12:42, Driver Verifier on) | stock, <public-ip>, stock | 512 to 4096 | not measured | not measured | not measured | stock: GPT volume lost and 4x Event 51; patched: 512 kept, volume kept; reverted: bugcheck 0x1a (0x1233, 0x89073) |

In both stock runs the 16 KiB write failed with err 1117 and an Event 153 retry. The victim's own integrity check stayed at `corrupted_lines=0` in every run. The regression run on <public-ip> passed with genuine 4096-byte and 512-byte disks, and C: and qrexec kept working (`f01-patched-regression.log`).

All verifier runs share the same host state: BOOT_ID 3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d, KSM_RUN=0, xen-hypervisor-4.19.6-7.fc41, qubes-core-dom0-4.3.53-1, Windows 10.0.26300.9457, Driver Verifier flags 0x00000000. The change ran as root inside the backend qube (`xenstore-write backend/vbd/<win>/<dev>/sector-size 4096`, then `XS_WRITE_OK`), and dom0 read back 4096. The stock driver's sha256 `ab8487bf...` is the one installed from the ISO in the official qubes-windows-tools-4.3.0-1.fc41 RPM (finder transcript, media build at 07:10 UTC).

### Mechanism

Re-read at df4cd2c55715; the pin db1af4dede92 has the same code.

1. The backend watch thread re-reads the disk info whenever the disk is active (`frontend.c:1863-1869`). `FrontendReadDiskInfo` accepts any power of two of at least 512, with no upper cap and no rule against changes after connect (`frontend.c:887-897`).
2. `TargetReadWrite` checks only that the extent fits the disk (`target.c:232-239`). It never checks that `TransferBlock << SectorShift` sectors fit `Srb->DataTransferLength`.
3. `BlkifRingPrepareReadWrite` sizes the request as `Cdb_TransferBlock(Srb) << SectorShift` (`ring.c:849`). A 4 KiB write that Windows still sizes in 512-byte blocks becomes 64 blkif sectors (32 KiB) at 8 times the offset.
4. `AdapterGetNextSGEntry` bounds `SGIndex` only with a debug `ASSERT3U` (`adapter.c:1675-1677`). In release builds the walk reads entries past `NumberOfElements` and returns their PFNs.
5. Aligned segments grant that PFN to the backend (`ring.c:822`): read-only for writes, writable for reads. Unaligned segments map it into a bounce MDL. For writes the page is copied out (`ring.c:772-816`); for reads the backend's data is copied back in (`ring.c:1273-1277`).

### The verifier's stronger impact claim, part by part

| Claim | Status | Why |
|---|---|---|
| Unrelated guest memory reaches the backend, silently, with Driver Verifier off | shown | Both stock runs leaked (22,594 + 1,579 and 2,328 + 1,643 foreign bytes); the control and patched runs leaked 0. Every write reported success except the 16 KiB one, and nothing crashed. |
| It includes another process's memory | shown once | In the stock-attack run, extra pages +0x4000 to +0x7000 of the shifted write hold 256 lines of the victim's secret buffer. The reverted run had no victim lines. |
| Exfiltration of guest RAM in general | overstated | The backend gets whatever PFNs the stale entries past the list hold, and it can't choose an address. The victim pages came in address order. That fits stale entries left by the victim's own 1 MiB unbuffered writes to C: through the same xenvbd adapter (an inference). The victim wrote its secret buffer to disk all the time, which made those pages likely candidates. On a real system the candidates are pages of recent disk I/O, such as file data and paging I/O. |
| Out-of-range pages are granted writable on reads | code only, not observed | `ring.c:822` (ReadOnly is FALSE for reads) and `ring.c:1274` make this follow from the code. But no grant-level trace was captured, and the victim's check stayed at `corrupted_lines=0` after the read phase. The backend corrupting guest memory is plausible, not demonstrated. |
| Bugcheck 0x1a/0x1233 with Driver Verifier on (finder) | shown once | Event 1001 after reboot records 0x1a (0x1233, 0x89073, 0x1, 0x0): a driver mapped a page that wasn't locked. That fits the bounce MDL path. It happened in one run and was not repeated. |

Timing: the leak hits I/O that Windows still sizes with the old block size. In the verifier's runs that was every write in the few seconds after the change. In the finder's arm 1, a later geometry query showed Windows had switched to 4096-byte sectors, so a real attacker would repeat or time the change.

### Threat-model placement

- Qubes: in scope. Qubes treats a qube that provides a device as able to attack the qube using it (device handling security page). It issued QSB-082 for XSA-403, where Linux disk and network frontends leaked unrelated data to an untrusted backend: https://www.qubes-os.org/news/2022/07/05/qsb-082/. F01 is the same class of leak in the Windows disk frontend, and it leaks whole pages rather than the rest of one page.
- Xen Project: outside its security scope. Lines 559-563 of SUPPORT.md (master) mark Windows blkfront "Supported, with caveats" and say the "Windows frontend currently trusts the backend; bugs in the frontend which allow backend to cause mischief will not be considered security vulnerabilities". Tu Dinh repeated this on win-pv-devel (2026-12/msg00075). Under D4.1a this changes where and how the bug is reported, not its kind under the Qubes threat model.

### Duplicates

None found. Searched:

- our tracker, for sector-size, SectorShift and AdapterGetNextSGEntry
- `tracker/docs/submissions.md`, which lists only qubes-issues#11361, a different xenbus/xenvbd issue
- the JUDGE-QUEUE, which holds only the two EXP-U33 F01 items, both held
- GitHub search: QubesOS/qubes-issues for xenvbd and for sector-size, QubesOS/qubes-vmm-xen-windows-pvdrivers, and author:faycalbaklouti xenvbd
- the win-pv-devel thread indexes from 2026-09 to 2026-12, where the only xenvbd threads are the October annotation and sync series

Upstream xenvbd master is still df4cd2c55715, so the bug is unfixed there.

### Where it should go

1. Upstream fix owner (Xen Project, xenvbd): a public bug report to win-pv-devel@lists.xenproject.org that describes the fix shape and carries no patch. Tu Dinh can't take unsigned patches and offered to rewrite a fix from a description (msg00075). It should not go to security@xenproject.org, because of SUPPORT.md above.
2. Qubes, which ships the bug in QWT 4.3.0-1 through the pvdrivers pin db1af4dede92: no downstream PR. Qubes takes PV driver changes from upstream (#11361 was closed with that answer; marmarek's QubesOS/qubes-vmm-xen-windows-pvdrivers#4 "Update PV drivers" is open). Under our public-research rule, the Qubes-side item is a short public qubes-issues ticket, filed after the upstream report. It uses the regular Bug report template, its title ends in `[sec:mid]`, and it puts the security grounds first, then the workaround (don't attach block devices from less trusted qubes to Windows qubes) and a link to the upstream report. Qubes policy would also allow the security team, since the claim bar is met; pick one channel, never both.
3. Writers: a Fable 5.2 writer (Opus 5.5 if Fable declines) writes both texts from scratch from the evidence, then the council, then the judges. Don't send the held mail `EXP-U33-ver-xenvbd-sector-size-report` or the held RFC `EXP-U33-xenvbd-sector-size-sg-rfc`: Gemini wrote both (section 5). Gemini also wrote both proof READMEs (`EXP-U33/proof-for-publish/xenproject__xenvbd__sector-size-and-sg-bounds/` and `EXP-U33-ver/proof-for-publish/xenproject__xenvbd__live-sector-size-memory-leak/`), so they need an Opus or Fable rewrite before publication. The raw logs and the Opus-written PoC (`EXP-U33-ver/lab/poc/*`, `run_f01.sh`) can be reused.

### Is there a tested fix?

Not one that can be sent. The finder's patch, built as xenvbd <public-ip>, was tested end to end. In the verifier's patched run it leaked 0 bytes and genuine 4096- and 512-byte disks still worked; in the finder's patched arm under Driver Verifier it kept 512-byte sectors. But it can't go out as it is:

- Gemini wrote it (section 5), so under the user's rule it can't be submitted.
- Its `__BlkifRingPrepareSrb` hunk is a regression, as the verifier's review says and the code confirms. Every prepare failure already sets `SRB_STATUS_ERROR` (`ring.c:926-931`). The new `== SRB_STATUS_PENDING` condition therefore stops transient shortages from being turned into `SRB_STATUS_BUSY` at `ring.c:1067-1068`, so StorPort stops retrying them. Those shortages are a missing request, segment, bounce buffer, mapping or grant.
- The reworked fix has not been built or run. Its shape: a transfer-length check next to `DiskInfoIsValidExtent` in `TargetReadWrite`; rejecting `sector-size` above PAGE_SIZE and live changes while connected; a release-build bound in `AdapterGetNextSGEntry`; and no change to `__BlkifRingPrepareSrb`. Of those, the length check is the part that holds whenever the value changes.

### Not rerun

There was no lab run. The confidentiality result already settles kind and priority, and the evidence and the code agree. Showing the read-path write into foreign pages would only matter for raising the priority above mid. That needs a new instrumented run (for example a canary in another process's I/O buffer during the read phase), not a repeat of these runs.

## 2. U33-F06 (refuted as security)

The finder refuted userspace reachability itself and the verifier agreed; my own reading confirms it. The only caller formats permissions into a 4096-byte buffer. xeniface, the only interface that hands user-supplied permissions to it, rejects more than 255 permissions, which need at most 1785 bytes, so `BufferSize > 1` always holds. The debug-only assert is a latent kernel-API contract. It stays a tracker note: there's no attacker, no boundary and nothing shown.

## 3. QWT-NG F08a and F08b: kind

Both are bugs under the Qubes threat model and under QWT-NG's own documents.

F08a. The attacker is any process in a Windows TemplateVM running QWT-NG that can drive Windows Update, Delivery Optimization or BITS (ADR-updater: the allowlist stays for them "since any user can drive them"). What it gets is reaching hosts outside that allowlist through the relay and `qubes.UpdatesProxy`. That is not a boundary in Qubes terms. Linux templates already reach any host through the same proxy, and QWT-NG's owner chose to let winget reach any host. The bypass was shown live in three arms on perf2bm. Lanes said mid; I'd rate it low, because it is a gap in a project's own policy and no user has reported it.

F08b. The attacker is a process running as a user whose `Documents\QubesIncoming` folder the SYSTEM wrapper searches (any user's, `C:\Users\*`). The effect is code running as SYSTEM in the same qube, by swapping the script between `Get-FileHash` and `& $s`. The precondition is that dom0 runs `qwt-ng office-install` or `office-activate` while the process waits. Nothing was shown: only the fix's staging folder ACL was checked live. Qubes doesn't treat accounts inside one qube as a boundary (#11362 got `P: minor`, no security label). In QWT-NG's default setup the user is an administrator, so this is a UAC bypass, and QWT-NG's ADR-uac describes the admin barrier as reducing attack surface, not as isolation. A demonstrated race would not change the kind, so I didn't run one. Lanes said mid; I'd rate it low.

## 4. The verifier's security-to-bug calls (task step 2)

The finder proposed only F01 as security, and the verifier kept it, so the verifier downgraded nothing from sec. It did rule on the security reading of the other ten, and each reason holds:

- F08a: outside the threat model. Checked against `tinyproxy-updates.conf` and ADR-updater section 18.
- F08b: intra-qube. The verifier cited #11362, which is our own issue text, not a maintainer ruling. The conclusion still holds: maintainers labelled #11362 `P: minor` with no security label, and the default admin account makes this a UAC bypass.
- F07a, F07b, F02, F03, F04, F05 and F09: no cross-qube read or write; each is DoS-only or stays inside the qube. Checked in the code (rows above).
- F06: no attacker can reach it. Checked in the code.

No security issue was put down without a reason.

## 5. Record corrections (from the transcripts)

Finder EXP-U33 (three sessions):

- Fable 5.2: 36 messages, orientation only (rules, prior work, clones, list archive, state recovery). It made no edits.
- Every edit to patched sources came from Gemini.
  - gemini-4-carbon, 09:54-10:03 UTC: xenvbd upstream and pin, xenbus, xennet, xenvif, qrexec-wrapper, libxenvchan, and the QWT-NG relay and `qwt-ng`.
  - gemini-4-neon, 10:45-12:48: the xenvif and relay re-edits and the re-exports. The F01 RFC was exported at 12:48:59.
- The 71 gateway Opus messages were connection errors with no content.
- So `patch_author_model: anthropic/claude-fable-5-2` is wrong for every patch, in findings.json, in SUMMARY.md and in the queue notes.

Verifier EXP-U33-ver:

- Opus wrote the PoC set, `run_f01.sh`, the provision scripts, `f01-patch-review.md` and the held note on the finder's RFC (13:10-13:30).
- gemini-4-neon wrote `swap_f01.sh`, `snap_screen.sh`, `trigger_qwt.sh`, `reg_4k.sh` and three edits to `run_f01.sh`. It also ran every live arm (14:14-14:34) and wrote the proof README, the mail text, the queue JSON, `recipients.txt` and SUMMARY.md (14:38-14:40).
- The verifier's SUMMARY says Opus wrote the README, the mail text, `reg_4k.sh` and all final verdicts. That is wrong.
- Neon's three edits to `run_f01.sh` only fix disk detection, output parsing and cleanup. The trigger, the victim, the backend scan and the mutation are Opus's code and unchanged.

Log provenance: every F01 log was written by `tee` on perf3bm and fetched with scp, and no write or edit call touched a log file.
