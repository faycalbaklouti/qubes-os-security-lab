### Qubes OS release

Qubes OS 4.3. The patches apply to qubes-core-qrexec at e0e9458 and to qubes-builderv2 at 2dfa6e1.

### Brief summary

A few qrexec and builder tools fail in small ways that can deny a valid call, lose policy options or record the wrong SRPM checksum. This bundle has two patch series, with the tests in their own commits. It stays in the tracker and is not sent upstream.

### Steps to reproduce

1. Check out qubes-core-qrexec, qubes-builderv2 and qubes-core-vchan-socket into one directory.
2. Run `QUBES_REPOS_DIR=/path/to/that/directory ./verify.sh`.

The script applies the patches to clean checkouts. It runs every new test on the base tree plus the tests, where it must fail, and on the patched tree, where it must pass. It also builds libqrexec with `-Werror` and the sanitizers, and runs two C harnesses from `harnesses/` with LeakSanitizer on.

### Expected behavior

The last line of the output is `ALL CHECKS PASSED`. The output of the run in this bundle is in `verification.log`.

### Actual behavior

On the unpatched code, the new tests that cover a fix fail, and so do the two C checks. The table lists what each patch fixes.

| Repository | Patch subject | What was wrong |
|---|---|---|
| qubes-core-qrexec | policy: check the @dispvm template of allow and ask rules | An allow rule skipped the template check, and an ask rule with target=@dispvm crashed with KeyError. |
| qubes-core-qrexec | Fix assume-yes-for-ask with @dispvm, @adminvm and @default | Such calls were always denied. |
| qubes-core-qrexec | policy: print * and rule options in Rule.__str__ | A rule written back lost its wildcard service, autostart and notify. |
| qubes-core-qrexec | Finish the rollback of qrexec-legacy-convert | The rollback stopped at the first legacy file and left the new files behind. |
| qubes-core-qrexec | qrexec-policy-graph: accept a qube without a label | A dom0 with a null label crashed the tool. |
| qubes-core-qrexec | Abort qrexec-policy-restore on a bad include/ directory | The tool printed "aborting" but did not return. It fell through into the restore loop and failed on the missing parser.toposort function. |
| qubes-core-qrexec | policy: resolve the policy directory of PolicyAdmin | Get, Replace and Remove requests failed on a symlinked policy directory. |
| qubes-core-qrexec | Accept whitespace-only blank lines in service config | Such a line was rejected as unexpected whitespace. |
| qubes-core-qrexec | Reject unknown keys in service config | A misspelled key was ignored and the defaults were used. |
| qubes-core-qrexec | Do not free the user pointer in load_service_config | The function freed the address of the caller variable. |
| qubes-core-qrexec | Zero sun_path before connecting in qrexec-client-vm | A long socket path was read past its end. |
| qubes-builderv2 | Link the signed SRPM back into the build artifacts | The buildinfo recorded the unsigned SRPM, and the signed one was published. |
| qubes-builderv2 | Stop update-rpmbuildinfo before signing a partial buildinfo | A missing package file still produced a signed, truncated list. |
| qubes-builderv2 | cli: keep the chroots of configured distributions in cleanup | The cleanup of unused chroots removed all of them. |
| qubes-builderv2 | Do not run mock init twice in chroot_rpm | The second cage ran the init again. |
| qubes-builderv2 | Use the configured pbuilder mirror for every distribution | A configured Ubuntu mirror was ignored. |
| qubes-builderv2 | windows: fail when scp fails | A failed scp was ignored. |
| qubes-builderv2 | windows: stop at the first failing command | Later commands ran after a failure. |
| qubes-builderv2 | windows: receive a copied file into its parent directory | A copied file turned into a directory. |

### Additional information

The patches are in `patches/`, and `trees.json` lists the commit and tree of every patch. The three C harness files are in `harnesses/`.

What the checks do not cover:

- The PowerShell script for copying files into a Windows qube was not run, because no Windows qube was available.
- The qrexec socket tests, the daemon policy tests and the builder pipeline tests were not run.
- The builder was not run against a real mock or pbuilder chroot, so only the generated commands are tested.

Related problems that are not fixed here:

- qrexec-legacy-convert still drops extra input rules, and moving them to the user file would put them before the generated ones.
- qrexec-policy-restore calls a toposort function that does not exist at module level.
- The builder cleanup of old template RPMs sorts the file names as text, so release 10 sorts before release 9.
- The build stage for Debian packages still replaces only the Debian mirror.
- libqrexec leaks the user string when a later option check fails.

Written with AI assistance: Claude Sonnet 5.5 wrote the patches and this text, and Gemini 4 Neon reviewed them, without hand checks.
