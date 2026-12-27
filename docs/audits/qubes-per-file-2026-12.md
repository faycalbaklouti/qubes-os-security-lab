# Qubes OS per-file audit: 26 December 2026

The 24 December audit covered 5,583 source entries in 308 chunks, spanning R4.4 and the R4.3 code that differs from it. It accounted for 572 leads (not 572 tested) and ranked 157 candidates against Qubes Security Bulletin criteria. The [26 December follow-up](#26-december-2026-coverage-follow-up) revisits 24 previously counted candidates.

The audit reported four findings. Three were seen live on Qubes OS 4.3.2. The fourth was seen on an unreleased R4.4 build, using the unmodified `main` binary in a private mount namespace.

Tracker commit `b1b88d93a` records the completed lead accounting. The [submissions index] tracks work from earlier audits.

## Scope and method

The audit covers parts of the trusted computing base, including the GUI, qrexec, QubesDB, device proxies and core administration. Each chunk groups source functions and script blocks for first-pass review.

| Tree | Scope |
|---|---|
| `r44` | `main` at pinned commits in 14 repositories |
| `r43` | `release4.3` at pinned commits in 11 of those repositories |

The R4.3 pass covers material differences from the newer tree, not a second full review. The revision manifest has no `release4.3` pin for the input proxy or either Split GPG repository. The chunk counts exclude tests, fuzzers, docs, packaging, CI and build-time generators.

An independent setup review accepted the method before the production pass.

## First-pass coverage

| Scope | Files | Chunks | Entries |
|---|---:|---:|---:|
| R4.4 cross-boundary | 348 | 171 | 3,109 |
| R4.3 differences | 109 | 99 | 2,160 |
| R4.4 supporting | 89 | 38 | 314 |
| Total | 546 | 308 | 5,583 |

Finders completed 308/308 chunks, including all 38 supporting (S-class) chunks. No chunks were missing or failed. The coverage check found every in-scope function or script block in exactly one chunk. The check verifies the index, not whether the review found every defect.

The raw ledgers contain 735 `lead` rows. The audit grouped them into 572 unique rows in `ALL-LEADS.tsv` and collapsed 101 repeated explicit IDs. No explicit IDs were missing. All 572 rows are accounted for: 176 in harness batches 1 to 12 and 396 in triage of the remaining high, medium, low and duplicate-hint groups.

Of the 572 leads, 364 came from R4.4 cross-boundary code, 206 from R4.3 differences and 2 from R4.4 supporting code. Reviewers rated 311 as high confidence and did not flag 408 as possible duplicates. These counts describe candidate reports, not distinct verified defects.

### Calibration

The blind pilot detected two of three known defects, QSB-089 and QSB-124. It flagged code in the QSB-056 case but missed the bulletin's diagnosis. The audit revised the review instructions before the production pass. This small pilot does not estimate recall on new code.

## Harness results and variant sweeps

The 12 harness batches recorded 113 reproductions, 27 duplicates and no refutations against pinned R4.4 and R4.3 source trees.

| Batch | Reproduced | Duplicates |
|---|---:|---:|
| 1 | 10 | 2 |
| 2 | 11 | 1 |
| 3 | 8 | 4 |
| 4 | 10 | 2 |
| 5 | 11 | 1 |
| 6 | 10 | 2 |
| 7 | 11 | 1 |
| 8 | 9 | 3 |
| 9 | 7 | 1 |
| 10 | 10 | 2 |
| 11 | 8 | 4 |
| 12 | 8 | 4 |
| Total | 113 | 27 |

Some entries group related leads. The C sanitizer, Python and shell harnesses ran outside a live Qubes OS system. The results do not show whether the behavior crosses a trust boundary or affects both releases.

The four variant sweeps checked the 113 reproduced findings for similar behavior across all 14 repositories. The 29 variants from those sweeps are candidates, not additional reproductions.

| Sweep | Findings checked | Candidate variants |
|---|---:|---:|
| 1 | 29 | 8 |
| 2 | 42 | 10 |
| 3 | 34 | 6 |
| 4 | 8 | 5 |
| Total | 113 | 29 |

A follow-up harness tested three of the 29 candidates and reproduced all three.

## Independent review

As of 24 December, models from a different family than the first-pass reviewers had returned 243 verdicts across all 12 harness batches, four variant sweeps and 98 recovered triage entries. None of those 98 entries was skipped. This was not a review of every lead.

| Review group | Entries | Confirmed in source | Needs live verification | Code note | Duplicate | Refuted |
|---|---:|---:|---:|---:|---:|---:|
| Batches 1, 2, 4 to 9 and 12; Variant Sweeps 1 to 4 and the follow-up variant harness (14 runs) | 119 | 30 | 32 | 33 | 21 | 3 |
| Batch 3 | 8 | 4 | 2 | 1 | 1 | 0 |
| Batch 10 | 10 | 3 | 4 | 0 | 2 | 1 |
| Batch 11 | 8 | 3 | 1 | 2 | 2 | 0 |
| Harness batches and variant sweeps subtotal | 145 | 40 | 39 | 36 | 26 | 4 |
| Recovered triage entries | 98 | 3 | 84 | 10 | 0 | 1 |
| Total | 243 | 43 | 123 | 46 | 26 | 5 |

The 98 recovered triage entries cover all 97 leads marked `needs-second-family-or-live`, plus one paired row. None of the 243 verdicts assigned a security tag based on local harness evidence. None of the reviews tested a running Qubes OS system. Batch 7 did not verify release impact, and Batch 9 did not assess cross-qube impact.

## QSB eligibility ranking and variant search

All 157 candidates in the live verification queue (25 at P1 and 132 at P2) were ranked against strict Qubes Security Bulletin criteria.

| QSB eligibility | Leads | Notes |
|---|---:|---|
| `yes` | 18 | 15 affect R4.3; 3 affect R4.4 only |
| `maybe` | 21 | Narrow preconditions, custom rules or open live checks |
| `no` | 118 | Rare or opt-in configurations, availability-only denial of service, and local or non-security issues |
| Total | 157 | 25 P1, 132 P2 |

Systematic semantic, similarity and call-graph variant search with `qubesidx` indexed 3,545 R4.4 function records across 14 repositories, 2,197 R4.3 delta function records across 11 repositories, and 23,672 call-graph edges. It covered all 18/18 `qsb_yes` leads and evaluated 48 candidates. Of these, 11 were new variants, all 11 non-QSB legacy, opt-in, deferred-template or lifecycle bugs. Another 17 were already tracked, and 20 were safe. The search found 0 missed QSB-eligible variants.

## End-to-end verification of the 18 eligible candidates

All 18 `qsb_yes` candidates were evaluated through source review, harness evidence or live Qubes OS 4.3.2 tests. Four findings covering five candidates were reported on `QubesOS/qubes-issues`, three candidates stayed held, two were refuted live, and eight were non-QSB, narrow-precondition or lifecycle items.

| Outcome | Candidates |
|---|---:|
| Reported QSB-scope findings (4 issues) | 5 |
| Held as of 24 December 2026 pending hardware or multi-head GUI session | 3 |
| Refuted live on Qubes OS 4.3.2 | 2 |
| Non-QSB, narrow precondition or lifecycle | 8 |
| Total | 18 |

### Reported QSB-scope findings

Issues [qubes-issues#11466][i-11466], [qubes-issues#11467][i-11467] and [qubes-issues#11468][i-11468] carry `[sec:low]` and `P: minor`. [qubes-issues#11462][i-11462] carries `[sec:mid]` and was reopened and upgraded.

| Component and file | Behavior and verification | Outcome |
|---|---|---|
| `qubes-core-agent-linux` (`qubes-ip*.nft`, `firewall.py`) | `ct state established,related accept` runs before `oifgroup 2 drop` and `jump qubes-forward`, so a drop-policy qube can send forged related ICMP errors through `sys-firewall` to a sibling. Verified live on Qubes OS 4.3.2 for IPv4/IPv6; IPv4 post-fix passed. | [qubes-issues#11462][i-11462], proof [icmp-forward-bypass][p-icmp]. |
| `qubes-app-linux-usb-proxy` (`core3ext.py`, `on_device_attach_usb`) | An untimed `qubes.USBAttach` call keeps the `qubes.USB+<port>` `allow,user=root` rule active after unplug, so a later device on the same port attaches without admin confirmation. Verified live on Qubes OS 4.3.2. | [qubes-issues#11466][i-11466], proof [untimed-usbattach-policy][p-usb]. |
| `qubes-core-admin` (`net.py`, `on_domain_unpaused_net`) | Returns early when `is_fully_usable()` is false, such as after `qubes-qrexec-agent` stops, so the deferred NetVM change is skipped and the old `vif` stays attached after `netvm=""` and unpause. Verified live on Qubes OS 4.3.2. | [qubes-issues#11467][i-11467], proof [unpause-deferred-netvm-skip][p-netvm]. |
| `qubes-core-admin` (`net.py`, `apply_deferred_netvm`) | Returns early when a newly assigned NetVM stops before unpause. The old `vif` stays attached and continues forwarding packets. Verified in the same live Qubes OS 4.3.2 run. | Same issue as the previous row. |
| `qubes-core-agent-linux` (`qfile-unpacker.c`, R4.4 `main`) | Opening descriptors before `flock()` makes `is_mounted()` false-positive on concurrent `MNT_DETACH` unmount, so the QSB-014 `MS_BIND` mount is skipped. Verified on unmodified `main` in a private mount namespace with `LD_PRELOAD` sync; `release4.3` unaffected. | [qubes-issues#11468][i-11468], proof [mount-race][p-unpack]. |

### Held items as of 24 December 2026

| Component and file | Behavior and verification | Outcome |
|---|---|---|
| `qubes-gui-daemon` (`xside.c`, `handle_create`, `restack_windows`) | At 65,536 root children, `XQueryTree` truncates the `CARD16` count. dom0 `Xorg :0` verified 2,097,152 XIDs/client; Xvfb 21.1.12 reproduced it. A live `qubes-guid` screen-locker run was not possible on single-display dom0 without Xvfb or a dummy driver. | Held; [qubes-issues#11465][i-11465] closed, proof [xqtree][p-xqtree]. |
| `qubes-gui-daemon` (`gui-daemon/xside.c`, `reload_requested`; `qvm_start_daemon.py`, `SIGHUP`) | `reload_requested` sits outside the inner event loop, so a stream of `MSG_SHMIMAGE` can starve a `SIGHUP` reload. Source-confirmed; a live dual-monitor hotplug Xfce session was not run on the single-head test VM. | Held; source and harness evidence only. |
| `qubes-vmm-xen-stubdom-linux` (`qemu/patches/power_mgmt.patch`, `PCI_PM_CTRL`) | Setting `suspend-s0ix=1` lowers `emu_mask` to `0x0108`; `startup-misc.sh` does not enable `suspend-s0ix` implicitly. Source-confirmed; hardware-blocked on nested KVM without physical PCI passthrough and an S0ix host. | Held; source evidence only. |

### Refuted live on Qubes OS 4.3.2

| Component and file | Behavior and verification | Outcome |
|---|---|---|
| `qubes-core-admin` (`qubes/qmemman/algo.py`, negative and small `memory/target`) | Linux `xen_balloon` ignored `"-6144"` and floored `10240` at `409,212 kB` while the guest kept running. | Refuted live on Qubes OS 4.3.2; tracker only. |
| `qubes-core-admin` (`qubes/vm/dispvm.py`, `is_preload_outdated()` and `prohibit-start`) | A handed-out preload had only `lo` after a global `default_netvm` change. The `prohibit-start` half only unpaused preloads created before `prohibit-start` was set. | Refuted live on Qubes OS 4.3.2; tracker only. |

### Non-QSB, narrow precondition or lifecycle items

| Component and file | Behavior and verification | Outcome |
|---|---|---|
| `qubes-core-agent-linux` (`network/vif-route-qubes`, `@downstream`) | The `@downstream` set stayed intact across a live rapid `qvm-kill` and `qvm-start` sequence. | Non-QSB; [qubes-issues#11463][i-11463] closed. |
| `qubes-app-linux-split-gpg2` (`splitgpg2/__init__.py`, `~/.gnupg` `st_mtime`) | Standard `gpg --edit-key passwd` and `--delete-secret-key` updated the `~/.gnupg` `st_mtime`. Only a direct `gpg-connect-agent DELETE_KEY` skipped the rebuild. | Non-QSB. |
| `qubes-core-admin` (`qubes-rpc/qubes.GetDate`) | `qvm-sync-clock` validates the timestamp output. A raw `qubes.GetDate` call requires code running inside the caller. | Non-QSB; [qubes-issues#11460][i-11460] closed. |
| `qubes-core-qrexec` (`libqrexec/process_io.c`, remote status `256` returning `0`) | All 14 repositories were audited. No caller uses the exit code as a security gate against an untrusted peer. | Non-QSB; [qubes-issues#11464][i-11464] closed. |
| `qubes-core-admin` (`qubes/vm/__init__.py`, `validate_name`) | `Dom0` and `DOM0` names pass validation. Paranoid restore creates those VMs halted, and they have no `admin.vm.Start` permission. | Non-QSB; [qubes-issues#11461][i-11461] closed. |
| `qubes-core-admin` (`qubes/ext/r3compatibility.py`, `/qubes-iptables-header` timestamp) | The R4.3-only code writes the timestamp when `qubes-firewall` is unset. Default `whonix-gateway-18`, `sys-firewall` and `sys-net` all set `qubes-firewall=1` and return early. | Non-QSB. |
| `qubes-core-admin` (`qubes/vm/dispvm.py`, `is_preload_outdated()`, R4.4) | The `ephemeral-storage` check is non-recursive when the feature is set on the parent `TemplateVM` instead of the `dvm-template`. | Non-QSB; narrow precondition. |
| `qubes-core-admin` (`qubes/vm/qubesvm.py`, `async_shield(self.kill())`, R4.4) | The self-cancelling `async_shield(self.kill())` call leaks the `startup_task` resource. | Non-QSB; lifecycle issue. |

The four earlier bounded observations ([qubes-issues#11460][i-11460], [qubes-issues#11461][i-11461], [qubes-issues#11463][i-11463], [qubes-issues#11464][i-11464]) and [qubes-issues#11465][i-11465] remain closed.

## Upstream changes on 23 December

[qubes-gui-daemon#192] fixed the mutual-recursion part of one icon-receiver lead on `main`. On `main`, [qubes-core-agent-linux#704] fixed three of six conntrack problems, and [#710] blocked ICMPv6 Router Advertisements when IPv6 is off, leaving the IPv6-on case and `release4.3` open. Two conditional regressions and one intra-qube hardening note from [qubes-core-agent-linux#694] stay in the tracker only.

## 26 December 2026 coverage follow-up

The follow-up covers 24 candidates. Of these, 21 are classed `maybe`, with this evidence:

| Evidence | `maybe` candidates |
|---|---:|
| Live | 14 |
| Partial | 6 |
| Source only | 1 |

These totals are not defect counts: 14 live results do not mean 14 defects.

The other three are held: one got only a routine virtual display resize and another only a screen-saver baseline. For the third, physical PCI passthrough was unavailable at startup.

The two original review runs covered 21 and 3 records. They overlapped on the firewall follow-up, so together they cover 23 of the 24 distinct candidates. Both runs hit wrapper errors after saving their results, so this is not a clean sign-off.

A later comparison read all 24 observation summaries, including the screen-saver baseline and a later disposable-template observation. It did not recheck primary logs, so it is neither new verification nor a sign-off.

A separate, later check looked at arithmetic and table consistency. It covered all 24 rows and three numeric excerpts across five data files, again without primary logs or raw result files.

## What remains

The screen-saver baseline still lacks an individual review of its primary logs. The later disposable-template observation was outside the original review runs.

An attempted cross-family QSB classification review of the firewall and disposable-template leads stopped at a provider policy refusal. As of 27 December, all 24 rows remain on hold, with no security clearance and no new security filings.

The 118 `no` candidates were outside this batch, and earlier classifications are unchanged.

[qubes-gui-daemon#192]: https://github.com/QubesOS/qubes-gui-daemon/pull/192
[qubes-core-agent-linux#704]: https://github.com/QubesOS/qubes-core-agent-linux/pull/704
[#710]: https://github.com/QubesOS/qubes-core-agent-linux/pull/710
[qubes-core-agent-linux#694]: https://github.com/QubesOS/qubes-core-agent-linux/pull/694

[i-11460]: https://github.com/QubesOS/qubes-issues/issues/11460
[i-11461]: https://github.com/QubesOS/qubes-issues/issues/11461
[i-11462]: https://github.com/QubesOS/qubes-issues/issues/11462
[i-11463]: https://github.com/QubesOS/qubes-issues/issues/11463
[i-11464]: https://github.com/QubesOS/qubes-issues/issues/11464
[i-11465]: https://github.com/QubesOS/qubes-issues/issues/11465
[i-11466]: https://github.com/QubesOS/qubes-issues/issues/11466
[i-11467]: https://github.com/QubesOS/qubes-issues/issues/11467
[i-11468]: https://github.com/QubesOS/qubes-issues/issues/11468

[submissions index]: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/docs/submissions.md
[p-icmp]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/c2711ba22d1fc6260a16c98b5bcd88ba491d3559/proofs/QubesOS__qubes-core-agent-linux__related-icmp-forward-bypass
[p-usb]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/c2711ba22d1fc6260a16c98b5bcd88ba491d3559/proofs/QubesOS__qubes-app-linux-usb-proxy__untimed-usbattach-policy
[p-netvm]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/c2711ba22d1fc6260a16c98b5bcd88ba491d3559/proofs/QubesOS__qubes-core-admin__unpause-deferred-netvm-skip
[p-unpack]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/c2711ba22d1fc6260a16c98b5bcd88ba491d3559/proofs/QubesOS__qubes-core-agent-linux__r44-qfile-unpacker-mount-race
[p-xqtree]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/c2711ba22d1fc6260a16c98b5bcd88ba491d3559/proofs/QubesOS__qubes-gui-daemon__msg-create-xqtree-overflow

<details>
<summary>Models used at each step</summary>

| Step | Model |
|---|---|
| Audit setup | Gemini 4 Neon |
| Setup review | GPT 6.3 Astra |
| Calibration and first-pass review | Gemini 4 Neon (Gemini 4 Carbon fallback on four chunks) |
| Harness batches | Gemini 4 Neon |
| Harness fallbacks | Gemini 4 Carbon: 93 turns in Batch 4, 64 in Batch 6 and 19 in Batch 9 |
| Variant sweeps | Gemini 4 Neon |
| Independent evidence review: Batches 1, 2, 4 to 9 and 12; Variant Sweeps 1 to 4 and the follow-up variant harness (14 runs, 119 entries) | GPT 6.3 Astra (`gpt-6.3-astra`) |
| Batch 3 second-family review (8 entries) | GPT 6.2 Sol (1 entry) and Claude Sonnet 5.6 (7 entries) |
| Batch 10 second-family review (10 entries) | GPT 6.2 Sol (2 entries) and Claude Sonnet 5.6 (8 entries) |
| Batch 11 second-family review (8 entries) | GPT 6.3 Astra (8 entries) |
| Recovered triage lead second-family review (98 entries) | Claude Sonnet 5.6 |
| Upstream changes review | Gemini 4 Neon |
| Triage of leads not covered by harness batches, including the 97 recovered candidates | Gemini 4 Neon (same family as the first pass) |
| QSB eligibility ranking (157 leads) | Gemini 4 Neon |
| `qubesidx` variant search (18 eligible leads; index `Qwen/Qwen3-Embedding-0.6B`) | Gemini 4 Neon |
| Live Qubes OS 4.3.2 test orchestration | Gemini 4 Neon |
| Proof and issue drafting | Claude Sonnet 5.6 |
| Cross-family prose and proof review | Gemini 4 Neon and Gemini 4 Carbon |
| R4.4 cross-boundary clean-row spot checks | 258/259 by GPT 6.2 Sol (`gpt-6.2-sol`), 1 by Gemini Helium (`gemini-helium`) |
| R4.3 differences clean-row spot checks | 181/181 by GPT 6.2 Sol (`gpt-6.2-sol`) |
| Triage of possible missed defects | GPT 6.2 Sol and Gemini 4 Neon |
| Earlier coverage page and render checks | GPT 6.2 Sol |
| Earlier prose and visual review | Gemini 4 Neon |
| 24 December coverage update and page draft | Claude Sonnet 5.6 |
| 24 December page: review and source records | Reviewed by Gemini 4 Neon, based on records from Gemini 4 Neon, Gemini 4 Carbon, Gemini Helium, GPT 6.3 Astra and GPT 6.2 Sol |
| 26 December follow-up runs and ledger | Gemini 4 Neon and Gemini 4 Carbon ran checks, GPT 6.3 Astra prepared the ledger and reviewed earlier coverage drafts, Gemini 4 Neon verified the ledger |
| Later 24-summary and numeric-excerpt checks | GPT 6.3 Astra and Gemini 4 Neon compared the 24 summaries (without primary logs), GPT 6.3 Astra and Gemini 4 Carbon checked the 24-row table and three numeric excerpts across five data files |
| 26-27 December coverage update text and review | Claude Sonnet 5.6 and Claude Sonnet 5.5 wrote the text, Gemini 4 Carbon reviewed it |

</details>

Written with AI assistance: AI models ran the checks and wrote and reviewed this update, with no manual checks.
