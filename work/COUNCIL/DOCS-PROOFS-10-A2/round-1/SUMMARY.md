# Council DOCS-PROOFS-10-A2, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 47 cuts applied, 0 not found | - | - | 101 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 84 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOFS-10-A2/round-1/cut-docs.patch` (47 cuts applied, 0 not found in the text).

### Cuts

- DELETE "One known limit was reproduced and remains."
- REPLACE "Workstation A only subscribes to `HS_DESC` and listens. Workstation B does the work. The table shows run 2, and run 1 gave the same numbers." WITH "A listens for `HS_DESC` events while B performs the actions below. Runs 1 and 2 gave identical counts."
- REPLACE "Evidence tier: live, with a real Whonix gateway and workstations on the real Tor network. This run is not Qubes-Whonix. The Qubes-Whonix run is in the section above." WITH "This live KVM run used Whonix on the Tor network. The Qubes-Whonix results are above."
- REPLACE "At boot, a Whonix-Workstation qube rewrites IP addresses as root in config files, two of them in the home directory of the user." WITH "At boot, Whonix-Workstation rewrites IP addresses as root in config files, including two in the user's home directory."
- DELETE "The test ran on Qubes OS 4.3.2 with Debian packages built from the base and from the PR head."
- REPLACE "Each package booted the qube after its IP address had changed:" WITH "The qube booted with each package after an IP change:"
- REPLACE "Each package in turn was installed into a clone of the `whonix-workstation-18` template." WITH "Each package was installed in turn in a `whonix-workstation-18` template clone."
- REPLACE "The checks are functional checks of a boot service and of file contents, with no timing or memory claim." WITH "The tests checked the boot service and file contents, not timing or memory."
- REPLACE "These logs run the real qubes-whonix boot script that rewrites IP addresses, as root, against nine edge cases." WITH "The tests ran the qubes-whonix IP rewrite script as root against nine edge cases."
- REPLACE "The publishing step replaces host names, addresses and instance IDs in logs. Nothing else in these files was changed." WITH "Only host names, addresses and instance IDs were replaced for publication."
- REPLACE "The publishing step replaces host names, addresses and instance IDs in logs. Nothing else in this file was changed." WITH "Only host names, addresses and instance IDs were replaced for publication."
- REPLACE "The project lead answered that such a parser should not be written." WITH "The project lead advised against writing one."
- REPLACE "When a restart of the Whonix firewall service fails on a running Whonix-Gateway, for example after a typo in a firewall configuration file, the service locks the gateway down." WITH "If the firewall service fails to restart on a running Whonix-Gateway, for example after a configuration typo, it locks the gateway down."
- REPLACE "Two helper scripts changed between the stable run and the fix run, and `scripts/kit/` holds the later versions." WITH "`scripts/kit/` holds the two helper scripts revised between the stable and patched runs."
- REPLACE "The refused allow rule is what a user reported as qubes-issues#11017." WITH "A user reported the refused allow rule in qubes-issues#11017."
- REPLACE "The calling qube cannot choose the denied target. The user has to pick it in dom0. So no attacker controls the outcome." WITH "Only the user in dom0 can pick the denied target, so the calling qube cannot control the outcome."
- REPLACE "A compromised disposable could add a second file to a download that asked for one file and checked its SHA-256." WITH "A compromised disposable could add a second file to a single-file download with SHA-256 verification."
- REPLACE "Each line of the log names the case, the expected and the actual result, and the files written." WITH "Each log line lists the case, expected and actual results, and files written."
- REPLACE "the traces and the test summary written for the PR description." WITH "the traces and test summary for the PR description."
- DELETE "This PR doesn't change it."
- REPLACE "The screenshot script on `main` returned a dom0 terminal window when it was asked for the windows of a qube named `user`." WITH "Asked for the windows of qube `user`, the script on `main` returned a dom0 terminal window."
- REPLACE "The 5 unexpected results before the fix are the five calls listed above, all allowed." WITH "Before the fix, all 5 calls listed above were allowed unexpectedly."
- REPLACE "This record tests them after the fact: the packages and the template were built the way the project builds them, then run on a bare-metal Qubes OS 4.3.2 machine." WITH "After mailing the patches, we built the packages and template with the project's build process and tested them on bare-metal Qubes OS 4.3.2."
- REPLACE "The mail said that this patch makes the OpenRC firewall services work. It does not, and it was withdrawn:" WITH "The patch was withdrawn because it failed to make the OpenRC firewall services work as claimed:"
- DELETE "The reason is wrong, but the fix is right."
- REPLACE "The patch changes only the URL scheme of the mirror that CI uses. It runs in Forgejo CI and was not run here." WITH "The patch changes only the mirror URL scheme in Forgejo CI. It was not tested here."
- REPLACE "Two of the four bugs in the issue were run live, on qusal main and on the first head of the fix in ben-grande/qusal#148." WITH "The live test compared two of the four bugs on qusal main and the first head of ben-grande/qusal#148."
- DELETE "Item 3 uses a dummy `wg0`."
- REPLACE "This record compares qusal main with the head that ben-grande/qusal#148 had on 12 Dec, on throwaway qubes of a bare-metal Qubes OS 4.3.2 dom0." WITH "The test compared qusal main with the 12 Dec PR head on throwaway qubes on bare-metal Qubes OS 4.3.2."
- REPLACE "On 16 Dec its commit was written again with a new message and the same tree as the tested patch." WITH "On 16 Dec the commit message changed, but the tested tree stayed the same."
- REPLACE "With the patch (`1be6093`) the whole flow works. The rofi prompt opens from the vault," WITH "With `1be6093`, the vault opens the rofi prompt,"
- REPLACE "That happens after the bug is fixed, and the patch doesn't change it." WITH "The patch leaves that wait unchanged."
- REPLACE "The whole dom0 screen after the script was started with the xterm of the app qube focused." WITH "Full dom0 screen after starting the script with the app qube's xterm focused."
- REPLACE "With the first head of PR #2071, the key was exported to that drive and the drive was unmounted cleanly." WITH "The first head of PR #2071 exported the key and unmounted the drive cleanly."
- REPLACE "The export to `sd-admin`, which this PR doesn't change, was not run." WITH "The unchanged `sd-admin` export was not tested."
- REPLACE "The full test suite gives the same result on upstream and on `sdw-v1`: 3 failed, 120 passed, 18 skipped, and the same three tests fail on both." WITH "Upstream and `sdw-v1` had the same 3 failures, 120 passes and 18 skips."
- REPLACE "No issue was filed from this page, because the issue form of fwupd is for people, not AI agents." WITH "No issue was filed because fwupd reserves its issue form for people."
- DELETE "It's a side note."
- REPLACE "Both GRUB patches mailed to the GRUB development list on 12 December 2026 were built from GNU GRUB master, 2.18~rc1, and booted, stock against patched." WITH "The tests booted stock and patched GNU GRUB master, 2.18~rc1, for both patches mailed to grub-devel on 12 December 2026."
- REPLACE "Booting the Xen targets showed one detail that user-space sanitizer harnesses do not show." WITH "The Xen boots revealed what user-space sanitizers missed:"
- REPLACE "This is a functional memory-bounds test only, with no timing or side-channel measurement." WITH "The test checked memory bounds, not timing or side channels."
- REPLACE "When a live detach fails in the libxl driver of libvirt, the driver frees the device definition but leaves a pointer to it in the domain definition." WITH "When a live detach fails, libvirt's libxl driver frees the device definition but leaves a dangling pointer in the domain definition."
- REPLACE "Each of the four patches fixes a bug that was reproduced on an unpatched kernel and did not show up with the patches." WITH "All four bugs reproduced on the unpatched kernel and disappeared with the patches."
- REPLACE "The scheduler tuning only makes the window easy to hit. The same report also shows up with no tuning at all during the plain `testusb` runs of the regression test below:" WITH "Scheduler tuning makes the race easier to hit, but the `testusb` regression runs below also reproduce it without tuning:"
- REPLACE "The buffers of uvcvideo are whole pages, so what follows them varies from run to run." WITH "uvcvideo uses whole pages for buffers, so the following memory varies between runs."
- DELETE "One path stays open with it."
- REPLACE "This folder holds the test record for the three RFC patches that fix them." WITH "Three RFC patches fix these bugs."

### Reader

1. This updates 26 proof pages covering Qubes OS, Whonix and related projects. It explains what each test demonstrated, which revision it tested, and where to find subsequent tests or corrections.

2. Someone reviewing an open pull request can mistake a test of an earlier revision for evidence about the current code. For example, the first SecureDrop test successfully exported a key to a drive labelled `CLÉ`, but the revised branch rejects that label.

3. The change identifies earlier test runs, links to newer results, and reorganizes the evidence into results, setup, limitations and supporting files. It also records withdrawn patches, unsuccessful tests and findings that weren't submitted upstream.

4. Keeping the original test records preserves the evidence behind earlier submissions. Linking to subsequent runs lets readers see which conclusions still hold without rewriting the history of the tests.

5. I'd check that the revision links point to the intended commits and that the reported results agree with the logs. Three points need clarification:
   - The Alpine page says interrupted runs aren't used for the results, then cites `raw/alpine-patched.attempt8-git-qube-not-created.log` for the firewall result. Which part finished before the interruption?
   - The qusal#148 introduction says an audio qube receives its clients' events, but the limitations say there was no running audio qube. The test established what the subscriber received.
   - The USB/IP page reports 2,000 successful racing unlinks alongside `discard_ok=1999/2000`. Does the remaining request count as a successful completion before cancellation?

6. I would have skipped these sentences, particularly where they recur across pages:
   - “The branch has been reworked since, as the top of this page says.”
   - “This live KVM run used Whonix on the Tor network.”
   - “The Qubes-Whonix results are above.”
   - “It is kept for completeness.”
   - “No claim in the mailed series was contradicted.”
   - “Both KVM hosts were full when this pass started.”
   - “Nothing here depends on timing or memory accounting.”
   - “Nothing here depends on timing or memory.”
   - “Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, other steps as in the table above.”
   - “Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier steps by models this record does not name.”
   - “Models used: text of this page revised on 18 Dec 2026 by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier text and steps by models this record does not name.”
   - “Written with AI assistance.”

7. No section titled “Testing and verification” is visible in the supplied text. The proof pages already show the results and limitations. I'd open the linked logs or revised test records to resolve the specific questions above.
