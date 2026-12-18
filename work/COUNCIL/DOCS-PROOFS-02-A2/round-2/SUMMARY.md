# Council DOCS-PROOFS-02-A2, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut council-r2-docs.patch: openai/gpt-6.3-astra | 41 cuts applied, 1 not found | - | - | 126 s |
| reader council-r2-docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 72 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## council-r2-docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOFS-02-A2/round-2/cut-council-r2-docs.patch` (41 cuts applied, 1 not found in the text).

### Cuts

- REPLACE "This page tested its head of 12 December, `e1983c03`." WITH "The tested head was `e1983c03` (12 December)."
- REPLACE "The client sends `--trusted-key <fpr>`, and the backend stores that key as ultimately trusted. From then on, every client gets `TRUST_ULTIMATE` for signatures made with that key." WITH "The backend stores the key named by `--trusted-key <fpr>` as ultimately trusted. Every client then gets `TRUST_ULTIMATE` for its signatures."
- REPLACE "Client B is the qube whose logins should keep working, and client A sends the requests." WITH "Client A sends the requests. Client B checks that logins still work."
- REPLACE "The stock build is upstream main at `b7082e9`, which uses `socat`." WITH "Stock is upstream main at `b7082e9`."
- REPLACE "The header of each log records them." WITH "Both log headers record them."
- REPLACE "After a review, the pull request now also treats an option file that exists but can't be read as an error." WITH "The revised pull request also treats an existing but unreadable option file as an error."
- REPLACE "These are in `logs/runB-fixed.log`, sections B4, R1 and R2, all with the fixed RPM:" WITH "With the fixed RPM (`logs/runB-fixed.log`, sections B4, R1 and R2):"
- REPLACE "So they can't run in a container, and stopping qubesd on the shared test host was not done." WITH "They can't run in a container, and qubesd was left running on the shared host."
- DELETE "The code that this page tested is no longer upstream."
- REPLACE "After a qubesd restart, a USB stick that was attached before it could no longer be detached." WITH "Restarting qubesd prevented detaching an already attached USB stick."
- REPLACE "At the time of this test, a USB device attached to a qube could not be detached again on the main branch." WITH "On the tested main branch, an attached USB device could not be detached."
- REPLACE "The same holds when the device was attached before a `qubesd` restart, which is case B in each log: `main` fails, and the PR detaches." WITH "In case B of each log, the device was attached before a `qubesd` restart. Detach failed on `main` and worked with the PR."
- REPLACE "Every run happened in one dom0 boot" WITH "All runs shared one dom0 boot"
- REPLACE "When several USB devices are attached to a qube at the same time, some of them can stay unattached." WITH "When a qube attaches several USB devices at once, some attaches can fail."
- REPLACE "The patch, 4 lines, denies those cases, and valid setups keep working." WITH "The 4-line patch denies those cases. Valid setups still work."
- DELETE "The end of the log shows it."
- REPLACE "The test used a dedicated PAM service with three lines:" WITH "The dedicated PAM service contained:"
- REPLACE "The local master keys are left out of the comparison." WITH "The comparison excludes local master keys."
- REPLACE "A build of the full `qubes-template-gentoo` image was not run." WITH "The full `qubes-template-gentoo` image was not built."
- DELETE "Both ran directly on Fedora 44 against Google's live repository."
- REPLACE "tests it, and the results below are those of the earlier head." WITH "tests it."
- REPLACE "The regression run signed twice to check idempotence, then published. Then it ran `rpmkeys --checksig` and `gpg --verify repomd.xml.asc`." WITH "The regression run signed twice to check idempotence, published, then ran `rpmkeys --checksig` and `gpg --verify repomd.xml.asc`."
- REPLACE "The step under test is `make iso-templates-cache`, run on a local repository." WITH "The test ran `make iso-templates-cache` on a local repository."
- REPLACE "It ran once with stock main at `12fc331b` and once with the patch, and both runs gave the same result." WITH "Stock main at `12fc331b` and the patch gave the same result in one run each."
- REPLACE "The result was the same with git 2.43.0" WITH "The result held with git 2.43.0"
- REPLACE "Five bugs in the publish plugins of qubes-builderv2 leave a repository in the wrong state, or make a publish step fail." WITH "Five qubes-builderv2 publish bugs leave a repository in the wrong state or make publishing fail."
- REPLACE "With the add-on built with the pull request, Whonix templates got the `anon-timezone` feature after a qubesd restart." WITH "With the PR build, Whonix templates got `anon-timezone` after a qubesd restart."
- DELETE "The installed file hashes below show it."
- REPLACE "The PR revisions, for reference:" WITH "PR revisions:"
- REPLACE "The client is a halted AppVM that is not a disposable." WITH "The client is a halted, non-disposable AppVM."
- REPLACE "The restart here is of `lightdm.service`." WITH "The test restarted `lightdm.service`."
- DELETE "The checks went through the PipeWire `Dummy Output` and `auto_null.monitor`."
- REPLACE "With the PR, `rpm2archive -n` writes the payload uncompressed, and `tar` reads it as it is." WITH "With the PR, `rpm2archive -n` writes an uncompressed payload for `tar`."
- DELETE "The first column counts the `admin.vm.CurrentState` calls of all dom0 clients."
- REPLACE "In the after window no dom0 client made any `admin.vm.CurrentState` call at all, qui-domains and qvm-start-daemon included, after their reconnect." WITH "After reconnecting, neither qui-domains nor qvm-start-daemon nor any other dom0 client called `admin.vm.CurrentState` in that window."
- REPLACE "The skip decisions before and after the change were compared in the qubesos-ci image when the PR was written, as the PR description says." WITH "The PR describes a comparison of skip decisions before and after the change in the qubesos-ci image."
- REPLACE "The pull request was rebased later, and its fix was written again." WITH "The pull request was later rebased and the fix rewritten."
- REPLACE "That was wrong, because that is the backup this run used." WITH "That was wrong. This run used such a backup."
- DELETE "In both cases the audio qube started `pacat-simple-vchan` for the HVM and connected it to its sink."
- REPLACE "A restore of an uncompressed backup that misses the second chunk of dom0's home directory reported success, although the restored file was cut short." WITH "Restoring an uncompressed backup missing the second chunk of dom0's home directory reported success despite truncating the file."
- DELETE "The truncated restores leave the same result behind with every version."

### Reader

1. This rewrites 26 Qubes OS test reports to put the observed results first. It also distinguishes the patches that were tested from later revisions and fixes that maintainers merged independently.

2. Readers can mistake evidence from an earlier patch for proof that the current PR works. Some reports also misidentified what was tested. The Whonix report, for example, attributed two release-based builds to `main` and the PR head.

3. The revised reports lead with the failure and the result of the tested fix. They compare builds in tables, link the logs, identify untested cases and point readers to newer evidence where available.

4. A maintainer can see what the test established before reading the setup and logs. Keeping the earlier records also makes it possible to check what was actually tested when a PR has since changed.

5. I would check the links to revised proofs and compare the corrected build identities against the logs. Three points need clarification:
   - The two USB #65 reports describe the kernel gadget as a virtual stick and a real USB mass-storage device respectively. Was either test performed with physical USB hardware?
   - The builderv2 copy-out report gives both zero pytest failures and 11 failures in the same named CI image. Which test selections produced those results?
   - Several pages say the audit has sent only security fixes upstream since 14 December. Is that still accurate, and does that policy belong in individual test reports?

6. I would have skipped these sentences, especially where they recur across reports:

   - “Nothing in this test depends on timing or memory accounting.”
   - “This functional test measures no timing or memory.”
   - “The throwaway qubes, the template and the policy file were removed after the run.”
   - “All throwaway test qubes were removed.”
   - “The job logs were downloaded from gitlab.com.”
   - “The commits in `patch/` have the author faycalbaklouti and no Co-authored-by trailers, and their code is identical to the tested RPM.”
   - “Since 14 December 2026 the audit sends only security fixes upstream, so this one stays in this tracker.”

7. No. There is no “Testing and verification” fold in the supplied text. These are the proof pages themselves. I would open the linked logs for the discrepancies above.
