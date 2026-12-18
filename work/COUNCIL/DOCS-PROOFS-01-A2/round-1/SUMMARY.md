# Council DOCS-PROOFS-01-A2, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 66 cuts applied, 0 not found | - | - | 129 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 82 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOFS-01-A2/round-1/cut-docs.patch` (66 cuts applied, 0 not found in the text).

### Cuts

- DELETE "Xvfb was the host display, and `xdotool` sent the key events."
- DELETE "The same run found two more problems, described in sections 2 and 3."
- DELETE "Each try does four things:"
- REPLACE "Each case ran three times, and all three runs gave the same result:" WITH "Each case gave the same result in three runs:"
- DELETE "The test used this harmless host path."
- REPLACE "The inputs of the four tests:" WITH "Test inputs:"
- REPLACE "The `v0` logs come from quBSD at `7e92efc6`, the commit that the first report named." WITH "The `v0` logs cover the reported commit `7e92efc6`."
- DELETE "This record checks both versions live on FreeBSD 14.5."
- DELETE "Since `ac75170` the probe runs inside the jail."
- DELETE "The lead was real in the code: the old probe did a host-root `chroot` into a root that the jail controls."
- REPLACE "Upstream fixed it on 12 December 2026 with `jexec`, the way a maintainer would, before any report from the audit." WITH "Upstream fixed it before the audit reported it."
- DELETE "The live run shows that the fix keeps the classification the same."
- REPLACE "The head changes only two functions of `qubes_helper/core.py`, and the test called both directly in dom0 against a live qube. They are `detect_formulas()` and `build_safe_remote_tar_extract_script()`." WITH "The test called both changed functions directly in dom0: `detect_formulas()` and `build_safe_remote_tar_extract_script()` in `qubes_helper/core.py`."
- DELETE "What each check showed in detail:"
- DELETE "Boot order also changed as intended."
- REPLACE "The tar check of the PR refuses the whole archive when one entry is bad, so a single odd file blocks every config. That is fail-closed by design, but it is a behaviour change worth knowing." WITH "The PR deliberately rejects the whole archive if one entry is invalid, blocking every config in it."
- REPLACE "The packages were built as Debian packages from the base and from the head." WITH "Both revisions were built as Debian packages."
- DELETE "The installed script is `/usr/libexec/open-link-confirmation/open-link-confirmation`."
- REPLACE "All checks here are functional checks of argument handling and the GUI, and none depends on timing or memory." WITH "The argument and GUI checks don't depend on timing or memory."
- DELETE "With `a3`, the proxy option reached the Brave binary after a `--`."
- REPLACE "The two real actions that the test ran on the gateway worked with both builds." WITH "Both gateway actions worked with both builds."
- REPLACE "The `printf` in this block has a literal line break inside the quotes. The logs show the same command with `\n`." WITH "The quoted line break in `printf` appears as `\n` in the logs."
- DELETE "They show three things."
- REPLACE "The patch is only one way to fix it. It clamps the stored value to `consensus/valid-after` and never lowers an existing floor. It is here for discussion, not as a submission." WITH "This proposed patch clamps the stored value to `consensus/valid-after` without lowering an existing floor. It's for discussion only."
- REPLACE "So a symlink with a plain name that points into a directory whose path contains a newline passes, and the dialog would then list that one directory as two lines." WITH "A plainly named symlink to a directory with a newline in its path passes, so the dialog would show one directory on two lines."
- REPLACE "A small helper applies that rule, and it checks whether the PAM service is `su`." WITH "The helper checks whether the PAM service is `su`."
- REPLACE "Evidence tier: live on a real Whonix 18 qube, with the real `su` (util-linux 2.41.5), the real PAM stack and the real package before and after." WITH "The live Whonix 18 test used `su` (util-linux 2.41.5), PAM and both package builds."
- DELETE "The unbound variable is `BASH_REMATCH[3]`, and "
- REPLACE "It adds 27 lines and removes 29, all in `parse_options()` and `level_to_mount_options()`." WITH "It changes only `parse_options()` and `level_to_mount_options()` (+27, -29)."
- DELETE "With the head, `systemcheck --cli` ran as the user on the workstation and on the gateway."
- DELETE "A container is not a Whonix or Kicksecure VM."
- DELETE "The other three parts of `test_results.log` belong to other repositories."
- REPLACE "The Tor config helper of tor-control-panel wrote all five test configs and returned success, including four invalid or hostile ones. It did so even when its own checks had rejected a config, because it doesn't exit after a failed check." WITH "The Tor config helper didn't stop after failed checks. It wrote all five test configs and returned success, including for four invalid or hostile inputs."
- REPLACE "With the head of the pull request, the four bad configs were refused and the existing file stayed as it was, and a valid config was written without the false error." WITH "The PR head refused all four bad configs without changing the file and wrote the valid config without the false error."
- REPLACE "The test ran `leaprun tcp-write-torrc` with the five inputs of the table." WITH "The test ran `leaprun tcp-write-torrc` on five inputs."
- DELETE "The inputs and messages per case:"
- REPLACE "On the base, `unicode-show --` printed a false error even for plain ASCII. After a failed check, `tcp-write-torrc` didn't stop with `exit 1`. The two checks are `unicode-show` and `tcp-validate-torrc`. So all four bad inputs exited `0` and overwrote the file." WITH "On the base, `unicode-show --` misreported plain ASCII. `tcp-write-torrc` lacked `exit 1` after either `unicode-show` or `tcp-validate-torrc` failed."
- DELETE "With the head, `valid_clean` succeeded with `rc=0` and an empty stderr. Each refused case left the file at `# sentinel-before`."
- REPLACE "The call of `tcp-write-torrc` for the bridge config timed out after 20 seconds in the test script (`rc=1`). Afterwards the file held the bridge config." WITH "`tcp-write-torrc` timed out after 20 seconds (`rc=1`), but the file held the bridge config."
- DELETE "These are sandbox runs, not a Whonix-Gateway."
- REPLACE "The two patched versions gave the same results, so they share a column:" WITH "Both patches gave the same results:"
- DELETE "It opened each volume of the running qube once and cached what the qube wrote there."
- REPLACE "Only the key lists were checked. Whether one of the old keys can be used for anything was not tested." WITH "Only the key lists were checked, not whether the old keys still work."
- DELETE "With the stock package the untick had no effect."
- DELETE "So leaving the box ticked still accepts the USB keyboard."
- REPLACE "The stock and patched runs had the box unticked. The ticked run is the patched build with the box left ticked:" WITH "Both builds were tested with the box unticked, and the patched build also with it ticked:"
- REPLACE "The results of those four runs are summed up in" WITH "The four runs are summarized in"
- REPLACE "In every run both gave the same result, so they share a column:" WITH "Both gave the same result in every run:"
- REPLACE "the build log and the 4-run summary, for runs 1 to 4." WITH "the build log and summary of runs 1 to 4."
- REPLACE "The real package, stock and patched, ran in a throwaway Fedora 41 VM set up like a Qubes dom0 for AEM:" WITH "Both package builds ran in a throwaway Fedora 41 VM configured like a Qubes dom0 for AEM:"
- REPLACE "The real setup and install tools ran, `anti-evil-maid-tpm-setup` and `anti-evil-maid-install`. So did `anti-evil-maid-unseal`, the dracut module in the initramfs at boot." WITH "The test ran `anti-evil-maid-tpm-setup` and `anti-evil-maid-install`. At boot, the initramfs ran the dracut module `anti-evil-maid-unseal`."
- DELETE "This record tests the first head of the pull request, `bb057f93`."
- DELETE "What each step ran and printed:"
- REPLACE "Stock gave it slot 0 again, so both sticks had slot 0. The PR build gave it slot 1." WITH "Stock assigned slot 0 to both sticks. The PR build assigned the second stick slot 1."
- DELETE "Stock is described below."
- REPLACE "The VM booted without Xen or a DRTM launch, so the kernel is booted directly (no Xen, no tboot)." WITH "The VM booted the kernel directly, without Xen or a DRTM launch via tboot."
- DELETE "The PR doesn't change those parts."
- DELETE " (`<file>-untrusted -> ~/Documents`)"
- REPLACE "For the patched run, the patched scripts replaced the installed ones of the 1.2.19 package." WITH "The patched scripts replaced those installed by 1.2.19."
- REPLACE "The tested one-line fix, `shutil.move()` instead of `Path.rename()`, was built as an RPM and tested live on bare-metal Qubes OS 4.3.2." WITH "An RPM replacing `Path.rename()` with `shutil.move()` was tested on bare-metal Qubes OS 4.3.2."
- REPLACE "The client qube was recreated for each phase, so every phase starts with an empty home." WITH "Each phase used a fresh client qube with an empty home."
- REPLACE "When the PDF being converted sits next to a symlink with the name of its output, qvm-convert-pdf overwrites the file that the symlink points to with the converted PDF." WITH "If the output name is a symlink beside the input PDF, qvm-convert-pdf overwrites its target with the converted PDF."
- REPLACE "The test ran on Qubes OS 4.3.2 running nested under KVM, with a real disposable doing the conversion." WITH "A disposable converted the PDF on Qubes OS 4.3.2 nested under KVM."
- DELETE "The texts claim only the title."
- REPLACE "The command is `qvm-convert-pdf --password`, and it fails after the disposable has done the work." WITH "The failure comes after the disposable finishes converting the PDF."
- REPLACE "The client method `Job._reencrypt()` runs `qpdf --encrypt` to put the password back on the converted file. It is in `qubespdfconverter/client.py`." WITH "In `qubespdfconverter/client.py`, `Job._reencrypt()` restores the password with `qpdf --encrypt`."

### Reader

1. This rewrites 26 test records for Qubes OS, Kicksecure, Whonix and related projects. Each page explains what failed, what the tests showed, which version was tested and whether the fix that went upstream was the same one.

2. Maintainers and users reading an older test record can mistake a successful test of an earlier patch for evidence that the current or merged fix works. For example, the tested image converter patch also fixed filenames starting with a dash, but the merged change didn't include that fix.

3. The rewritten pages lead with the observed result, compare the original and patched behavior, link the logs and identify what wasn't tested. They also distinguish historical patches from later revisions and point to newer test records where available.

4. A reader can tell which conclusions the evidence supports without reconstructing the history of each pull request. The distinction between a container test, a live qube and a test on bare metal is particularly useful.

5. I'd check three things before merging:

   - The privleap page says, “A direct check of `parse_config_file` gives the same result on both revisions,” but the quoted output shows different results. Does this mean the unit check agrees with the live test on each revision?
   - The USB keyboard page says each screenshot was “checked by eye” and later says “nothing checked by hand.” Who inspected the screenshots?
   - Do the links to later test records resolve to the revisions they claim to cover? I'd check the image and PDF converter pages first, since both describe merged fixes that differ from the patches tested here.

6. I would have skipped these sentences on a first pass:

   - “The host display is `:0`.”
   - “The nests are `:11` and `:12`.”
   - “It wrote `/etc/devfs.rules` as well.”
   - “The files are copied unchanged from the working directory of the test run.”
   - “Lab host names, addresses and instance IDs would have been replaced, and these files contain none.”
   - “The packages were built as Debian packages from the base and from the head.”
   - “Each run held the dom0 lock file `/root/e2e/LOCK`, which keeps other tests from changing dom0 packages at the same time.”
   - “The throwaway qube was removed after the run.”
   - “The other parts of these logs belong to other checks made in the same lab.”

   I also skimmed the package hashes, boot identifiers, repeated file inventories and model credits.

7. There is no “Testing and verification” section to open in the supplied text. These pages are themselves the test records. I'd read the results and limitations first, then open the linked logs where a claim is ambiguous or the tested revision differs from the merged one.
