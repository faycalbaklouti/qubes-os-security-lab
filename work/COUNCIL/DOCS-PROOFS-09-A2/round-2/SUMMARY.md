# Council DOCS-PROOFS-09-A2, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 43 cuts applied, 1 not found | - | - | 104 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 78 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOFS-09-A2/round-2/cut-docs.patch` (43 cuts applied, 1 not found in the text).

### Cuts

- REPLACE "Such a qube can come from a backup restored with `qvm-backup-restore --paranoid-mode`, the restore mode meant for backups you don't trust." WITH "Restoring an untrusted backup with `qvm-backup-restore --paranoid-mode` can create such a qube."
- REPLACE "This is the first version of the fix in" WITH "This tests the first fix in"
- DELETE "The logs give each error in full."
- REPLACE "KSM was on in the host, which doesn't matter here: the results don't depend on timing or memory sharing." WITH "KSM was on in the host. The results don't depend on timing or memory sharing."
- REPLACE "The module is `qubessalt/__init__.py`, with the same sha256 in git and in the RPM, and the RPM is the admin-tools package." WITH "`qubessalt/__init__.py` has the same sha256 in git and in the admin-tools RPM."
- REPLACE "So a qube named `disp-mgmt-...` that exists while qubesctl is not running deserves a look. After restoring a backup you don't fully trust, check:" WITH "After restoring an untrusted backup, check for leftover management qubes:"
- REPLACE "When dom0 can't pass a notification on, the notification agent in the qube panics and exits, and a notification sent right after it isn't shown." WITH "When dom0 can't forward a notification, the qube's agent panics and exits, losing the next notification."
- REPLACE "With the fix, the application that sent the notification gets a D-Bus error, and the agent keeps running." WITH "With the fix, the sender gets a D-Bus error and the agent keeps running."
- DELETE "No dom0 package changed."
- REPLACE "The first row ran on bare metal, and the last one in a container." WITH "The first row ran on bare metal, the last in a container."
- REPLACE "The UpdateVM part uses the real sys-firewall and the real `qubes.ReceiveUpdates` path." WITH "The UpdateVM test uses sys-firewall and the real `qubes.ReceiveUpdates` path."
- REPLACE "The webcam sender in a qube streams video even when the caller asks for a port it doesn't support. It supports only the port `dev-video0`." WITH "The webcam sender supports only `dev-video0`."
- REPLACE "A physical webcam. `dev-video0` itself is unchanged by the PR, and the regression run shows that it works." WITH "A physical webcam."
- DELETE "Root in the backend qube wrote each entry alone."
- REPLACE "CI runs two commands, shellcheck and pylint. Both pass on `main`, on the fix commit and on the test commit, with shellcheck exit 0 and pylint 10.00/10" WITH "CI passed on `main` and both commits: shellcheck exited 0 and pylint scored 10.00/10"
- REPLACE "Since this audit, the eight advisories that were under embargo on 13 December were published on 15 December." WITH "The eight advisories under embargo on 13 December were published on 15 December."
- REPLACE "Patch 0630 makes the vchan structure start zeroed and makes cleanup skip ring buffers that were never set." WITH "Patch 0630 zeroes the vchan structure and skips unset ring buffers during cleanup."
- REPLACE "The full output of each run is in" WITH "Full output is in"
- REPLACE "KSM doesn't matter here: a crash test depends on neither timing nor memory sharing." WITH "This crash test depends on neither timing nor memory sharing."
- DELETE "That includes starting a qube, so dom0 has to be rebooted."
- DELETE "The merge into 4.19.6-9 wasn't built."
- REPLACE "On the data plane, the AppVM loses `eth0` (`Network is unreachable`), so isolation holds and the impact is control-plane availability only." WITH "The AppVM loses `eth0` (`Network is unreachable`), so isolation holds. Only changing the net qube is blocked."
- REPLACE "It still carried the same `0301` and `0302` files as the 4.19.6-7 tested here, because the later versions added XSA patches and changed neither file." WITH "Later releases added XSA patches but kept `0301` and `0302` unchanged from the tested 4.19.6-7."
- REPLACE "The pull request adds a function that lets a pipe server identify its clients, and it changes no existing caller. The function is `QpsGetClientToken()`." WITH "The PR adds `QpsGetClientToken()` so pipe servers can identify their clients. No existing caller changes."
- DELETE "Existing binaries keep working."
- DELETE "The new API does what QubesOS/qubes-core-agent-windows#19 needs."
- REPLACE "These are unit tests and byte-identical transfer checks of the Ansible connection plugin for Qubes, with a simulated target. They cover the plugin and `bombshell-client`, and they didn't run against real qubes." WITH "Unit tests and byte-for-byte transfer checks covered the Qubes Ansible connection plugin and `bombshell-client` with a simulated target, not real qubes."
- REPLACE "When the vault qube can't decrypt a password entry, the client command that reads it still reports success, with empty output. On `master`, `qvm-pass show ENTRY` exits 0." WITH "On `master`, `qvm-pass show ENTRY` exits 0 with empty output when the vault qube can't decrypt the entry."
- DELETE "The merged commit makes the one-line change described here."
- REPLACE "A client qube that may mount one folder of a server qube could read and write files outside that folder, through a symlink inside it." WITH "A client qube allowed to mount one server folder could follow a symlink inside it to read and write files outside it."
- DELETE "A remount of the granted root and the dom0 prompt for a client without a grant worked with the patch, and weren't run with `master`."
- REPLACE "After the run, the three qubes were removed, and so were the dom0 package and its files." WITH "The three qubes were removed after the run."
- REPLACE "In such a file, a segment has a `p_filesz` larger than its `p_memsz`, or a 32-bit `p_paddr + p_memsz` that wraps around." WITH "A segment's `p_filesz` exceeds `p_memsz`, or `p_paddr + p_memsz` wraps at 32 bits."
- REPLACE "Before the fix, the landing zone measures the wrong memory into PCR 18, and after the fix it measures the complete Multiboot2 information (MBI)." WITH "The fix makes the landing zone measure the complete Multiboot2 information (MBI) into PCR 18 instead of unrelated memory."
- DELETE "With the PR, the stand-ins were ignored."
- REPLACE "The issue text was rewritten on 16 December 2026, and it no longer makes that claim." WITH "The issue dropped that claim on 16 December 2026."
- REPLACE "The control-port filter gave the Whonix-Workstation the same answers with and without the change." WITH "The workstation got the same control-port replies."
- DELETE "The generated profile is `/etc/onion-grater.d/30_autogenerated.yml`."
- REPLACE "When kloak starts, a newline in the Wayland socket name or in the runtime directory adds an extra line to the environment that kloak runs with. That environment is the file `/run/kloak_wl_compositor_data`." WITH "A newline in the Wayland socket name or runtime directory adds a line to kloak's startup environment file, `/run/kloak_wl_compositor_data`."
- DELETE "In case 3 with the PR head, `/run/kloak_wl_compositor_data` was clean, `kloak` and `kloakwl` were active, and `EVIOCGRAB` returned `EBUSY`."
- DELETE "That is why I used a plain Debian guest with a real tty1."
- REPLACE "These are injection tests of the script that finds the Wayland compositor for kloak, and a check of the shipped kloak AppArmor profile in enforce mode. The script is the real `find_wl_compositor`." WITH "The tests checked injection in kloak's `find_wl_compositor` script and the shipped AppArmor profile in enforce mode."
- REPLACE "The logs are copied unchanged from the test run, apart from lab host names, addresses and instance IDs, and their paths point into the scratch directories of the test machine." WITH "Only lab host names, addresses and instance IDs were changed in the logs. Paths refer to the test machine's scratch directories."

### Reader

1. This rewrites 26 proof READMEs covering Qubes OS, Xen, Windows tools, TrenchBoot, Whonix and community projects. It explains what each test demonstrated, which version it tested and what happened to the corresponding fix upstream.

2. Maintainers and users reading older proof pages can mistake a superseded patch for the current fix or assume a test covered more than it did. For example, the first Salt fix used random disposable names, while the current PR rejects an existing name. The original Windows installer fix also included cleanup that the current PR dropped.

3. The pages lead with the observed problem and result, identify the tested revision, link to newer records and give the upstream status as of 18 December 2026. They separate results, test setup, limitations and supporting files. They also acknowledge missing evidence, failed runs and withdrawn claims.

4. Keeping the original results alongside links to later revisions lets reviewers see exactly what was tested without attributing those results to different code. The tables make it easier to compare the shipped and patched versions.

5. I'd check that the revision links resolve and that the tested trees match the commits described. I'd also ask about four points:

   - The Xen audit headline says every affecting XSA was fixed, but four fixes were available only in `security-testing`. Can the headline make that distinction?
   - The Windows installer #102 table says the interrupted PR run behaved the same as the successful base run, but the paragraph below says it later timed out. Which result does the table cover?
   - The Whonix installer page says the hijack happens after UAC consent either way, although UAC was disabled throughout. Can it identify that as an inference?
   - Can the missing `qubes-pass` and `qubes-shared-folders` patches be recovered? Otherwise, keep the explicit limits on what can be verified.

6. These are the sentences I'd skim or skip, quoting repeated wording once:

   > The logs are in [logs/](logs/).

   > On 18 December the PR was open, with no review.

   > The columns are the shipped `4.19.6-7` and the same with `0308`.

   > The steps are the checkpoints of the guest.

   > The advisory above and the hypervisor audit call it `C-01`.

   > The first attempt of this run couldn't start the transient `%posttrans` unit by hand, because the helper stopped its timer first, which unloads the unit.

   > That attempt changed no keys, and the live log above is the rerun.

   > Other tests on the same shared machine left the dialog and windows in the middle of the screen.

   > These copies use short names for the qube and the test directory.

   > The three qubes were removed after the run.

   > Both throwaway qubes and the temporary dom0 policy file were removed after the test.

   > The logs are copied unchanged from the test run, apart from lab host names, addresses and instance IDs, and their paths point into the scratch directories of the test machine.

   > This is a functional test with no timing or memory measurements, so KSM doesn't affect the results.

   > That is why I used a plain Debian guest with a real tty1.

   > The code review of the current commit, by GPT 6.3 Astra, asked to drop the made-up message, then approved tree `259f669e` twice, the second time after the plan review.

   > Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra, other steps as in the table above.

   > Written with AI assistance.

7. There is no collapsed “Testing and verification” section in the supplied text. The proof pages already show the results and limitations directly. I'd follow the linked logs where a result is ambiguous or where the tested revision differs from the current PR.
