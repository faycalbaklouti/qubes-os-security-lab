# Council DOCS-PATCHES-2-A2-3, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut patches__verified__final-completion-20261212__README.md: openai/gpt-6.3-astra | 19 cuts applied, 0 not found | - | - | 38 s |
| reader patches__verified__final-completion-20261212__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |
| cut patches__verified__frontiers__README.md: openai/gpt-6.3-astra | 19 cuts applied, 0 not found | - | - | 40 s |
| reader patches__verified__frontiers__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 45 s |
| cut patches__verified__full-tcb-20261210__README.md: openai/gpt-6.3-astra | 13 cuts applied, 0 not found | - | - | 45 s |
| reader patches__verified__full-tcb-20261210__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## patches__verified__final-completion-20261212__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-3/round-2/cut-patches__verified__final-completion-20261212__README.md` (19 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The most important is a supply-chain gap in the Qubes ISO builder (`01`, MEDIUM), which upstream has fixed with its own pull request." WITH "The top priority was a supply-chain gap in the Qubes ISO builder (`01`, MEDIUM). Upstream fixed it in its own PR."
- REPLACE "Where it found a bug, only the revised `v2` is published here." WITH "Where it found a bug, only `v2` is published here."
- REPLACE "The [last section](#refuted-and-downgraded-claims) explains why reviewers refuted or downgraded several claims." WITH "See [why reviewers refuted or downgraded claims](#refuted-and-downgraded-claims)."
- REPLACE "`dnf download` never checks signatures, so template RPMs cached for the ISO were not verified." WITH "`dnf download` never checks signatures, leaving cached ISO template RPMs unverified."
- REPLACE "`install.sh` verified the 2019 root commit and then installed the unverified tip into dom0." WITH "`install.sh` verified the 2019 root commit but installed the unverified tip into dom0."
- REPLACE "This only matters if Qubes ever loads its IPv6-disabled ruleset; on 4.3.2 the formula already works." WITH "Needed only if Qubes loads its IPv6-disabled ruleset. The formula works on 4.3.2."
- REPLACE "Ships the fixed `open-url.exe` and `vm-file-editor.exe` (`10`, `11`) instead of the stock 4.2.2 ones, and registers them so the CI tripwire passes" WITH "Replaces the stock 4.2.2 `open-url.exe` and `vm-file-editor.exe` with fixes `10` and `11` and registers them so the CI tripwire passes"
- REPLACE "`tcp-write-torrc` printed validation errors and wrote the torrc anyway, and the Unicode check never ran." WITH "`tcp-write-torrc` wrote the torrc despite reporting validation errors. The Unicode check never ran."
- REPLACE "v2 removes those four rules and keeps the two that helper-scripts still uses as a fallback." WITH "v2 removes those four rules and keeps the two helper-scripts fallback rules."
- REPLACE "Patches `21` to `23` split one QA diff into three hunks for separate review. Together they produce the same tree." WITH "Patches `21` to `23` split one QA diff into three hunks for separate review without changing the resulting tree."
- REPLACE "Tracker only, not sent" WITH "Tracker only"
- REPLACE "open, with no pull request because TrenchBoot expects a real-name sign-off." WITH "open. No PR because TrenchBoot expects a real-name sign-off."
- REPLACE "For GNU GRUB, an RFC went to the GRUB development list (see below)." WITH "GNU GRUB: RFC sent to the development list (see below)."
- REPLACE "A live Windows 11 test didn't confirm this: the installer didn't run `C:\Tools\VBoxManage.exe` planted by another user." WITH "In a live Windows 11 test, the installer didn't run `C:\Tools\VBoxManage.exe` planted by another user."
- REPLACE "GRUB now takes patches as merge requests on gitlab.freedesktop.org, and the old `<email>` list no longer takes them." WITH "GRUB now accepts patches through merge requests on gitlab.freedesktop.org, not `<email>`."
- REPLACE "A first copy of the Multiboot ELF RFC went to that old list on 12 December 2026." WITH "The first Multiboot ELF RFC went to the old list on 12 December 2026."
- REPLACE "Check the files from this directory with `sha256sum -c SHA256SUMS.txt`." WITH "In this directory, run `sha256sum -c SHA256SUMS.txt`."
- REPLACE "The others are plain diffs for `patch -p1` or `git apply`." WITH "For plain diffs, use `patch -p1` or `git apply`."
- REPLACE "The only sender is the trusted GUI daemon." WITH "Only the trusted GUI daemon sends it."

### Reader

1. This is a catalog of 24 patches from the December 12 audit, grouped by component and linked to their advisories. It records which fixes went upstream, how to apply the patches, and which security claims the reviewers rejected or downgraded.

2. People using the community dom0 helper can let a compromised qube overwrite files in dom0. Developers using the Windows driver testbed expose other qubes and dom0 windows to the development qube. The ISO builder also accepted unverified template RPMs, but upstream has already fixed that. The page describes several other problems with narrower impact.

3. The README documents the patches, their scope, review results and upstream status. The patches address problems ranging from missing signature checks and unsafe file extraction to resource leaks. None addresses a Qubes security bulletin.

4. Grouping the patches by advisory lets readers find the relevant fixes and evidence. The separate discussion of rejected claims explains why some patches remain in the tracker or carry a lower priority. The page doesn't explain why the MEDIUM builder issue took priority over the HIGH dom0 helper issue.

5. I'd check whether the published diffs still match the linked PRs, whether the application checks include `16b`, and which patches passed functional tests beyond applying cleanly. I'd also ask what actually breaks in Windows patches `10` and `11`, and how `07` and `08` fix the testbed problems.

6. I would have skimmed these sentences:

   - “Each patch had a hostile second review.”
   - “Where it found a bug, only `v2` is published here.”
   - “Patches `21` to `23` split one QA diff into three hunks for separate review without changing the resulting tree.”
   - “The first Multiboot ELF RFC went to the old list on 12 December 2026.”
   - “The fix was then mailed, with allocation checks for `kern/xen/cmdline`, as `[RFC PATCH 0/2]` to `<email>`, with the four current GRUB maintainers in Cc.”
   - “Written with AI assistance: Claude Opus 5.5 rewrote this page from its earlier version, GPT 6.3 Astra reviewed the text and suggested cuts, and no person checked it by hand.”

7. There is no section called “Testing and verification.” I'd open the “Target, base and evidence” fold for the patches I was considering, especially `05` to `12`, to see which fixes were exercised on a real system and which were only checked for clean application.

## patches__verified__frontiers__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-3/round-2/cut-patches__verified__frontiers__README.md` (19 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "These 20 patch series fix bugs in 12 Qubes OS 4.3 and Whonix/Kicksecure repositories audited for the first time, and in newly audited parts of" WITH "These fixes cover 12 newly audited Qubes OS 4.3 and Whonix/Kicksecure repositories and newly audited parts of"
- REPLACE "The most visible bugs: the Heads updater skipped Tor for its download," WITH "The Heads updater downloaded without Tor,"
- REPLACE "On 18 December 2026 several other issues and pull requests were still open, and some patches were not sent" WITH "On 18 December 2026 several other issues and pull requests remained open, and some patches were unsent"
- REPLACE "Only the last `rd.qubes.hide_pci=` option counts, so devices named in earlier ones stay in dom0" WITH "Only the last `rd.qubes.hide_pci=` option counts, leaving earlier devices in dom0"
- REPLACE "A client qube can add a key to the vault's shared SSH agent, or wipe or lock it for every other client" WITH "A client qube can add a key to the vault's shared SSH agent or wipe or lock it for all other clients"
- REPLACE "A notification that dom0 rejects crashes the qube's notification agent, plus other proxy fixes" WITH "A rejected notification from dom0 crashes the qube's agent, plus other proxy fixes"
- REPLACE "The pull request covers only the repeated option. This patch also checks every unbind and bind write and parses device IDs strictly." WITH "The pull request covers only the repeated option. The local patch also checks every unbind and bind write and strictly parses device IDs."
- REPLACE "No separate report of the Debian series or the other hardening is recorded." WITH "No separate report is recorded for the Debian series or other hardening."
- REPLACE "The other items were not sent: no impact beyond the documented design." WITH "Other fixes were not sent: no impact beyond the documented design."
- REPLACE "No submission is recorded for the other notification fixes." WITH "No submission recorded for the other notification fixes."
- REPLACE "the patch also carries the other fixes and would need splitting first." WITH "the patch needs splitting because it includes other fixes."
- REPLACE "Every series failed its regression tests before the patch and passed after it, built with `-Werror` or tested with `pytest` or `cargo test`." WITH "Regression tests failed before each patch series and passed after. Builds used `-Werror` or tests used `pytest` or `cargo test`."
- REPLACE "Two model families found problems. The fixes were verified again." WITH "Two model families found problems. The fixes were rechecked."
- REPLACE "The review logs and summaries are in" WITH "Review logs and summaries:"
- REPLACE "The one conflict in `restore.py` was resolved by escaping the error text within upstream's new error handling (commit `1d0dcac`)." WITH "Escaping the error text in upstream's new error handling resolved the one `restore.py` conflict (commit `1d0dcac`)."
- REPLACE "The rebased `main` file no longer applies on `d7d1016f4c`, the base in the 4 December manifest." WITH "The rebased `main` patch no longer applies to the 4 December manifest's base, `d7d1016f4c`."
- REPLACE "were refreshed so that they apply on the current `origin/HEAD` with `git am --whitespace=error` and are `pylint` clean." WITH "were refreshed to apply to the current `origin/HEAD` with `git am --whitespace=error` and pass `pylint`."
- REPLACE "Target branch, code change and test counts of each patch" WITH "Target branch, changes and test counts by patch"
- REPLACE "Check the files with `sha256sum -c SHA256SUMS.txt`." WITH "Run `sha256sum -c SHA256SUMS.txt`."

### Reader

1. This is an index of 20 patch series covering 15 repositories in the Qubes OS and Whonix/Kicksecure audit. It describes the bugs, links the patches to their advisories, and distinguishes fixes merged upstream from open reports and patches that were never submitted.

2. Heads users could download updates outside Tor despite requesting Whonix. Users who repeated the PCI hiding option could leave devices attached to dom0. A split-ssh client could disrupt the shared agent for other clients, and saving Qube Settings could restore expired network access. The tables list additional problems affecting individual components.

3. The patches address those problems across the 15 repositories. The README records which fixes reached upstream, what was tested, which revisions the patches apply to, and which later patches depend on them.

4. The text explains several submission decisions. For example, the split-ssh patch would break PKCS#11 users, and the Qube Manager patch needs splitting before submission. Why each technical fix was chosen is mostly not stated.

5. I'd check that the 20 series account for all 15 repositories, that the checksums match the rebased patches, and that the documented application order works. I'd also check the claim that every series had a failing regression test before the fix and a passing one afterward. The visible results establish that distinction clearly for Qube Manager, but not for the other series.

6. I would have skimmed these sentences:

   - “Builds used `-Werror` or tests used `pytest` or `cargo test`.”
   - “See the technical notes for counts.”
   - “Two model families found problems.”
   - “The fixes were rechecked.”
   - “All four `qubes-manager` files (`qubes-manager-{main,r43}.patch` here and in `../saturation/s4-dom0-wm-gui/`) were also re-authored to `faycalbaklouti <faycalbaklouti@users.noreply.github.com>`.”
   - “Their trees and `git patch-id` didn't change.”

7. There is no “Testing and verification” fold. I'd open “Target branch, changes and test counts by patch” to check the regression results and applicable revisions. I'd open “Review records” only if I needed to understand what the reviewers found and whether it was resolved.

## patches__verified__full-tcb-20261210__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-3/round-2/cut-patches__verified__full-tcb-20261210__README.md` (13 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The first six fixes went upstream as PGP-signed pull requests, among them a split-gpg2 signing-prompt bypass." WITH "The first six fixes went upstream as PGP-signed PRs, including a fix for a split-gpg2 signing-prompt bypass."
- REPLACE "The rest are reference diffs, among them a Mirage firewall fix, two kernel backports and three `release4.3` reliability fixes." WITH "The reference diffs include a Mirage firewall fix, two kernel backports and three `release4.3` reliability fixes."
- REPLACE "Prevents two qubes sharing a net qube from running with the same manually set IP, as can happen after cloning." WITH "Prevents two qubes on the same net qube from running with the same manually set IP after cloning."
- REPLACE "Text copied from dom0 has no size limit and no entry in the global clipboard metadata." WITH "Text copied from dom0 has no size limit or global clipboard metadata entry."
- REPLACE "The rebased hardening patch of [advisory 55]" WITH "Rebased hardening patch from [advisory 55]"
- REPLACE "with the PGP-signed pull request [qubes-core-admin#1011]" WITH "with PR [qubes-core-admin#1011]"
- REPLACE "For the existing issue [#11308]" WITH "For existing issue [#11308]"
- REPLACE "CI passed (`success`) when this folder was published." WITH "CI passed (`success`) at publication."
- REPLACE "This audit's own fix, [#242]" WITH "This audit's fix, [#242]"
- REPLACE "and this audit's pull request [#46]" WITH "and this audit's PR [#46]"
- REPLACE "A related fix for USB key export to a folder with a space in its path is" WITH "A related fix for USB key export to a path containing a space is"
- REPLACE "with pull request [#2071]" WITH "with PR [#2071]"
- REPLACE "The `Patch0005` part is the minor issue" WITH "`Patch0005` is tracked as minor issue"

### Reader

1. This is an index of 19 diffs from the December 10 Qubes audit and related research. It describes what each diff addresses, where it was submitted, and what evidence is available.

2. Several problems affect different users. A client qube can bypass the split-gpg2 signing prompt in an opt-in configuration. Cloned qubes can share a manually set IP, and Mirage firewall failures can bypass filtering or disconnect every qube behind the firewall. The user impact of several other diffs is not stated.

3. The README groups the diffs by problem, identifies their target repositories and branches, records upstream status as of December 18, and links to supporting traces for diffs 01–15.

4. Using `.diff` preserves historical `.patch` counts and the SHA-256 checks in `pc-control-proofs`. The rationale for the individual fixes is mostly not stated.

5. What does “verified” mean for each diff? Diff 17's live test couldn't reproduce the crash, and the proofs table stops at 15. I'd check the evidence for 16–19 and whether the upstream PRs contain the archived diffs or revised versions.

6. “These 19 verified `.diff` files come from the 15-track line-by-line and compositional audit of the whole trusted computing base (`238/238` repositories, `82/82` cross-boundary components) and the live dom0 proofs of [Traces 51–56](../../../traces/README.md).”

   “CI passed (`success`) at publication.” (Both occurrences.)

   “Written with AI assistance: Claude Opus 5.5 rewrote this page from its earlier version, GPT 6.3 Astra reviewed the text and suggested cuts, and no person checked it by hand.”

7. There is no “Testing and verification” section to open. I'd follow the links in “Proofs” to distinguish live before-and-after results from build checks, particularly given the result for diff 17.
