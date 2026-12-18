# Council DOCS-PAGES-A2-3, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs__qubes-issue-9717-dev-xen-permissions-research.md: openai/gpt-6.3-astra | 20 cuts applied, 0 not found | - | - | 57 s |
| reader docs__qubes-issue-9717-dev-xen-permissions-research.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |
| cut docs__coverage-ledger-2026-12-12.md: openai/gpt-6.3-astra | 15 cuts applied, 0 not found | - | - | 36 s |
| reader docs__coverage-ledger-2026-12-12.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |
| cut audit__README.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 30 s |
| reader audit__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 26 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs__qubes-issue-9717-dev-xen-permissions-research.md

Cut text: `/srv/lanes/council/DOCS-PAGES-A2-3/round-1/cut-docs__qubes-issue-9717-dev-xen-permissions-research.md` (20 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "We built and tested this Stage 1 hardening stack in booted nested-Xen 4.19.6 PVH guests running Linux 6.18.66:" WITH "We tested Stage 1 in nested-Xen 4.19.6 PVH guests running Linux 6.18.66:"
- REPLACE "**Published research and Stage 1 prototype artifacts:**" WITH "**Stage 1 logs and patches:**"
- REPLACE "[`../traces/53-nested-xen-issue-9717-dev-xen-privcmd-evtchn-status-and-bind-static.txt`]" WITH "[the full test log]"
- REPLACE "contain **zero** `capable(CAP_SYS_ADMIN)` checks anywhere in the driver" WITH "contain no `capable(CAP_SYS_ADMIN)` checks"
- REPLACE "Checking `@ArrayBolt3`'s `#9717` hypothesis against `xen/common/grant_table.c` separates what Xen blocks from what Xen permits." WITH "We checked `@ArrayBolt3`'s `#9717` hypothesis against `xen/common/grant_table.c`."
- REPLACE "Only point 1 was tested live (`logs/01`, check `[3]`); points 2 and 3 are source analysis and were not reproduced:" WITH "Only point 1 was tested live (`logs/01`, check `[3]`). Points 2 and 3 rely on source analysis alone:"
- REPLACE "Look at `map_grant_ref()` in `xen/common/grant_table.c:1092-1140`:" WITH "`map_grant_ref()` (`xen/common/grant_table.c:1092-1140`):"
- REPLACE "However, our line-by-line audit of `drivers/xen/evtchn.c` found a missing privilege check in `IOCTL_EVTCHN_BIND_STATIC` (`drivers/xen/evtchn.c:545-560`)." WITH "`IOCTL_EVTCHN_BIND_STATIC` lacks a privilege check (`drivers/xen/evtchn.c:545-560`)."
- REPLACE "## 3. Complete Inventory of `/dev/xen/*` Callers Across All 206 Qubes and Whonix Repositories" WITH "## 3. `/dev/xen/*` callers across all 206 Qubes and Whonix repositories"
- REPLACE "across all 206 repositories shows the exact split between root daemons and non-root `qubes`-group callers:" WITH "across all 206 repositories identified these root and non-root `qubes`-group callers:"
- REPLACE "**Non-obvious `GuiVM` catch (`shmoverride.c:512-520`):**" WITH "**`GuiVM` compatibility (`shmoverride.c:512-520`):**"
- REPLACE "## 4. Stage 1 Working Hardening Solution and Live Nested-Xen 4.19.6 Verification" WITH "## 4. Stage 1 hardening and live nested-Xen 4.19.6 tests"
- REPLACE "Why the server cannot simply look at its own port while waiting: the port was allocated with" WITH "The waiting server's port was allocated with"
- DELETE "Nothing changes on the local side, hence the separate domain-existence probe."
- REPLACE "Exact Xen 4.19.6 behaviour of that probe" WITH "Probe results in Xen 4.19.6"
- REPLACE "This is the last step, not part of a first deployment:" WITH "Deploy this last:"
- REPLACE "`0004` is independent. It is only needed if a GuiVM runs Xorg as a normal user; that was not checked in this lab." WITH "`0004` is independent and needed only if a GuiVM runs Xorg as a normal user. The lab did not check this."
- REPLACE "The isolated nested-Xen 4.19.6 QEMU verification suite ran from the lab work folder with `run_nested_xen_suite.sh`, on a fresh COW overlay. That script is not published in this repository." WITH "The isolated nested-Xen 4.19.6 QEMU tests ran on a fresh COW overlay with `run_nested_xen_suite.sh`. This repository does not include the script."
- REPLACE "In addition to the live nested-Xen PVH runs below, `opus-review/vchan_status_test.c` exercises all 15" WITH "`opus-review/vchan_status_test.c` exercises all 15"
- REPLACE "As proven in Section 2.3," WITH "As described in Section 2.3,"

### Reader

1. The document investigates how much control ordinary users have over their own qube through Xen device permissions. It presents a tested prototype that restricts access to privileged Xen operations while keeping inter-qube communication working, and outlines the remaining work for full user-to-root isolation.

2. In qubes where ordinary users lack administrative privileges, such as Kicksecure or `user-sysmaint-split`, members of the `qubes` group can still perform operations normally reserved for the guest kernel. The live tests show that an unprivileged process can disrupt XenStore communication. Some of the broader claims about access to kernel memory rely on source analysis alone.

3. Stage 1 adds a restricted event-channel status interface, updates `libvchan` to use it, restricts two Xen devices to root in guests, and fixes an event-channel teardown bug. Stage 2 proposes moving the remaining privileged operations behind a kernel interface or broker.

4. Simply restricting the devices would break existing `libvchan` clients and their ability to detect when a peer dies. The new interface provides the status information they need without granting unrestricted hypercall access. Other applications still require direct access to the remaining devices, so those restrictions need a separate design.

5. I would ask:
   - Can the opening distinguish the capabilities demonstrated live from those inferred from source?
   - Has the proposed package upgrade order been tested with existing templates, older kernels and a non-root GuiVM?
   - Does the claim that Stage 1 blocks raw hypercalls for guest root also apply to kernels booted inside the VM? Section 4.2 says those retain `xen_privcmd.unrestricted`.
   - Can the missing test script be published so another maintainer can reproduce the results?
   - What supports calling Stage 1 low-risk and ready for immediate deployment given the untested rollout?

6. I would have skimmed or skipped these sentences:

   > A different lab fix for the same code path exists in `<lab>/tcb/linux-6.18` commit `11c76c1a8`; only one of the two should go upstream.

   > The first version of this patch returned `VCHAN_DISCONNECTED` in that case, which would have broken every vchan in a VM running a kernel without the ioctl (`opus-review/logs/R1-vchan-unit-track0002.log`).

   > `bins/hardened/libvchan-xen.so.1` (`sha256=ae9b1daf21aa6f9193f166c73cc93ba42ffc940c6244b9c550d74d6b0842e921`, packed into `initrd/track14-initrd.gz`) was built from clean upstream `qubes-core-vchan-xen` `main` (`6a629c8`) plus the revised `patches/0002-qubes-core-vchan-xen-use-IOCTL_EVTCHN_STATUS.patch` inside `localhost/live-r43-fc41:latest`.

   > (Historical note: `logs/03a-vchan-peer-server.log` and `logs/03b-vchan-hardened-client.log` recorded the earlier run against the first `0002`; `logs/04`, `logs/05`, and `logs/06` below run the rebuilt revised `0002` and live pre/post `IOCTL_EVTCHN_BIND_STATIC` harness.)

7. Yes, if there were a collapsed “Testing and verification” section. I would want to see the before-and-after XenStore result, peer-death detection and old-kernel fallback. The rendered document already exposes the full traces inline, so I had to scan through them to find those results.

## docs__coverage-ledger-2026-12-12.md

Cut text: `/srv/lanes/council/DOCS-PAGES-A2-3/round-1/cut-docs__coverage-ledger-2026-12-12.md` (15 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Every QubesOS repository, every repository the audit cloned and every audited sibling project now has a recorded status." WITH "The ledger records the status of every QubesOS repository, cloned repository and audited sibling project."
- REPLACE "Nothing that Qubes OS R4.3 ships is unaudited." WITH "The audit covered everything Qubes OS R4.3 ships."
- REPLACE "The audit cloned 238 repositories: 123 QubesOS repositories, 81 others from Whonix, Kicksecure, `QubesOS-contrib` and Mirage, and 34 community repositories. All of them were fetched again on 12 December 2026." WITH "The audit cloned 238 repositories and fetched them all again on 12 December 2026: 123 from QubesOS, 81 from Whonix, Kicksecure, `QubesOS-contrib` and Mirage, and 34 from the community."
- REPLACE "Sibling projects outside that set were compared through the GitHub API." WITH "The audit compared other sibling projects through the GitHub API."
- REPLACE "Every component in `qubes-builderv2` `example-configs/qubes-os-r4.3.yml` (109 components) is audited." WITH "The audit covered all 109 components in `qubes-builderv2` `example-configs/qubes-os-r4.3.yml`."
- REPLACE "None of them is built for R4.3. They are archived repositories, obsolete forks, packaging for R4.2 or older, or build and test infrastructure." WITH "R4.3 builds none of these archived repositories, obsolete forks, packages for R4.2 or older, or build and test tools."
- REPLACE "`qubes-builder-github` isn't built for R4.3 either, because it is a plugin for the v1 builder." WITH "R4.3 excludes `qubes-builder-github` because it's a v1 builder plugin."
- REPLACE "From R4.2 on, the `Upload-component` step of `qubes-builderv2` uploads the packages." WITH "Since R4.2, `qubes-builderv2` uploads packages in `Upload-component`."
- REPLACE "The branch carries 56 Qubes commits on upstream `staging`. 55 of them are identical to the audited R4.3 patch queue (47 by `git patch-id`) or differ only cosmetically." WITH "Of 56 Qubes commits on upstream `staging`, 55 match the audited R4.3 patch queue (47 by `git patch-id`) or differ only cosmetically."
- REPLACE "Its history was rewritten, so it was checked again at `xenbus` `890f069`." WITH "After the history rewrite, the audit rechecked `xenbus` at `890f069`."
- REPLACE "It has three availability-only bugs, confirmed with a harness." WITH "A harness confirmed three availability-only bugs."
- REPLACE "Details are in [advisory 62]" WITH "See [advisory 62]"
- REPLACE "## New upstream activity since the audit" WITH "## Upstream activity since the audit"
- REPLACE "That is minor and was not sent." WITH "Minor; not sent."
- REPLACE "still covers all of our issue" WITH "still fully covers our issue"

### Reader

1. This is a snapshot of the Qubes OS security audit as of 12 December 2026. It claims all 109 components in the R4.3 build configuration were audited and explains why some repositories remain outside that coverage.

2. Neither of the two partially audited repositories exposes R4.3 users to the bugs described. The Xen branch has a lock leak and a debug assertion that only dom0 can trigger. The unreleased virtio-gpu frontend has three availability bugs.

3. The page records the audit status of 369 projects, defines what counts as audited, explains the exclusions and reports follow-up checks on upstream changes.

4. The R4.3 build configuration gives the audit a way to distinguish gaps that affect the shipped release from repositories that Qubes no longer builds. Requiring a review document tied to a commit makes the coverage claims checkable.

5. Where can I find the full list of 369 records and the review document for each audited commit? I'd check all 109 components against the build configuration at the audited revision. I'd also ask whether the two entries marked “partial” are still partial after the follow-up checks, and what remains unchecked if so.

6. I would have skimmed these sentences:

   - “The sibling projects are Heads, TrenchBoot, Dasharo, TrouSerS, `xen.git`, QWT-NG, the Whonix installer, Mirage dependents, quBSD, the kernel and QEMU, and the forum guides.”
   - “Since R4.2, `qubes-builderv2` uploads packages in `Upload-component`.”
   - “The `release4.3` cherry-pick `a1bc31ab` dropped 9 docstring lines, and the open PR `qubes-core-admin#1018` restores them.”
   - “`e26d1027` logs 10 to 16 lines per failed qube call.”
   - “Minor; not sent.”

7. There is no “Testing and verification” section to open. I'd follow a link to the underlying coverage records first, since the main claim is that everything R4.3 ships was audited.

## audit__README.md

Cut text: `/srv/lanes/council/DOCS-PAGES-A2-3/round-1/cut-audit__README.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This folder holds the working papers behind the advisories: an older Xen and CPU side-channel audit, and the first-pass notes on the Qubes components." WITH "This folder holds the working papers behind the advisories."
- REPLACE "What it is" WITH "Contents"
- DELETE "They are archived as written."
- REPLACE "Read this before opening the first-pass notes" WITH "Before reading the first-pass notes"
- REPLACE "The notes in `phase1/` and `phase2/` are kept unchanged, so the path from first finding to final advisory can be followed." WITH "We kept the notes unchanged so you can trace each finding to its final advisory."
- REPLACE "They are **not** the current statement of what is wrong:" WITH "They do **not** reflect the current findings:"
- REPLACE "They use short internal labels such as `F1` or `M2`. The advisories use plain titles instead." WITH "The notes use labels like `F1` and `M2`; the advisories use plain titles."
- REPLACE "Where a note and an advisory disagree, the advisory is right." WITH "If they disagree, trust the advisory."
- REPLACE "Each note starts with a link to the advisory that replaced it." WITH "Each note opens with a link to its replacement advisory."
- REPLACE "Reviewed advisory, and what review changed" WITH "Advisory and review changes"
- REPLACE "The reviews themselves are in [`verification/`](../verification/)." WITH "See [`verification/`](../verification/) for the reviews."

### Reader

1. This is a guide to the original Qubes security audit notes and the advisories that supersede them. It shows which findings survived review, which were downgraded or refuted, and where to find the supporting evidence.

2. Readers relying on the original notes could mistake outdated severity ratings and refuted claims for current findings. They could also mistake the older Xen audit for an all-clear despite the retraction of its coverage claim.

3. The README directs readers to the current advisories, maps each first-pass note to its replacement, and summarizes the review corrections.

4. Keeping the original notes lets readers trace how the findings changed during review without losing the historical record.

5. I'd check that every link resolves and that the summaries agree with the current advisories. In particular, the Split-GPG row says two findings remain in the threat model, but both links point outside it. The GUI agent row says MEDIUM, while the linked filename says LOW. Are these intermediate review decisions or the final classifications?

6. I would have skimmed these sentences:
   - “The notes use labels like `F1` and `M2`; the advisories use plain titles.”
   - “Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.”
   - “Review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. No. There is no “Testing and verification” section on this page. I'd follow the linked advisories and review records to check the classifications instead.
