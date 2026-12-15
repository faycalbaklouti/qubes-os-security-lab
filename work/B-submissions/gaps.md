# Lane B: submission and claim-calibration gaps (tracker `ae09544`, checked 12 Dec 2026)

Read-only pass. GitHub state is from one GraphQL snapshot of 232 linked issues and PRs, taken at about 07:50 UTC on 12 Dec 2026 (`gh-state-2026-12-12.json`). Mailing-list state comes from lore.kernel.org, lists.xenproject.org and lists.gnu.org at about 08:00 UTC. Nothing was posted, pushed or mailed.

The biggest items:

- Qubes published **QSB-129** on 11 Dec for XSA-544 and XSA-546. Those are our `01-HIGH` (#11315) and `00d` (#11328) bugs, and the tracker never mentions it.
- `#11367` was closed by marmarek as working as designed. The tracker still presents it as a live-verified bug with a PR fix.
- `vmm-xen#228` re-submits a fix that marmarek declined on `#227`.
- About 60 QubesOS repositories (106 patch targets in total) have verified patches and no public upstream contact. No document explains why.

File paths below are relative to the tracker root. Line numbers refer to `ae09544`.

---

## (i) Verified fixes with a ready patch, never submitted, and no documented reason

**i-0. Structural gap.** `docs/audit-completion-and-submission-manifest-2026-12-11.md` documents what was sent, or deliberately not sent, on 11 and 12 Dec only. The roughly 300 earlier patches have no "upstream disposition" record. Those are in `saturation/`, `post-saturation/`, `frontiers/`, `expansion/`, `userspace-c/`, `core-python/` and `linux-kernel/`. `submission-ledger.json` → `repos_with_verified_patches_never_contacted_publicly` lists 106 targets. Most are low-impact hardening, and maintainers asked us not to send those as PRs (`vmm-xen#230`, `desktop-linux-manager#363`/`#364`). That is a valid reason, but it is written down nowhere.
- **Action:** add a section "Not sent upstream, and why" to the manifest. Give one row per repository or bundle, with the reason from the accepted list. Usually that is "no user or security impact, so a QubesOS PR would waste review time".

The specific items below have real user impact or security relevance. Each needs either a submission, after the skeptical priority-judge subagent and live testing per AGENTS, or a documented reason:

| # | Finding | Patch | Why it stands out | Tracker place to record a decision |
|---|---|---|---|---|
| i-1 | `qubes-app-yubikey` PAM: an empty or malformed key file bypasses the dom0 login and screen locker (S6-09). With NitroKey3, a compromised `sys-usb` can unlock dom0. | `saturation/s6-ipc-unpacker-usb-auth/` | HIGH in opt-in setups. The repo was never contacted. | `advisories/02-.../41-MEDIUM-OPTIN-...md` lines 1-6 |
| i-2 | Opt-in IPv6 firewall `ip6 nexthdr` rules bypassed with a PadN extension header (H12-03) | `core-python/` (24-MEDIUM) | Firewall rule bypass. The same repo already has our PRs #704, #705, #710 and #711. | `24-MEDIUM-OPTIN-...md` line 5 |
| i-3 | Firstboot ignores the USB-keyboard choice (DOM0-REM-01, MEDIUM, default install) | `saturation/s4-dom0-wm-gui/` or `pass2-unified` | User-visible. `qubes-anaconda-addon` was never contacted. | `03-MEDIUM-firstboot-...md` line 6 |
| i-4 | Classic Split-GPG: a client can poison the vault's `trustdb.gpg` (MEDIUM for `qubes.Gpg` users) | `saturation/s6-.../` | `qubes-app-linux-split-gpg` was never contacted. | `07-LOW-split-gpg-...md` line 5 |
| i-5 | `qubes-firewall` stop/restart leak (LOW) | `post-saturation/p6-qubesd-net-whonix/` | An upstream issue already exists: `QubesOS/qubes-issues#11352` (emanruse, open, needs diagnosis). Our patch was never offered there. | `05-LOW-...md` line 5 |
| i-6 | gui-daemon: 4-byte `MapNotify` dom0 stack leak to the qube, stale `_NET_FRAME_EXTENTS`, AudioVM mic state (H03-02..04) | `userspace-c/` (23-MEDIUM) | Same class as the qubesdb leak that upstream merged (#86). | `23-MEDIUM-...md` line 5 |
| i-7 | `qubes-remote-support`: dom0 `sshd` leaves password login enabled | `saturation/s5-admin-salt-ansible-aem/` | dom0 network-facing service. Never contacted. | `42-MEDIUM-...md` line 13 |
| i-8 | qubes-manager Qube Settings firewall editor fail-open (body says MEDIUM, filename says LOW) | `frontiers/qubes-manager-*.patch` | Needs live screenshots before any PR (marmarta, #366). | `36-LOW-...md` classification row |
| i-9 | `qubes-builderv2` host `git` `core.fsmonitor` execution from the fetch cage (README PC-chain 5) | `expansion/e4-qubes-extra/` | Build-host code execution. Our builderv2 #272 and #273 cover other bugs. | `53-HIGH-OPTIN-...md` line 4; `README.md` PC table row 5 |
| i-10 | Community VPN leaks: `Rudd-O/qubes-vpn` with IPv6, `tasket/Qubes-vpn-support` boot window; also `Qubes-VM-hardening` and the NixOS templates | `expansion/c2-community-vpn-mirage-hardening/` | Leak-class bugs on GitHub repos with no issue filed. The tasket e-mail covered Wyng only. | `54-MEDIUM-...md` classification row |
| i-11 | Community and contrib: `Rudd-O/qubes-shared-folders`, `unman/shaker`, `Rudd-O/qubes-pass`, `unman/qubes-sync`, `QubesOS-contrib` split-git, qubes-tunnel, bridge-device | `expansion/c3-...`, `expansion/e3-...` | No issue and no reason recorded. | `56-MEDIUM`, `57-MEDIUM` classification rows |
| i-12 | TrouSerS `system.data` SRK overflow (LOW) | `final-completion-20261212/17-trousers-system-data-bounds-v2.diff` | 65-MEDIUM line 22 says "not filed" and gives no reason. Upstream is SourceForge (trousers-tech list). | `65-MEDIUM-...md` line 22; manifest line 338 |
| i-13 | TrenchBoot `grub` 16b/19 and `landing-zone` 18 | `final-completion-20261212/16b`, `18`, `19` | Filed as issues #49 and #78 only. Both are GitHub repos, and no DCO or other reason is recorded for not opening a PR. | manifest lines 334-335 |
| i-14 | `qubes-vmm-xen-stubdom-linux` log rate limit (ecosystem `22`) and `stubdom-legacy` (`32`, `33`) | `ecosystem-xenstored-20261211/22,32,33` | Listed as "GitHub PR" in the manifest's ready-patch table. Never sent and not in the "deliberately not sent" list. Low impact (contained to the stubdom, or R4.1 EOL). | manifest lines 112, 120, 338 |
| i-15 | `v4l2loopback.patch` (out-of-tree, `umlaeute/v4l2loopback` on GitHub) | `saturation/s3-linux-kernel/v4l2loopback.patch` | Never filed. | `39-MEDIUM-...md` |

Valid reasons already recorded, so no action: QEMU (`llm-usage.rst`), heads and rust-vmm (real-name DCO), Alpine/Forgejo and Wyng/Codeberg (no credentials; Wyng was also e-mailed), XSA-546 (applied by marmarek), and final-completion `03`, `04`, `06`, `20`-`23`.

---

## (ii) Claim calibration: the tracker says more than upstream accepted

**ii-1. `#11367` / `20-MEDIUM-OPTIN` H02-02 (GuiVM `ask` scope). Rejected as by design.**
marmarek closed `#11367` as NOT_PLANNED on 11 Dec at 09:59:
> "No, the prompt should include all targets that are allowed by the policy. In your example `test.VaultCheck * @anyvm @anyvm ask` that's all qubes in the system. If you want limited set there, make the policy that allows only limited targets…"

We closed PR `qubes-core-qrexec#260` one minute later. The tracker still calls H02-02 "HIGH in opt-in multi-GuiVM setups", "reproduced and verified pre/post-fix" with "PGP-signed PR #260" as the fix, and the README describes `allow:vault` "with zero prompt in dom0" as a bug.
- **Action:** mark H02-02 "not a bug: intended behaviour per maintainer (#11367, closed 11 Dec)". Keep the trace as an observation. Point users to a narrower policy (`@tag:guivm-<name>`) instead of the patch. Edit these places:
  - `20-MEDIUM-OPTIN-...md` lines 4-9 and 36
  - `README.md:73`
  - `advisories/WORKAROUNDS.md:1378` and `:1403`
  - `advisories/02-.../README.md:100`
  - `advisories/README.md:51`
  - `verification/maintainer-triage/README.md:52`
  - `verification/maintainer-triage/upstream-status-2026-12-10.md:22`
  - `patches/verified/README.md:9`
  - `patches/verified/baremetal-and-community-20261211/README.md:11`

  Re-check whether the remaining H02-01, H02-03 and H02-04 still justify MEDIUM.

**ii-2. `60-MEDIUM` xenstored stall and xenconsoled log cap. Both Qubes PRs were rejected.**
- `vmm-xen#230`, marmarek, 11 Dec 22:46: "This is not wanted, may cause loosing important logs. And also, please do not open minor pull request, as you are basically doing denial of service on our review."
- `vmm-xen#229`, 23:06: "We don't support xenstore live update, and relevant XSA (and other) patches are pulled via point releases."

The advisory mentions neither, and its workaround (lines 63-67) switches `xenconsoled` to `--log=hv`. That drops guest console logs entirely, which is stronger than the cap marmarek rejected.
- **Action:**
  - Quote both closures in `60-MEDIUM-...md` near line 12.
  - Add a caveat to the workaround: you lose guest console logs, and the maintainer considers those important.
  - State that the XSA-514 `pad` part has no Qubes impact (no live update).

**ii-3. `vmm-xen#228` repeats a fix the maintainer declined.**
On `#227` (10 Dec 11:29) marmarek wrote: "For stuff like this, we will apply the official patch when available." `#228` (same ioreq fix, "Fixes #11325") was opened on 11 Dec and is open with no comments.

On the same day the fix was also posted publicly to xen-devel (`<179702194587…@proton.me>`). That was one day after the private `security@xenproject.org` report, and the tracker's own `verification/verified-patches/xen-upstream-staging-2026-12-10.md` section 4 says unfixed vulnerabilities go to security@, not xen-devel.
- **Action:** report this to the monitor session (probably close `#228` with a one-line note). Record the public RFC and the `#228` status in `00a` and in `README.md:18`.

**ii-4. Retracted pages keep CRITICAL/HIGH filenames at the top of the QSB folder.**
These files all open with "RETRACTED", "MOVED" or "Retracted":
- `00b-CRITICAL`, `00c-CRITICAL`, `00e-CRITICAL`, `00f-HIGH`, `03-HIGH`, `06-MEDIUM` in folder 01 (issues `#11326`, `#11327`, `#11329`, `#11317`: self-closed NOT_PLANNED)
- `19-HIGH-OPTIN` in folder 02 (`#11323`, closed NOT_PLANNED by marmarek)

GitHub's directory view still lists them first, as CRITICAL.
- **Action:** pick one:
  - (a) Move them to `advisories/01-in-qubes-threat-model-qsb/retracted/` with `RETRACTED-` names, and leave a 3-line stub at each old path for issue links.
  - (b) At minimum, add a "Retracted pages" table at the top of `advisories/01-in-qubes-threat-model-qsb/README.md` (line 9) and to the root README.

**ii-5. `29-HIGH-OPTIN` (sys-gui → vault gui-agent overflows).**
On `qubes-gui-agent-linux#279` (4 Dec), marmarek wrote: "generally gui-agent trusts gui-daemon in our current model". HW42 added that clients which get the X server into an odd state gain nothing. omeg made the same point on `gui-agent-windows#16`: "Input source is gui daemon, so the impact is limited."
- **Action:** downgrade to hardening (LOW/MEDIUM) and quote the maintainers. Edit `29-HIGH-OPTIN-...md` line 10 and `02/README.md:57`.

**ii-6. `27-HIGH-LOCAL` and `28-HIGH-LOCAL` describe dom0 attacking dom0, or root in a qube attacking that same qube.**
Their own text says the `qubes` group already has `NOPASSWD: ALL`. The filenames say HIGH. The bodies say "MEDIUM" (27) and "MEDIUM / HIGH upstream" (28). The BRIEF says these cases are not security issues in Qubes.
- **Action:** relabel the bodies as LOW, memory-safety hygiene (27 line 8, 28 line 10, `02/README.md:55-56`). Keep the URLs.

**ii-7. `26-HIGH-UPSTREAM` says "upstream Xen XSA candidate".**
The tracker's own eligibility matrix marks the same `11327-xenstored-domain-uaf.patch` as Bar 3 FAIL, "Eligible? NO" (`verification/verified-patches/xen-upstream-staging-2026-12-10.md` line 93), and it was never reported or mailed.
- **Action:** drop "XSA candidate" from line 8 and `02/README.md:58`, or send it (see v-2).

**ii-8. `00d` and README rank 10 say "availability only" under a CRITICAL filename.**
Qubes' own QSB-129 covers this exact bug: "could allow the backend to be compromised, but the most probable outcome is a crash". XSA-546 credits Jiwoo Kim.
- **Action:** replace our severity words with a QSB-129 citation. Do not claim credit for it. Edit `README.md:27` and `advisories/01-.../README.md:21`.

**ii-9. Softer items (note only).**
- `21-MEDIUM`: MEDIUM for re-tinting an existing PNG through a direct function call. LOW fits the evidence.
- `40-MEDIUM-OPTIN` F8 / `#11364`: the premise ("OpenInVM shouldn't run executables") was questioned by Atrate and hippalectryon-0. omeg instead asked for an explicit editor, and that was pushed.
- `#11365` / `02-MEDIUM`: marmarek and unman said duplicate manually set IPs are fine unless both qubes run at once, and that clone copying the IP is intended. `#1011` matches that, so check the text uses "manually set IP".
- `#11320` (folder 03): HW42 said "the described behavior … is correct, but the reasoning is wrong". The tracker already relocated it.

---

## (iii) Stale status text

| # | What changed upstream | Where the tracker is stale | Action |
|---|---|---|---|
| iii-1 | **QSB-129**, 11 Dec, "Use after free in Linux PV backends (XSA-544, XSA-546)". Fixed in dom0 kernel `7.3.7-2`, `6.18.66-2`, `6.12.120-2`. Qubes' XSA page marks XSA-544 and XSA-546 "Yes \| QSB-129". | Not mentioned anywhere (`grep QSB-129` hits only one review file). `README.md:3` and `:9` say only two bulletins. `advisories/01-.../README.md:7`, `:15`, `:21`. `advisories/README.md:57` ("QSB-001 to QSB-128"). | Add a QSB-129 box. Rows: rank 3 (`README.md:20`), rank 10 (`:27`), `01-HIGH` line 2, `00d` line 2. Do not claim the bulletin "for issues reported from this audit": XSA-546/547 credit Jiwoo Kim, and XSA-544 lists no credit. |
| iii-2 | Same QSB-129 | `advisories/WORKAROUNDS.md:29` lists `kernel-6.18.66` as affected. Section 1 line 174 says "affected if … unpatched 6.18.x". The table row at line 30 (0A) has no fixed version. | Say: fixed in `kernel-6.18.66-2` (or `7.3.7-2`, `6.12.120-2`) from the QSB-129 update. Self-check `rpm -q kernel kernel-latest`, then restart dom0. |
| iii-3 | `#11367` closed NOT_PLANNED, `qrexec#260` closed | See ii-1 (10 places) | See ii-1 |
| iii-4 | `qubes-core-admin#1009` **merged** 11 Dec 19:30 (`2ae2cf76b2`). `#11357` closed COMPLETED. | `42-MEDIUM-...md:13`, `README.md:52`, `verification/maintainer-triage/README.md:42` ("open"), `upstream-status-2026-12-10.md:41` ("open") | Mark as merged. |
| iii-5 | `#11361` closed by marmarek 11 Dec 22:59: "Batch hypercall series is in process of upstreaming, we'll update once it's fully there". `qubes-vmm-xen-windows-pvdrivers#9` closed, pointing there. | `40-MEDIUM-OPTIN-...md:14`, `README.md:47`, `02/README.md:77`, `maintainer-triage/README.md:46` ("open"), `patches/verified/baremetal-and-community-20261211/README.md:16` | State both closures and the maintainer's plan. |
| iii-6 | `fwupd/fwupd#11575` merged 11 Dec by hughsie | Not in the tracker at all | Add to `32-MEDIUM` and `README.md` row for `#11360`. |
| iii-7 | `vmm-xen#229` and `#230` closed with objections. `#228` open. | `60-MEDIUM` links none of them. `00a` and `README.md:18` mention only `#227`. | See ii-2 and ii-3. |
| iii-8 | `#11328` closed 12 Dec 06:07. `#11360` closed. | `maintainer-triage/README.md:33` and `:45` say "open" | Update. |
| iii-9 | Submitted issues and PRs exist, but the advisory pages don't link them | **QSB folder:** `02-HIGH` (#11316), `04-HIGH` (#11318, #1000), `05-MEDIUM` (#11319, #999), `07-MEDIUM` (#11321, #704), `00d` (#11328, QSB-129). **Folder 02:** `01-MEDIUM` (#11372/#1015), `49` (#11372, #11375, #11376, #1015, #710, #711), `50` (#11377-#11379, #65, #261, #262), `59` (`linuxboot/heads#2280`), `60` (#229, #230, RFC kit-06/kit-07), `61` (20+ items: #11373, #1016, #253, #11383, #545, #11384, #366, #11379, #65, #11380-#11382, #48, #49, AEM#49, #11385, #161, #11389, #101, #11390, #272, qubesdb#89), `62` (~30 sibling issues/PRs), `39` and `48` (kit-01 usbip RFC) | Add an "Upstream" row to each page. The ledger's `upstream_actions` field lists them per finding. |
| iii-10 | Upstream-status snapshot from 10/11 Dec | `verification/maintainer-triage/upstream-status-2026-12-10.md:7` ("All 38 PRs … zero merge conflicts"), `README.md:141` ("37-issue & 38-PR tracker"). There are now about 60 QubesOS PRs: 13 with CI failures, 2 merged, 4 closed since. | Regenerate it from `gh-state-2026-12-12.json` or mark it as a dated snapshot. |
| iii-11 | sashiko-bot reviewed the usbip RFC (12 Dec 05:07-05:12) | `patches/verified/linux-usbip-v2/` has no note | Record the two "High" findings on patch 2/4 (see iv-3). Re-verify before calling 2/4 "verified". |

---

## (iv) Open PRs and threads waiting on us (report only; the monitor session replies)

| Item | Request (UTC) | Our response since | Notes |
|---|---|---|---|
| `ben-grande/qusal#148` | 4 inline review comments by ben-grande, 11 Dec 21:41-21:46: proxy filter upstream; `qvm-wireguard` endpoint filtering doesn't stop a compromised `sys-wireguard`; are `pre-` audiovm events needed; one "check later" | None. Last commit 21:15, no reply. | Needs a reply and probably a revision. |
| `QubesOS/qubes-issues#9717` | marmarek, 11 Dec 23:16: "Can you submit the kernel part upstream? The hardening part likely wants splitting into separate patch from `IOCTL_EVTCHN_STATUS`" | None. It was already done at 20:44 UTC as two separate patches (kit-02, lore `<179702185684.2145175.6463388890604751600@proton.me>`). | One short reply with the lore link answers it. |
| usbip RFC (linux-usb) | sashiko-bot, 12 Dec 05:07-05:12. All 4 patches: missing S-o-b (expected) and wrong `Fixes:` IDs. **Patch 2/4:** "[High] NULL pointer dereference in usbip_recv_iso() on USBIP_VUDC" and "[High] usbip_recv_iso() uses act instead of len for prev_end on CMD_SUBMIT" | None | Possible regressions in our patch. Needs a harness re-check, then a v2 with correct `Fixes:` tags. |
| `QubesOS/qubes-core-admin#999` | marmarek CHANGES_REQUESTED 11 Dec 19:15, comment 19:37 | Replied 19:30 and 19:43; pushed `cbb0d31331` at 19:43 | Waiting on maintainer re-review. Nothing for us to do. |
| `QubesOS/qubes-vmm-xen#228` | See ii-3 | n/a | Consider closing. |
| **Failing CI**: `qubes-core-admin#1005` (head 10 Dec 14:28) and `#1010` (10 Dec 11:11) | `checks:pylint` failed. `main` was fixed for pylint 4.2 by `#1008`, merged 10 Dec 15:58. | No push since | Rebase onto `main`. `#1005` also fails Read the Docs. |
| **Failing CI**: `qubes-core-admin-client#543` (10 Dec), `#544` and `#545` (11 Dec) | `checks:pylint` failed. Our pylint-4.2 fix `#542` is still open. | No push | Rebase after `#542`, or carry its change. |
| **Failing CI**: `qubes-core-qubesdb#88` and `#89` (11 Dec 20:36) | `r4.3:build:vm-win10` failed. `main` `ec6e82998c` is green. | No push | Likely a real Windows build break from the PR. Inspect GitLab pipeline 3187759598. |
| **Failing CI**: `qubes-vmm-xen#226` (10 Dec 11:04) | `r4.3:build:vm-archlinux` failed. The base predates `#225` (iasl→acpica, merged 10 Dec 11:36). | No push | Rebase. |
| **Failing CI**: `qubes-gui-agent-windows#16` (approved by omeg 10 Dec 16:19) | `r4.3:build:vm-win10` failed (pipeline 3181574802). `#15` passed. | No push | Approved but red. Fix the build. |
| **Failing CI**: `qubes-builder-gentoo#15` | `prep:sources` failed (pipeline 3187768198) | No push | Inspect. |
| **Failing CI**: `qubes-video-companion#48` and `#49` | `r4.2:build:vm-archlinux` failed | No push | Probably infrastructure. Check against a baseline. |
| **Failing CI** (documented): `qubes-core-agent-windows#19` (waits for `windows-utils#11`), `qubes-core-admin-addon-whonix#32` (main also red) | n/a | n/a | Already documented. Fine. |
| codecov/project only | `#1014`, `#1016`, `#1017`, `#1007`, `agent-linux#707`, `#709` | n/a | Minor. |

No open PR has merge conflicts. `#366` showed UNKNOWN because GitHub was still computing. Perf-lane note: `core-admin#1006`, where ben-grande asked on 10 Dec 18:46 for split commits and human-written text, got a push on 11 Dec 01:12. Commit split not verified here.

---

## (v) Mailing-list targets with a verified fix that was never mailed (or not visibly delivered)

Mailed and archived on lore and lists.xenproject.org, 11 Dec 20:43-20:47 UTC: `kit-01` usbip 0/4, `kit-02` evtchn 0/2, `kit-03` xencrsh (+v2), `kit-04` ioreq, hvm-mmio, pt-irq, `kit-06` xenstored 02-06, `kit-07` xenconsoled, `kit-08` netback 1/2-2/2. No maintainer replies yet, except the sashiko-bot reviews on usbip.

| # | Target list | Fix never mailed | Recorded reason | Recommended action |
|---|---|---|---|---|
| v-1 | xen-devel | `ecosystem-xenstored-20261211/03-xen-staging-xenstored-0001-connection-reset-target-release.patch` (the manifest said "Split 03 first") | none | Split, then mail, or record why not. |
| v-2 | **security@xenproject.org** (Xen policy, per the tracker's own section 4), else xen-devel | Guest-reachable fixes with Bar 1 and Bar 2 PASS in `xen-upstream-staging-2026-12-10.md`: `xen-qemu/11327-02` (vcpu_time UAF race), `-03` (compat xlat `BUG_ON`), `-05` (PV sw-interrupt), `-07` (unmapped ioreq NULL deref), `-08` (L1 superpage part), `-09` (gnttab RO guard), `h10-02` (physmap M2P race, advisory 22), `11327-xenstored-domain-uaf` with `p1/0010`, `0017`, `0018` (advisory 26), `p1/0001` (vPIC `BUG_ON`, un-gated in release builds), `p1/0013` (MSI-X RCU) | Only "Bar 3 FAIL (not booted)", which is a reason for the private security report, not for never sending them | Send to security@ as already-public, unembargoed, one mail per defect, as the tracker itself recommends. Or record "not sent: model-only". |
| v-3 | xen-devel (hardening) | `p1-xen-419` 0002, 0004, 0006-0011, 0015, 0016, 0019 and `s1-xen-boot` 0001-0005, 0007-0011, 0013-0015 (Bar 2 FAIL: boot-time, dom0-only or hardware) | none in the manifest | Record "no guest-reachable impact, not sent", or batch-mail as RFC hardening. |
| v-4 | grub-devel | GNU GRUB Multiboot ELF RFC `<179704986062.2642324.8451939378434902331@proton.me>`: **not visible** on lore or in the lists.gnu.org grub-devel 2026-12 thread index. Also `saturation/s1-xen-boot/grub-upstream-kern-xen-cmdline-alloc-failure.patch` was never mailed. | none | Check the shared inbox for a moderation notice. Send the cmdline-alloc fix or record why not. |
| v-5 | linux (xen-devel, netdev, linux-block, linux-usb) | `linux-kernel/11329a` netfront, `11329b` blkfront, `11329d` vhci, `11331b` gntalloc, `11331c` gntdev, `11331e` privcmd, `11331g` scsiback; `post-saturation/p2-linux-618` 0002, 0004, 0005, 0007-0013; `saturation/s3-linux-kernel` 0003-0007 and S3-01-K1 | `verification/verified-patches/linux-upstream-mainline-2026-12-10.md` section 4 says the drafts are "not ready" (mixed fixes, no runtime test, need a rebase on mainline). That is honest, but it is not one of the accepted reasons. | Split and rebase the guest-reachable ones (netfront, blkfront, usbip) and send them as `[RFC PATCH net]` or to linux-block. Record the rest as "not sent: model-only". |
| v-6 | win-pv-devel | `qwt-win64-upstream/08-xenproject-xenvif-ring-response-bounds.diff` (went privately to security@xenproject.org on 10 Dec only) and `09-xenproject-xeniface-wmi-bounds.diff` (never sent) | none | Mail as RFC after the security@ reply, or record a reason. |
| v-7 | trousers-tech (SourceForge) | `final-completion-20261212/17-trousers-system-data-bounds-v2.diff` | "not filed" | See i-12. |
| v-8 | qemu-devel | p3-qemu-902, s2-qemu-stubdom, qemu-upstream-master, 11326a-d | QEMU `llm-usage.rst` (valid) | None. |

---

## Output files

- AWS: `/srv/qubes-lab/runs/completion-20261212/B-submissions/submission-ledger.json` (83 advisory records with upstream actions, live GitHub state, RFC threads, gap flags; plus never-contacted repo map and new upstream facts)
- AWS: `/srv/qubes-lab/runs/completion-20261212/B-submissions/gaps.md` (this file)
- Supporting files: `gh-state-2026-12-12.json` (trimmed live state of 232 issues/PRs), `advisories-extract.json`, `patch-target-coverage.json`, `refs-raw.json`, `build_ledger.py`
- Local copy: `/tmp/opencode/completion-20261212/B/gaps.md`
