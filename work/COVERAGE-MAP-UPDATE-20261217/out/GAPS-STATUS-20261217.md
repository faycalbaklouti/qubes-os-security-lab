# Round 5 coverage gaps: results and submission state (17 December 2026, 14:45 UTC)

Internal record for the orchestrator, for goal criteria A2 (every ranked gap has a finished review), A3 (each review has a verifier of another model family) and A4 (each confirmed finding has a submission decision). R = `/srv/qubes-lab/runs/completion-20261212` on aws. The ranked gaps and briefs are in `R/COVERAGE-GAPS-20261217/PLAN.md` section 3. What is still missing is in `R/COVERAGE-MAP-UPDATE-20261217/OPEN.md`.

Six of the seven ranked gaps have a finished review and a finished cross-family verifier. EXP-U69 (rank 3, Linux Xen back ends) has only a source pass with eight unrun leads; it is running its live part now and has no verifier. Round 5 confirmed three security findings, and all three are held before submission: EXP-U67-01 and EXP-U70-F01 on proof-folder checks, EXP-U71-F02 on an unclean council record.

## How the model families were counted

For each lane, every finished assistant message (`message_end`, role assistant, no error stop) in `/srv/lanes/<lane>/out.jsonl` and its `attempt-*` copies on aws2 was counted by provider and model, then checked against the lane's session file under `/root/.omo/agent/sessions/`. Both sources agree. The counts are lower than some lanes' own counts, which also include errored turns or tool events; the family split is the same. One lane's own model record is wrong (LHF-SWEEP-SH-RUST-20261217-ver, below).

| Gap | Finder lane: finished messages | Verifier lane: finished messages | Families differ |
|---|---|---|---|
| EXP-U67 | Gemini 81 (4 Neon 63, 4 Carbon 18); one Opus attempt failed with a 404 and produced nothing | Claude Opus 5.5 132 (128 in the 03:23Z run, 4 in the 14:27Z resume); GPT 6.3 Astra 38 in the 14:27Z resume, which wrote only STATUS | yes |
| EXP-U68 | Claude Opus 5.5 192 | Gemini 4 Neon 32 | yes |
| EXP-U69 | Gemini 4 Neon 37 (source pass, 01:55Z); Claude Opus 5.5 9 so far (resume at 14:27Z, running) | not started (`/srv/lanes/EXP-U69-ver/lane.conf`: `anthropic/claude-opus-5-5 max`) | not yet: the configured verifier is Claude, and the finder's live part now runs on Claude |
| EXP-U70 | Claude Opus 5.5 159 | Gemini 4 Neon 54, Gemini 4 Carbon 9 | yes |
| EXP-U71 | Gemini 4 Neon 79 | Claude Opus 5.5 102 | yes |
| EXP-U72 | Claude Opus 5.5 532 | Gemini 4 Neon 38 | yes |
| EXP-U73 | Gemini 4 Neon 219 | Claude Opus 5.5 91 | yes |
| LHF-SWEEP-C | Gemini 4 Neon 47 | Claude Opus 5.5 85 | yes |
| LHF-SWEEP-PY | Gemini 4 Neon 30 | Claude Opus 5.5 81, Claude Fable 5.1 15 (GPT 6.3 Astra: 3 flagged, none finished) | yes |
| LHF-SWEEP-SH-RUST | Gemini 4 Neon 45 | Claude Opus 5.5 66, Claude Fable 5.1 30 (GPT 6.3 Astra: 10 flagged by OpenAI's filter, none finished) | yes. Its SUMMARY says GPT 6.3 Astra did every verdict; the transcript shows the Claude turns wrote SUMMARY.md, STATUS and the verdicts, and every GPT turn was a refusal. Its model line needs a correction before anything quotes it |

## Gap by gap

### Rank 1: EXP-U67, Xen guest-registered areas, remote vCPU updates and grant tables (rows 1, 95)

Review EXP-U67 (done, Gemini): every guest-area path after XSA-552 clean on 4.19.6-9, stable-4.22 and staging; `grant_table.c` (4,442 lines), its compat file and `hvm/grant_table.c` read line by line; grant v2 unreachable under Qubes patch 1015 (also run live); patches 0513 and 0514 equal xenbits XSA-552. Verifier EXP-U67-ver (Opus, live on nested KVM, KSM off; STATUS `blocked`, see below).

| Lead | Verdict | Verifier's line | State |
|---|---|---|---|
| EXP-U67-01 `GNTTABOP_cache_flush` at a page offset flushes into the next page | confirmed | "**confirmed** (security for Xen; DoS only for Qubes OS)", 3 of 3 host crashes on the shipped 4.19.6-9 release binary, backport of 5642a6055c returns `-ENOSYS` | Xen `sec:mid`, Qubes OS `bug:low`. Queued as `EXP-U67-ver-xen-gnttab-cache-flush-overrun` (mail to security@xenproject.org alone), held at 05:00Z by proof_step.py: the README names files `logs/A2-*` and 12 more patterns. The 14:27Z resume (GPT 6.3 Astra, file checks only) found all 13 log pairs present and the checker reading the wildcards as literal paths. Council not run. |
| EXP-U67-02 `domain_kill()` releases grants before `pci_release_devices()` | downgraded | "**downgraded** to hardening: the order is real, but no attacker-controlled path keeps a device assigned at destroy" | `bug:low`, tracker note `tracker-notes/EXP-U67-02-teardown-order.md` |
| EXP-U67-N01 R4.4 `main` lacks XSA-552 | confirmed, informational | "**confirmed**, informational: R4.4 isn't released" | tracker note |
| EXP-U67-D01 to D04 | duplicates | D01 = XSA-552 (11327-02, stays held, never mail); D02 = XSA-520; D03 = 11327-09; D04 = advisory 22 | nothing to send |

### Rank 2: EXP-U68, Xen p2m changes against IOMMU flushes and GFN bounds (rows 1, 3, 95)

Review EXP-U68 (done, Opus): no reachable sibling of XSA-537 or 538 in 4.19.6-9, 4.22.0-1, stable-4.22 or staging; 11 live arms (Bochs AMD NPT, QEMU/KVM Intel EPT). Verifier EXP-U68-ver (done, Gemini, 8 independent arms, RPM signatures and disassembly).

| Lead | Verdict | Verifier's line | State |
|---|---|---|---|
| EXP-U68-S1 XSA-538 GFN truncation live on AMD NPT (4.19.6-7 and R4.4 4.22.0-1.18 alias, 4.19.6-9 rejects) | confirmed, status update of a known gap | "**confirmed** (known gap status update; duplicate of `EXP-U60-02` / `EXP-U16-01`)" | tracker only; proof folder `EXP-U68/proof-for-publish/QubesOS__qubes-vmm-xen__xsa-538-gfn-bounds-live/` waits for the publisher |
| EXP-U68-H1 PV grant unmap releases before the IOMMU result | confirmed, hardening | "**confirmed** (hardening only; non-security)" | `bug:low`, tracker only |
| EXP-U68-N1 foreign p2m reference dropped before the flush | confirmed, not reachable in Qubes | "**confirmed** (not reachable in Qubes; fixed upstream)" | nothing |
| covered-clean F23 (teardown) | coverage claim refuted | "**refuted (coverage gap)** — duplicate of `EXP-U67-02`" | handled under EXP-U67-02 |

### Rank 3: EXP-U69, Linux Xen back ends after XSA-544 to 547 (row 10)

Review EXP-U69: source pass done (Gemini: all Xen driver files of 6.18.68 and 7.3.9 and the delta, no dynamic run); its STATUS was `blocked: waiting for the host Xen update` until the resume at 14:27Z, which runs on Claude Opus 5.5 (STATUS moved to `STATUS.prev-20261217T142734Z`; transcript last written 14:43Z). Verifier: none.

| Lead | Finder's tag | Verdict | State |
|---|---|---|---|
| EXP-U69-01 netback zerocopy completion after `vfree(vif->queues)` | `sec:mid` candidate | unverified | nothing queued (finder wrote no queue item, as Gemini may not) |
| EXP-U69-02 pciback op against teardown during detach | `sec:mid` candidate | unverified | same |
| EXP-U69-03 scsiback put against remove (not loaded in Qubes) | `sec:low` | unverified | tracker only by the finder's route |
| EXP-U69-04 to 08 (netback GSO read, rx spin, privcmd ioreq bounds, blkback drain race, hygiene) | `bug:low` | unverified | tracker only |

### Rank 4: EXP-U70, R4.4 VirtIO-GPU second pass (rows 40, 97)

Review EXP-U70 (done, Opus): all 26 `qubes-dev` commits and the two xenbus commits read, frontend `890f069..2df70bc` read, nested Xen 4.19.6-9 live arms. Verifier EXP-U70-ver (Gemini; work done, STATUS `blocked` because a Gemini session may not write the proof README).

| Lead | Verdict | Verifier's line | State |
|---|---|---|---|
| EXP-U70-F01 privcmd ioeventfd on a PV backend maps the guest's ioreq page over a dom0 RAM page | confirmed, widened | "**confirmed (and expanded: `vma->vm_pgoff = pfns[0]` also corrupts `mapping->i_mmap` BST order ...)**" | `sec:low` (or `bug:low` if unreleased code is treated as EXP-U35 F01 was). Queued as `EXP-U70-ver-privcmd-pv-ioreq-alias` (new issue on QubesOS/qubes-issues), held at 04:42Z: its verifier README is missing, and the item asks for the orchestrator's unreleased-code decision, a Claude writer for the `i_mmap` part and a council. |
| EXP-U70-F02 payload-pool feature bit never negotiated | confirmed | "**confirmed (and upgraded from source-only to live kernel + compiler proof ...)**" | `bug:low`, tracker only |
| EXP-U70-ver-NEW-01 gntdev `int << PAGE_SHIFT` overflows after the `[XXX]` limit raise | new (verifier) | "**new finding (missed in `EXP-U70/covered-clean.md` ...)**" | `bug:low`, tracker only; found by the Gemini verifier and not checked by a second family |
| Mainline exposure, grant-table fixes, evtchn and gntdev eventfd | confirmed clean | "**confirmed**" | nothing |

### Rank 5: EXP-U71, R4.4 hypervisor second pass (rows 95, 98)

Review EXP-U71 (done, Gemini): 43 guest-facing files of EXP-U56's 68 read in full, 25 shown not guest-reachable, FRED beyond F01, 56 `dev-qubes` commits. Verifier EXP-U71-ver (done, Opus, Bochs FRED arms).

| Lead | Verdict | Verifier's line | State |
|---|---|---|---|
| EXP-U71-F02 FRED PV paths skip the PV speculation actions; `ibpb-entry` then leaves PV guests with no IBPB | confirmed, narrowed | "**confirmed, narrowed** (broad claim overstated ...)" | Xen `sec:low`. Queued as `EXP-U71-ver-fred-pv-ibpb-entry` (mail to security@xenproject.org); judge JQ-MAIL-XEN-U71-20261217 decided `hold` at 14:32Z: bytes and proof link pass (proof published at tracker commit 676ae588), the council record isn't clean. A Claude writer must answer both rounds in RESPONSES.md, revise, and rerun the council. |
| EXP-U71-F01 FRED SYSENTER returns with IF clear | confirmed, kind downgraded | "**confirmed; kind downgraded** (DoS only, Intel tech preview)" | `bug:low`, tracker only (proof folder `xen__x86-fred-sysenter-if/`) |
| EXP-U71-N01 patch 1016 leaves `cpufreq_xen_cnt = 1` | confirmed, widened | "**confirmed, widened**: also hits released R4.3 on Intel without HWP; matches open user report qubes-issues#10350" | `bug:mid`, tracker only by the 14 Dec stop. The verifier asks to raise it with the user, because it explains an open user-reported regression (OPEN.md). |
| EXP-U71-N02 bounce frame copies the 64-bit FRED `ssx` | confirmed in part | "**confirmed (bounce frame); cr2 part unverified**" | lane note only |
| EXP-U71-D01 domid patch lock leak | duplicate | "**duplicate** of QubesOS/qubes-vmm-xen#226 (ours, open)" | nothing |

### Rank 6: EXP-U72, dom0 update chain leftovers (rows 27, 96)

Review EXP-U72 (done, Opus): a hostile stand-in UpdateVM against a shipped 4.3.2 dom0 in a private nested lab (live cases: downgrades, forged and corrupt packages, delta RPMs, file-name tricks, template substitution and `template.conf`), 24 core-hours of `rpmcanon` differential fuzzing; no security finding. Verifier EXP-U72-ver (done, Gemini): "**Verdict: Confirmed (`No security finding`).**"

| Lead | Verdict | State |
|---|---|---|
| overall: a compromised UpdateVM can't make dom0 install unsigned, older or unintended packages | confirmed | nothing to send |
| four `bug:low` notes (`dnf5_api.py` `excludepkgs`, EXP-U1b delta-RPM correction, `rpmcanon` 2.6 KB leak, `--skip-start` error) | confirmed | tracker only |
| EXP-U72-ver-N1 major-Xen-upgrade check parses UpdateVM-chosen file names | new (verifier), `bug:low` | tracker only |

### Rank 7: EXP-U73, Whonix 18 leftovers (rows 51, 48)

Review EXP-U73 (done, Gemini): `icon-pack-dist` and `desktop-config-dist` read in full; live clock-step matrix on perf2bm with a local Tor network. Verifier EXP-U73-ver (done, Opus, live on perf3bm): "No EXP-U73 finding is a confirmed security issue."

| Lead | Verdict | Verifier's line | State |
|---|---|---|---|
| EXP-U73-01 gateway clock step leaves Tor without circuits; workstation sdwdate waits | downgraded `sec:low` to `bug:low` | "**downgraded** from sec:low. Mechanism confirmed. ... No security effect demonstrated" | tracker only |
| EXP-U73-02 `suspend-pre` fail-closed call has no effect | downgraded `sec:low` to `bug:low` | "**downgraded** from sec:low. Reproduced live, but the default-config result is the documented full-mode default" | tracker only |
| EXP-U73-03 `/run/backlight-tool-dist` 0777 without sticky bit | confirmed `bug:low` | "**confirmed** as bug:low" | tracker only |
| EXP-U73-04 three functional bugs in desktop-config-dist | confirmed with corrections | "**confirmed with corrections**" | tracker only |

## Other round-5 lanes

| Lane | Result | Verifier (families counted above) | State |
|---|---|---|---|
| LHF-SWEEP-C-20261217 | 7 leads in opt-in, legacy, Windows and library C code; no high-severity fruit in default boundary components | LHF-SWEEP-C-20261217-ver: "None of the seven leads is a security issue under the Qubes threat model"; leads 1 and 6 duplicates of tracker items | tracker notes only |
| LHF-SWEEP-PY-20261217 | 3 leads (openQA comment check, tfc pins, systemcheck canary size) | LHF-SWEEP-PY-20261217-ver: all three "downgraded", `bug:low`; the openQA one duplicates tracker patch 03, tfc duplicates open dependabot PRs | tracker notes only |
| LHF-SWEEP-SH-RUST-20261217 | 9 leads (udev quoting, lockfile CVEs, stubdom libusb and busybox, rust-vmm-xen and vhost-frontend WIP) | LHF-SWEEP-SH-RUST-20261217-ver: "None of the 9 leads is a security issue a Qubes user can be hit by"; leads 1, 3, 4 `bug:low`, the rest refuted | tracker notes only; fix the lane's model line (Claude, not GPT) |
| UPSTREAM-DELTA-20261217T0257Z | 10 commits in 4 repositories, no lead; two hardening notes (`qvm-set-wallpaper`, Thunderbird add-on) | not needed (no lead) | nothing |
| KERNEL-GNTTAB-DEFERRED-20261217 | false `WARN_ON()` in `gnttab_handle_deferred()` panics Whonix disposables (`kernel.warn_limit=1`); race shown and fixed on perf3bm | no verifier lane; the finder ran on Claude Opus 5.5 (287 finished messages); the judge verdicts of 14:30Z (mail) and 14:35Z (PR) are its review record | `bug:mid`, not a security finding. Sent: QubesOS/qubes-linux-kernel#1438 (14:37:51Z) and the patchless xen-devel report (14:35:28Z, `<email>`) |
| EXP-U36-LIVE-RUN (row 33) | on perf3bm: 03 absent, 04 present, 01, 02 and 06 not applicable on 4.3.2, 05 no verdict (GPT declined) | GPT 6.3 Astra verdicts on Claude-run outputs | proof folder not published; R4.4 run missing |

## Confirmed security findings of round 5, and where each stands

| Finding | Kind | Item | State at 14:45Z | Holding rule or decision |
|---|---|---|---|---|
| EXP-U67-01 Xen `GNTTABOP_cache_flush` overrun | Xen `sec:mid`, Qubes `bug:low` | `EXP-U67-ver-xen-gnttab-cache-flush-overrun` (mail, security@xenproject.org alone) | held | proof_step.py missing-file check (likely a checker bug with wildcards); council still to run |
| EXP-U70-F01 privcmd ioreq alias in `qubes-dev` | `sec:low` or `bug:low` (unreleased code) | `EXP-U70-ver-privcmd-pv-ioreq-alias` (new issue, QubesOS/qubes-issues) | held | README missing (Gemini verifier may not write user-facing docs, 14 Dec rule); orchestrator's unreleased-code routing decision; Claude writer and council |
| EXP-U71-F02 FRED PV IBPB skip | Xen `sec:low` | `EXP-U71-ver-fred-pv-ibpb-entry` (mail, security@xenproject.org) | held | judge JQ-MAIL-XEN-U71-20261217, 14:32Z: council record not clean (submission council rule, 14 Dec) |
| EXP-U69-01, EXP-U69-02 | `sec:mid` candidates | none | unverified | no live run, no verifier |

## Sent on 17 December (all channels; for the SUBMISSION-GAP table)

| UTC | What | Where | Record |
|---|---|---|---|
| 02:40:48 | SeaBIOS CBFS payloads run without a TPM measurement [sec:low] (EXP-U64-F02) | <email>, Cc Kevin O'Connor, Stefan Berger; `<email>` | done/SG-D2-EXP-U64-F02-FACTS-seabios-cbfs-payload-mail.md |
| 03:02:51 | SecureDrop Workstation: keyboard function of a USB storage device reaches sd-devices without a prompt (EXP-U37-04) | <email>; `<email>` | done/SG-D1-EXP-U37-04-FACTS-mail.md |
| 03:04:00 | Ask-prompt popup comment (EXP-U50-01, EXP-U65-01) | qubes-issues#6768, comment 7793523233 | done/EXP-U50-01-FABLE.md |
| 03:15:43 | qubes-mcp clone firewall [sec:low] (EXP-U43-01a) | alex-schose/qubes-mcp#2 | done/EXP-U43-ver-qubes-mcp-lead-clone-issue.md |
| 03:15:51 | qubes-mcp PNG recolour [sec:low] (EXP-U43-02) | alex-schose/qubes-mcp#3 | done/EXP-U43-ver-qubes-mcp-menu-items-issue.md |
| 03:16:00 | qubes-mcp qube-name oracle [sec:low] (EXP-U43-04) | alex-schose/qubes-mcp#4 | done/EXP-U43-ver-qubes-mcp-policy-oracles-issue.md |
| 03:16:08 | qubes-salt-config gRPC relay bypass [sec:low] (EXP-U52-01a) | slchris/qubes-salt-config#98 | done/EXP-U52-ver-qubes-salt-config-grpcproxy-bypass.md |
| 03:28:46 | qubes-air SSH relay bypass [sec:low] (EXP-U52-01b) | slchris/qubes-air#123 | done/EXP-U52-ver-qubes-air-sshproxy-bypass.md |
| 03:34:30 | Body rewrite of qubes-issues#11413 (S46, declined item D4) | qubes-issues#11413 | done/SG-D3-D6-BODIES-FACTS-qubes-issues-11413.md |
| 14:19:36 | Xen MSI enable leaves the next guest without MSI-X [sec:low] (EXP-U39-02) | security@xenproject.org; `<email>` | done/EXP-U39-XEN-FABLE-mail-02.md |
| 14:19:46 | Xen MSI-X table race crashes Xen [sec:mid] (EXP-U39-08) | security@xenproject.org; `<email>` | done/EXP-U39-XEN-FABLE-mail-08.md |
| 14:19:56 | Xen old owner keeps MSI-X mask access after forced detach [sec:low] (EXP-U39-09) | security@xenproject.org; `<email>` | done/EXP-U39-XEN-FABLE-mail-09.md |
| 14:20:10 | Xen FRED: #PF on ERETU can leak other domains' fault addresses (EXP-U56-F01) | security@xenproject.org; `<email>` | done/EXP-U56-F01-WRITER-A2.md |
| 14:35:28 | grant-table `deferred_count` race, patchless report (gnttab, `bug:mid`) | xen-devel, Cc Juergen Gross, Stefano Stabellini, Oleksandr Tyshchenko; `<email>` | done/KERNEL-GNTTAB-DEFERRED-20261217-xen-devel-report.md |
| 14:37:51 | Fix race in Xen deferred grant accounting [bug:mid] | QubesOS/qubes-linux-kernel#1438 | done/KERNEL-GNTTAB-DEFERRED-20261217-pr.md |
| 14:41:33 | igb VF filter takeover, [RFC PATCH net] series and private note (EXP-U41-02) | intel-wired-lan, netdev; note Cc security@kernel.org; cover `<email>`, note `<email>` | done/EXP-U41-02-FABLE.md |

The tracker's ACTIONS.md (`ops/completion-2026-12-12/ACTIONS.md`, synced 13:46Z) lists the sends up to 04:40Z; the six sends from 14:19Z on are in the done records only, until the next sync.

## Model record of this lane

| Step | Model |
|---|---|
| Reading the lane records, the queue and ACTIONS.md; counting transcript models; PLAN.md edits; this file; the SUBMISSION-GAP table; OPEN.md | Claude Opus 5.5 (`anthropic/claude-opus-5-5`), this session |
| Verdicts quoted | not redone; each comes from the verifier lane named in its row |
