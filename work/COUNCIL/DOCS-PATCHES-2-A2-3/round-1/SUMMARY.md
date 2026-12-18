# Council DOCS-PATCHES-2-A2-3, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut patches__verified__final-completion-20261212__README.md: openai/gpt-6.3-astra | 20 cuts applied, 0 not found | - | - | 52 s |
| reader patches__verified__final-completion-20261212__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 43 s |
| cut patches__verified__frontiers__README.md: openai/gpt-6.3-astra | 15 cuts applied, 0 not found | - | - | 41 s |
| reader patches__verified__frontiers__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |
| cut patches__verified__full-tcb-20261210__README.md: openai/gpt-6.3-astra | 14 cuts applied, 0 not found | - | - | 36 s |
| reader patches__verified__full-tcb-20261210__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 39 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## patches__verified__final-completion-20261212__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-3/round-1/cut-patches__verified__final-completion-20261212__README.md` (20 cuts applied, 0 not found in the text).

### Cuts

- DELETE "These are the last patches of the audit."
- REPLACE "Each one went through a hostile second review, and where that review found a bug in the first patch, only the revised `v2` is published here." WITH "Each patch had a hostile second review. If it found a bug, only the revised `v2` is published here."
- REPLACE "Several claims were refuted or downgraded in review. The [last section](#refuted-and-downgraded-claims) lists them with the reason." WITH "The [last section](#refuted-and-downgraded-claims) explains why reviewers refuted or downgraded several claims."
- REPLACE "The mirror checker crashed when a mirror answered with an HTTP redirect." WITH "The mirror checker crashed on HTTP redirects."
- REPLACE "Harness running the real `install.sh` and main script with real `git` and `gpg` against real upstream history (mocked `qvm-*`); ShellCheck clean" WITH "Harness using the actual `install.sh`, main script, `git`, `gpg` and upstream history (mocked `qvm-*`); ShellCheck clean"
- REPLACE "The developer testbed policy let the dev qube tag any qube, including `vault`, and then get a shell in it." WITH "The testbed policy let the dev qube tag any qube, including `vault`, and get a shell in it."
- REPLACE "This is upstream PR #20 cherry-picked." WITH "Cherry-picked from upstream PR #20."
- REPLACE "This is upstream PR #21 cherry-picked:" WITH "Cherry-picked from upstream PR #21:"
- REPLACE "The elevated Windows installer ran a `VBoxManage.exe` or `cmd.exe` saved in the folder it was started from, as Administrator." WITH "The Windows installer ran `VBoxManage.exe` or `cmd.exe` from its start folder as Administrator."
- REPLACE "v2 only uses the default path, uses full `System32` paths, quotes the path and re-raises write errors." WITH "v2 uses only the default path and full `System32` paths, quotes the path and re-raises write errors."
- REPLACE "Patches `21` to `23` are the three hunks of one combined QA diff, split so each can be reviewed on its own. Together they produce the same tree as the combined diff." WITH "Patches `21` to `23` split one QA diff into three hunks for separate review. Together they produce the same tree."
- REPLACE "They are deliberately not sent as separate `QubesOS/*` PRs because they fix no user-visible bug." WITH "They weren't sent as separate `QubesOS/*` PRs because they fix no user-visible bug."
- REPLACE "Tracker only, not sent" WITH "Tracker only"
- REPLACE "a design question from this audit of 16 December waits for his answer." WITH "our 16 December design question awaits his answer."
- REPLACE "Not filed: there has been no TrouSerS activity since 2020, and the effect is a crash equal to deleting the file" WITH "Not filed: TrouSerS has been inactive since 2020, and deleting the file causes the same crash"
- REPLACE "The first report on the installer (`13`) also said that it searched all of `C:\` for `VBoxManage.exe`." WITH "The first report said the installer (`13`) searched all of `C:\` for `VBoxManage.exe`."
- REPLACE "A live test on Windows 11 didn't confirm that: a `C:\Tools\VBoxManage.exe` planted by another user was not run." WITH "A live Windows 11 test didn't confirm this: the installer didn't run `C:\Tools\VBoxManage.exe` planted by another user."
- REPLACE "Files that start with `From <sha>` are `git format-patch` output and apply with `git am`." WITH "Apply `git format-patch` files starting with `From <sha>` using `git am`."
- REPLACE "Only an optional hygiene fix remains, not published here." WITH "The optional hygiene fix remains unpublished here."
- REPLACE "Checked on a live 4.3.2 qube. `06` is kept only as future-proofing." WITH "Verified on a live 4.3.2 qube. `06` is only for future-proofing."

### Reader

1. This is an index of 24 patches from the 12 December 2026 audit, grouped by project and advisory. It explains what each patch addresses, where it went upstream, how to apply it, and which findings reviewers refuted or downgraded.

2. The issues vary by project. The ISO builder cached unverified template packages, a community tool lets a compromised qube write arbitrary files into dom0, and a Windows developer testbed gives its development qube access to other qubes. The builder issue is already fixed upstream, and the testbed policy doesn't ship in the user RPM.

3. The patches add signature checks, restrict file extraction and qube permissions, and fix several installer, bootloader and resource-handling bugs. The README distinguishes upstream fixes, pending submissions and patches kept only in the tracker.

4. A second review caught flaws in several initial fixes, so the directory contains only their revised versions. The README also explains why some findings don't warrant upstream submissions. The rationale for individual implementation choices varies; several rows don't state one.

5. I'd check that the checksums, patch bases and upstream statuses match the linked records. I'd also ask why the introduction ranks MEDIUM patch `01` above HIGH patch `05`, what actually breaks in `10` and `11`, and why the last table includes a confirmed, fixed UDP leak under “Refuted and downgraded claims.”

6. I would have skimmed these sentences:

   - “Each patch had a hostile second review.”
   - “The last section explains why reviewers refuted or downgraded several claims.”
   - “Patches `21` to `23` split one QA diff into three hunks for separate review.”
   - “Together they produce the same tree.”
   - “A first copy of the Multiboot ELF RFC went to that old list on 12 December 2026.”
   - “The fix was then mailed, with allocation checks for `kern/xen/cmdline`, as `[RFC PATCH 0/2]` to `<email>`, with the four current GRUB maintainers in Cc.”
   - “Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.”
   - “Review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no section titled “Testing and verification.” I'd open the relevant “Target, base and evidence” section before merging. The visible dry-run results establish that patches apply, but don't establish that they fix the reported behavior.

## patches__verified__frontiers__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-3/round-1/cut-patches__verified__frontiers__README.md` (15 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "These 20 patch series fix bugs in 15 Qubes OS 4.3 and Whonix/Kicksecure repositories that the audit had not covered before: 12 repositories audited for the first time, and newly audited parts of" WITH "The audit covered 12 new Qubes OS 4.3 and Whonix/Kicksecure repositories and previously unaudited parts of"
- REPLACE "All of them are outside the default Qubes security bulletin bar, in the [outside-threat-model folder](../../../advisories/02-outside-threat-model-worth-fixing/README.md), advisories 32 to 36." WITH "None meets the default Qubes security bulletin bar. See [advisories 32 to 36](../../../advisories/02-outside-threat-model-worth-fixing/README.md)."
- REPLACE "Several others went upstream as issues and pull requests that were still open on 18 December 2026, and some were not sent. The table under [Where they were sent](#where-they-were-sent) has the state of each." WITH "On 18 December 2026, several issues and pull requests remained open. Some patches were not sent. See [Where they were sent](#where-they-were-sent)."
- REPLACE "A password-protected PDF can skip re-encryption through `VIDEO ` output; also newline passwords, cancelling and the parsing of the page count" WITH "A password-protected PDF can skip re-encryption through `VIDEO ` output; also passwords with newlines, cancellation and page-count parsing"
- REPLACE "The pull request covers the repeated option only. The patch here also checks every unbind and bind write, and parses device IDs strictly." WITH "The pull request covers only the repeated option. This patch also checks every unbind and bind write and parses device IDs strictly."
- REPLACE "Not sent: no submission is recorded" WITH "Not sent: no submission recorded"
- REPLACE "The other findings are not reported." WITH "The other findings remain unreported."
- REPLACE "The counts are in the technical notes below." WITH "See the technical notes for counts."
- REPLACE "Reviews from two model families found problems, which were repaired and verified again." WITH "Two model families found problems. The fixes were verified again."
- REPLACE "The file was rebased onto `55a87fe7ae` and replaces the older one, together with the rebased" WITH "The replacement was rebased onto `55a87fe7ae` along with"
- REPLACE "There was one conflict: upstream's new error handling in `restore.py` (commit `1d0dcac`) was kept, with this project's escaping of the error text inside it." WITH "The one conflict in `restore.py` was resolved by escaping the error text within upstream's new error handling (commit `1d0dcac`)."
- REPLACE "Later patches that stack on top of this folder are in" WITH "See"
- REPLACE "The bug before the fix was also shown on dom0's shipped script with synthetic sysfs in" WITH "The pre-fix bug also occurred with dom0's shipped script and synthetic sysfs in"
- REPLACE "(note: this turns off PKCS#11 smartcards inside the vault)" WITH "(disables PKCS#11 smartcards in the vault)"
- REPLACE "Now checks `os.path.exists()` before splitting on `:`" WITH "Checks `os.path.exists()` before splitting on `:`"

### Reader

1. This is an index of 20 patch series from the December 3 audit of Qubes OS, Whonix and Kicksecure. It explains which bugs they address, which fixes reached upstream, and where to find the patches and verification records.

2. Qubes users can inadvertently leave PCI devices attached to dom0 or restore expired network access by saving Qube Settings. A split-ssh client can disrupt the shared agent for other clients. The Heads updater also bypassed Tor, but that fix has already reached the R4.3 stable repositories.

3. The page groups patches by advisory, records their upstream status as of December 18, and documents testing, rebases, patch dependencies and checksum verification.

4. Grouping by advisory lets readers connect each patch to its findings. The separate upstream table distinguishes fixes users can already obtain from patches that remain local, including ones that would break existing configurations.

5. I'd check that the 20 series account for all 15 repositories, that the regression results correspond to the downloadable patches after rebasing, and that the listed dependencies still apply in order. I'd also ask whether the split-ssh compatibility problem warrants a warning beside the download itself.

6. I would have skimmed these sentences:

   > Two model families found problems.

   > The fixes were verified again.

   > All four `qubes-manager` files (`qubes-manager-{main,r43}.patch` here and in `../saturation/s4-dom0-wm-gui/`) were also re-authored to `faycalbaklouti <faycalbaklouti@users.noreply.github.com>`.

   > Their trees and `git patch-id` didn't change.

   > Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.

   > Review by GPT 6.3 Astra.

   > Written with AI assistance.

7. There is no “Testing and verification” fold. I'd open “Target branch, code change and test counts of each patch” because the visible testing summary doesn't tell me what each series actually exercised. I'd open “Review records” if I needed to check which problems the reviewers found and how they were resolved.

## patches__verified__full-tcb-20261210__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-3/round-1/cut-patches__verified__full-tcb-20261210__README.md` (14 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The first six are fixes that went upstream as PGP-signed pull requests, among them a split-gpg2 signing-prompt bypass." WITH "The first six fixes were submitted upstream as PGP-signed pull requests."
- REPLACE "The others are reference diffs for the Mirage firewall, the `/dev/xen/*` permissions, two kernel backports, SecureDrop Workstation and three `release4.3` reliability fixes." WITH "The rest are reference diffs, including two kernel backports and three `release4.3` reliability fixes."
- REPLACE "Two running qubes with the same manually set IP on one net qube, as after starting a clone; the diff refuses that." WITH "Prevents two qubes sharing a net qube from running with the same manually set IP, as can happen after cloning."
- REPLACE "Turns on `anon-timezone` for Whonix qubes by default." WITH "Enables `anon-timezone` by default in Whonix qubes."
- REPLACE "An impossible producer index from the peer crashes the Mirage firewall, and every qube behind it loses network." WITH "An impossible producer index from the peer crashes the Mirage firewall, disconnecting all qubes behind it."
- REPLACE "The files use `.diff` extensions, so the historical counts of `.patch` files and the SHA-256 assertions of `pc-control-proofs` stay unchanged." WITH "Using `.diff` preserves historical `.patch` counts and the SHA-256 assertions of `pc-control-proofs`."
- REPLACE "with the PGP-signed pull request" WITH "with PR"
- REPLACE "the PGP-signed pull request [qubes-core-admin-addon-whonix#32]" WITH "PR [qubes-core-admin-addon-whonix#32]"
- REPLACE "The PGP-signed pull request [qubes-desktop-linux-manager#365]" WITH "PR [qubes-desktop-linux-manager#365]"
- REPLACE "CI passed (`success`) when this folder was published." WITH "CI passed (`success`) at publication."
- REPLACE "The kernel part went to xen-devel on 11 December 2026 as two patches: the `BIND_STATIC` hardening, then the new `IOCTL_EVTCHN_STATUS` ioctl" WITH "Two kernel patches went to xen-devel on 11 December 2026: `BIND_STATIC` hardening, then the new `IOCTL_EVTCHN_STATUS` ioctl"
- REPLACE "No upstream submission of these two files is recorded" WITH "No upstream submission is recorded"
- REPLACE "Not filed, apart from a notice to the SecureDrop Workstation maintainers" WITH "Not filed. SecureDrop Workstation maintainers were notified"
- REPLACE "The rest was not sent: it reads only trusted input from dom0." WITH "The rest was unsent because it reads only trusted dom0 input."

### Reader

1. This is an index of 19 diffs from the December 2026 Qubes OS audit and related research. It tells me what each diff addresses, which repository it targets, where it was submitted and where to find the test results.

2. Several problems affect Qubes users. A Split GPG client can bypass the signing prompt, cloned qubes can run with conflicting IP addresses, and a Mirage firewall crash can disconnect every qube behind it. The table doesn't explain the user-visible problem for several other diffs, particularly 14–19.

3. The README collects the proposed fixes, maps them to upstream issues and pull requests, and links the supporting evidence. It also records which fixes weren't submitted and, in some cases, why.

4. The `.diff` extension preserves historical patch counts and existing SHA-256 checks. The rationale for individual fixes is mostly not stated.

5. I'd ask what qualifies all 19 diffs as verified. The proof table stops at 15, and the live test for 17 couldn't reproduce the crash. I'd also ask why the introduction calls everything after 06 a reference diff when the submission table records upstream patches and pull requests for several of them. Were those submissions different versions of the archived diffs?

6. I skimmed these sentences:
   - “These 19 verified `.diff` files come from the 15-track line-by-line and compositional audit of the whole trusted computing base (`238/238` repositories, `82/82` cross-boundary components) and the live dom0 proofs of Traces 51–56.”
   - “CI passed (`success`) at publication.”
   - “CI passed (`success`) when this folder was published.”
   - “Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.”
   - “Review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no “Testing and verification” section to open. I'd follow the links in “Proofs” to establish which fixes were tested live and which were only built or checked against source. I'd particularly want the missing evidence for 16–19.
