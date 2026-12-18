# Council DOCS-PROOFS-10-A2, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 55 cuts applied, 1 not found | - | - | 96 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 66 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOFS-10-A2/round-2/cut-docs.patch` (55 cuts applied, 1 not found in the text).

### Cuts

- REPLACE "With the `HS_DESC` fix on top of PR #16, the watching workstation got none of those events, and the workstation doing the work still got every event it needed." WITH "With the `HS_DESC` fix on top of PR #16, the watcher got none of those events and the other workstation got every event it needed."
- REPLACE "The same cases were repeated on Qubes-Whonix, twice:" WITH "The same cases ran twice on Qubes-Whonix:"
- REPLACE "The signature was checked against the key of Patrick Schleizer," WITH "The signature was checked against Patrick Schleizer's key,"
- REPLACE "The VMs ran on throwaway overlays, which were deleted after the run." WITH "The VM overlays were deleted after the run."
- REPLACE "On the base package, the script, `replace-ips`, followed a symlink that the user put there and overwrote a root-owned `0600` file." WITH "On the base package, `replace-ips` followed a symlink the user put there and overwrote a root-owned `0600` file."
- REPLACE "dom0 then set the IP address of the qube to `10.137.0.231` and started it." WITH "dom0 then set the qube's IP to `10.137.0.231` and started it."
- REPLACE "They cover `replace-ips` from upstream `f4176a7` and with a version of the fix (patch md5 `e9788c86`)." WITH "They compare upstream `replace-ips` at `f4176a7` with a version of the fix (patch md5 `e9788c86`)."
- REPLACE "With the fix, the script also no longer updates a config file that is a symlink to another file inside `/home`." WITH "The fixed script also skips config files that symlink to other files inside `/home`."
- REPLACE "In Whonix, curl is a wrapper. It adds Tor's SOCKS proxy and a random username and password, so that every `curl`" WITH "The Whonix curl wrapper adds Tor's SOCKS proxy and a random username and password so each `curl`"
- REPLACE "The patch that came with this finding was such a parser (117" WITH "The proposed patch was such a parser (117"
- REPLACE "The rule meant to let only TCP out, `ip protocol != tcp`, matches IPv4 packets only." WITH "The TCP-only rule, `ip protocol != tcp`, matches only IPv4 packets."
- REPLACE "The result script now says when the delete and the add events are in one transaction." WITH "The result script now reports when delete and add events share a transaction."
- REPLACE "The recovery script now prints the exit code of curl and tries a second time if the first fetch fails." WITH "The recovery script now prints the curl exit code and retries once if the first fetch fails."
- REPLACE "Its third trial therefore holds 9 TCP resets coming back in addition to the 60 probe packets going out." WITH "Its third trial therefore includes 9 incoming TCP resets and 60 outgoing probe packets."
- REPLACE "On 13 December 2026 each one was run on a live Qubes OS 4.3.2 system with official packages" WITH "On 13 December 2026 each ran on live Qubes OS 4.3.2 with official packages"
- REPLACE "A deny written this way is skipped without a message, which misleads the person who writes the rule." WITH "Silently skipping a deny written this way misleads the rule author."
- REPLACE "The same deny written with the name of the template refused it." WITH "The same deny using the template name refused it."
- REPLACE "The branch now has two commits, the fix and its tests, and the PR description links" WITH "The branch now has two commits, one for the fix and one for tests. The PR links"
- REPLACE "External HTTPS remotes were not contacted, because the throwaway qubes on this host had no internet access." WITH "The throwaway qubes had no internet access, so the test skipped external HTTPS remotes."
- REPLACE "The log starts with a block of 25 checks that pass before and after the fix." WITH "The log starts with 25 checks that pass before and after the fix."
- REPLACE "The full-screen captures of dom0 `:0` at the moment of the screenshot check are" WITH "The full-screen captures of dom0 `:0` during the screenshot check are"
- REPLACE "The child qube stands in for a qube that the management qube created." WITH "The child stands in for a qube created by the management qube."
- REPLACE "The live tests on bare-metal Qubes OS 4.3.2 are in two records." WITH "Two records cover the live tests on bare-metal Qubes OS 4.3.2."
- REPLACE "The 3 of the first version are legitimate calls that it denied:" WITH "The first version denied 3 legitimate calls:"
- REPLACE "The patch was withdrawn because it failed to make the OpenRC firewall services work as claimed:" WITH "The patch was withdrawn because the OpenRC firewall services still failed:"
- REPLACE "The test used a chain of three qubes, as in the" WITH "The test chained three qubes, as in the"
- REPLACE "The test dom0 was shared with other tests. They restarted `qubesd` several times, and once a `qubesd` restart left the LVM thin pool suspended" WITH "Other tests on the same dom0 restarted `qubesd` several times. One restart left the LVM thin pool suspended"
- REPLACE "One part of one of them is used: the firewall part of attempt 8, which finished before its git part failed." WITH "Only the firewall results from attempt 8 are used; that part finished before git failed."
- REPLACE "The real files from each tree were used unchanged, and their sha256 are at the top of `run.log`." WITH "Both trees supplied unmodified files. Their sha256 are at the top of `run.log`."
- REPLACE "The scripts are [`run-e2e.sh`](run-e2e.sh) for part A and [`run-bc.sh`](run-bc.sh) for parts B and C." WITH "Part A uses [`run-e2e.sh`](run-e2e.sh), parts B and C [`run-bc.sh`](run-bc.sh)."
- REPLACE "The events were received by a subscriber on the socket of qubesd, not by `qvm-start-daemon`." WITH "A subscriber on the qubesd socket received the events, not `qvm-start-daemon`."
- REPLACE "The end of `e2e-A.log` shows qubesd being restarted by another test on the same host while the test qube was removed. Part A had finished by then." WITH "The end of `e2e-A.log` shows another test on the same host restarting qubesd during qube removal, after part A finished."
- REPLACE "With the patch, `1be6093`, the vault opens the rofi prompt, Return copies the password into the clipboard of the focused app qube, and `qubes-keepass.py` clears it again after the configured timeout." WITH "With patch `1be6093`, the vault opens the rofi prompt. Return copies the password to the focused app qube's clipboard, and `qubes-keepass.py` clears it after the configured timeout."
- REPLACE "The patch leaves that wait unchanged. Started from a keyboard shortcut, the script runs in the background." WITH "The wait is unchanged. A keyboard shortcut runs the script in the background."
- REPLACE "The idle and screen-lock auto-lock of KeePassXC was turned off, so the database stayed open during the run." WITH "KeePassXC auto-lock on idle and screen lock was disabled so the database stayed open during the run."
- REPLACE "Other sessions used the machine at the same time, so their notifications can appear." WITH "Notifications from concurrent sessions may appear."
- REPLACE "The revision changed one result on this page: a folder path that isn't printable ASCII, such as `CLÉ` below, now ends the export with an error." WITH "One result changed in the revision: a folder path outside printable ASCII, such as `CLÉ`, now ends the export with an error."
- REPLACE "These are unit tests with a stub qube, run outside SecureDrop Workstation." WITH "The unit tests ran outside SecureDrop Workstation with a stub qube."
- REPLACE "The three tests that fail on both trees are" WITH "The three failures on both trees are"
- REPLACE "The same inputs went through three checks:" WITH "Three checks used the same inputs:"
- REPLACE "In D the forged file is covered only by the SHA-256 of the attacker, and in E it is not read at all." WITH "In D only the attacker's SHA-256 covers the forged file. In E it is never read."
- REPLACE "All eight builds, stock and patched for four targets, used the same configure flags:" WITH "All eight builds (stock and patched for four targets) shared these configure flags:"
- REPLACE "Bootable ISOs were built with the `grub-mkrescue` of each build:" WITH "Each build's `grub-mkrescue` produced a bootable ISO:"
- REPLACE "A successful live PCI detach could not be shown live:" WITH "A successful live PCI detach could not be shown:"
- REPLACE "The crash is not deterministic in the live daemon, but the "in use" failure was: it came in every stock cycle" WITH "The live daemon crashed intermittently, but the "in use" failure occurred in every stock cycle"
- REPLACE "This page covers two unrelated, low-impact bugs in libvirt. Both are still present on libvirt `master`" WITH "Two unrelated, low-impact libvirt bugs remain on `master`"
- REPLACE "The impact is wrong statistics only." WITH "Only the statistics are wrong."
- REPLACE "Three of the bugs are memory-safety errors in the `usbip-host` server driver, and KASAN catches all three." WITH "KASAN catches all three memory-safety errors in the `usbip-host` server driver."
- REPLACE "The tests run on two x86_64 KVM guests, each with 2 vCPUs and 1024 MiB of RAM, connected over `virtio-net`." WITH "Two x86_64 KVM guests run the tests over `virtio-net`, each with 2 vCPUs and 1024 MiB of RAM."
- REPLACE "The config is byte-identical to [the one of the v1 proof]" WITH "The config is byte-identical to [the v1 config]"
- REPLACE "There is also an explicit run-list driver, and table scripts for two builds." WITH "It also has an explicit run-list driver and table scripts for two builds."
- REPLACE "The table calls this "fresh attach"." WITH "The table labels this "fresh attach"."
- REPLACE "The compiler of the template, gcc 16.2, differs from the one that built the VM kernel, gcc 14.3." WITH "The template uses gcc 16.2; the VM kernel was built with gcc 14.3."
- REPLACE "A first pass of the matrix (`matrix-pass1.out`) had one failed normal audio run." WITH "One normal audio run failed in the first pass (`matrix-pass1.out`)."
- REPLACE "A block backend in one Xen guest can crash the kernel of the guest that uses its disk, through two xen-blkfront bugs." WITH "Two xen-blkfront bugs let a Xen backend guest crash the kernel of the guest using its disk."

### Reader

1. This updates 26 proof pages for Qubes OS and related projects. It explains what each test established, which revision it covered, and where to find the results for later revisions. Several pages also record fixes that failed testing or were withdrawn.

2. A maintainer following an older proof link can mistake a result for evidence about the current branch. For example, the first SecureDrop fix accepted a USB drive labelled `CLÉ`, but the revised fix rejects it. Readers can also mistake a harness result for a live Qubes test or an upstream bug for one affecting the shipped packages.

3. The change identifies the tested revisions, links to subsequent tests, and puts the observed results and limitations alongside the setup and logs. It distinguishes confirmed security problems from other bugs and records which fixes went upstream. It changes documentation only.

4. Keeping the original results and linking to newer ones lets readers check what was known when a patch was submitted without losing the evidence behind earlier reports.

5. I would check that the links to revised branches lead to the right test records and that the tables match the logs. Three things stood out:

   - The Whonix `replace-ips` page reports nine cases but lists eight result rows before the summary. Are the two file descriptor checks counted separately?
   - The Alpine page cites build results but says the build logs weren't published. Can those logs be recovered?
   - The Xen block page calls `6.18.64-1.qubes.fc41` the kernel Qubes ships “today.” Is that a statement about 12 December or 18 December?

6. I would have skipped these sentences, particularly where they recur across pages:

   - “The results match the table above.”
   - “Nothing here depends on timing or memory accounting.”
   - “Nothing here depends on timing or memory.”
   - “Only host names, addresses and instance IDs would be replaced for publication.”
   - “No claim in the mailed series was contradicted.”
   - “This checks that ordinary USB/IP use still works with the patches applied.”
   - “The throwaway qubes, template and policy file were removed afterwards.”

7. No section titled “Testing and verification” appears in the supplied text. The proof pages already show the results directly. I would open the linked revision records where the behavior changed, especially SecureDrop and USB/IP.
