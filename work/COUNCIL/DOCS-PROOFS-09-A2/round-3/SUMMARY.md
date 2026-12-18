# Council DOCS-PROOFS-09-A2, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 30 cuts applied, 1 not found | - | - | 89 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 62 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOFS-09-A2/round-3/cut-docs.patch` (30 cuts applied, 1 not found in the text).

### Cuts

- REPLACE "The messages in full: the first stock and reverted calls got" WITH "The first stock and reverted calls got"
- REPLACE "Qubes OS 4.3 ships agent 1.1.2, so the commit was cherry-picked onto the `v1.1.2-r4.3` tag, without conflicts." WITH "The commit cherry-picked cleanly onto `v1.1.2-r4.3`."
- REPLACE "The UpdateVM part uses the real sys-firewall and the real `qubes.ReceiveUpdates` path." WITH "The test uses sys-firewall and the real `qubes.ReceiveUpdates` path."
- REPLACE "The webcam sender in a qube streams video even when the caller asks for a port it doesn't support. It supports only the port `dev-video0`." WITH "The webcam sender supports only `dev-video0`."
- REPLACE "A malformed webcam entry in a qube's QubesDB makes the webcam list in dom0 fail for that qube." WITH "A malformed QubesDB entry breaks the webcam list in dom0 for that qube."
- REPLACE "four of them were only there, not yet in the stable repository." WITH "four were missing from the stable repository."
- REPLACE "A second, independent pass checked 148 of them against the patches and commits." WITH "An independent check compared 148 entries with the patches and commits."
- REPLACE "Its build also drops some hardening options, so the shipped stubdomain kernel is built without `CONFIG_STACKPROTECTOR` and without `CONFIG_CPU_MITIGATIONS`." WITH "The build drops hardening options, leaving the shipped kernel without `CONFIG_STACKPROTECTOR` or `CONFIG_CPU_MITIGATIONS`."
- REPLACE "No cross-boundary confidentiality or integrity break was demonstrated: no security impact was demonstrated under the Qubes OS threat model." WITH "The audit showed no cross-boundary confidentiality or integrity break or other security impact under the Qubes OS threat model."
- REPLACE "The index was checked on 13 December 2026 UTC. The table counts its 549 entries" WITH "The table covers all 549 index entries checked on 13 December 2026 UTC"
- REPLACE "KSM doesn't matter here: a crash test depends on neither timing nor memory sharing." WITH "The crash test depends on neither timing nor memory sharing."
- REPLACE "Each one returns straight from the function and skips the release of `domctl_lock` at its end." WITH "Each returns before the function releases `domctl_lock`."
- DELETE "Only changing the net qube is blocked."
- REPLACE "The one more check in the second log is the `sscanf` check of `disk_eject_xswatch_callback`." WITH "The second log also checks `sscanf` in `disk_eject_xswatch_callback`."
- REPLACE "The Xen hypervisor of the Qubes R4.4 development repository ships without the fixes for XSA-524, XSA-525, XSA-535 and XSA-543. The package is `xen-4.22.0-1.18.fc41` in `rdevel/current-testing`." WITH "Qubes R4.4 ships `xen-4.22.0-1.18.fc41` in `rdevel/current-testing` without the fixes for XSA-524, 525, 535 and 543."
- REPLACE "The pull request adds a function that lets a pipe server identify its clients, and it changes no existing caller. The function is `QpsGetClientToken()`." WITH "The new `QpsGetClientToken()` lets a pipe server identify its clients. No existing caller changes."
- DELETE "Nothing changes without a caller of the new API."
- DELETE "The cleanup is not in the current PR."
- REPLACE "Each scenario ran over live qrexec, from a target qube to the controller in dom0. It ran once with the stock RPM, `0134e17`, and once with the PR RPM, `885091c`:" WITH "Each scenario ran over live qrexec from a target qube to the controller in dom0, once with the stock RPM `0134e17` and once with the PR RPM `885091c`:"
- REPLACE "Unit tests and byte-identical transfer checks covered the Ansible connection plugin for Qubes and its transfer client, with a simulated target and not real qubes. The transfer client is `bombshell-client`." WITH "Unit tests and byte-identical transfer checks covered the Ansible connection plugin for Qubes and `bombshell-client` with a simulated target, not real qubes."
- REPLACE "When the vault qube can't decrypt a password entry, the client command that reads it still reports success, with empty output. On `master`, `qvm-pass show ENTRY` exits 0." WITH "On `master`, `qvm-pass show ENTRY` exits 0 with empty output when the vault qube can't decrypt the entry."
- REPLACE "The patch file that this record names, `patch/0001-PassRead-return-the-exit-status-of-pass-not-of-cat.patch`, is missing from this folder, so the record can't show the tested change byte for byte." WITH "This folder lacks `patch/0001-PassRead-return-the-exit-status-of-pass-not-of-cat.patch`, so the tested change can't be compared byte for byte."
- REPLACE "The patch file that this record names, `patch/0001-ConnectToFolder-refuse-paths-that-go-through-a-symli.patch`, is missing from this folder, so the record can't show the tested change byte for byte." WITH "This folder lacks `patch/0001-ConnectToFolder-refuse-paths-that-go-through-a-symli.patch`, so the tested change can't be compared byte for byte."
- REPLACE "Between the runs, the package of the server was replaced by the patched build, and the installed `ruddo.ConnectToFolder` has the `cd -P` check" WITH "Between runs, the server got the patched package. The installed `ruddo.ConnectToFolder` has the `cd -P` check"
- REPLACE "All 24 runs ended as expected, eight on each of master, AEM and grub-sl-2.12-v16" WITH "All 24 runs ended as expected, eight per branch"
- REPLACE "With the PR, the run above covers this case: the `cmd.exe` stand-in was present there too and never ran, and the log shows" WITH "The PR run above also included the `cmd.exe` stand-in. It never ran. The log shows"
- REPLACE "These are lazbuild cross builds and FreePascal unit tests of the Whonix installer. They didn't run on Windows." WITH "The Whonix installer’s lazbuild cross builds and FreePascal unit tests ran outside Windows."
- REPLACE "The base profile has no `apparmor-profiles`, although onion-grater matches `apparmor-profiles` rather than `exe-paths` for local connections that it ties to a PID." WITH "For local connections it ties to a PID, onion-grater matches `apparmor-profiles` rather than `exe-paths`."
- REPLACE "When kloak starts, a newline in the Wayland socket name or in the runtime directory adds an extra line to the environment that kloak runs with. That environment is the file `/run/kloak_wl_compositor_data`." WITH "When kloak starts, a newline in the Wayland socket name or runtime directory adds a line to its environment file, `/run/kloak_wl_compositor_data`."
- REPLACE "These are injection tests of the script that finds the Wayland compositor for kloak, and a check of the shipped kloak AppArmor profile in enforce mode. The script is `find_wl_compositor`." WITH "The tests checked injection in `find_wl_compositor`, which finds kloak's Wayland compositor, and the shipped kloak AppArmor profile in enforce mode."

### Reader

1. This rewrites 26 proof READMEs covering Qubes OS, Xen, Windows tools, TrenchBoot, Whonix and related projects. Each page explains what the tests demonstrated, which revision they covered and what happened upstream afterwards.

2. Maintainers and users reading the older proof pages could mistake a superseded fix for the current one. For example, the original Salt fix randomized the management qube's name, while the revised fix keeps the name and refuses to reuse an existing qube.

3. The pages lead with the observed failure and result, identify the tested revision, link later revisions, and distinguish live tests from harnesses and untested cases. They also record merged, withdrawn and outstanding changes. No implementation changes are included.

4. Keeping the historical results alongside links to newer tests lets readers check what was actually demonstrated without attributing those results to a different patch.

5. I'd check the revision links, commit identities and upstream status against the original records. Three points need particular attention:

   - The Salt workaround ends with “an existing qube with that name” immediately after describing the randomized name. Does it mean the original unsuffixed name?
   - The qubes-pass page says `master` returns success on decryption failure, although it also says the fix was merged. Does it mean the tested base commit?
   - The webcam #49 disclosure says every test ran on Qubes OS 4.3.2, while the lint checks ran in a Fedora container. Does “every test” exclude those checks?

6. I would have skimmed these sentences, particularly where they recur across pages:

   - “On 18 December the PR was open, with no review.”
   - “See Files for the live log.”
   - “Only lab host names, addresses and instance IDs were changed in the logs.”
   - “Paths refer to the test machine's scratch directories.”
   - “Both throwaway qubes and the temporary dom0 policy file were removed after the test.”
   - “The three qubes were removed after the run.”
   - “Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra, other steps as in the table above.”
   - “Written with AI assistance.”

7. No “Testing and verification” fold appears in the supplied text. The proof pages already show their results and limitations directly. I'd open the linked logs or the revised proof where the distinction between the tested and current versions matters.
