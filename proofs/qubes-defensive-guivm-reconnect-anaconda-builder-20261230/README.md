# Defensive patches for GUI, installer and builder bugs

This folder holds patches for four groups of bugs in the Qubes OS GUI, installer and build tools, with a test for each. Every test fails on the current upstream code and passes with the patches. Nothing here has been sent to the upstream projects.

None of the bugs lets an untrusted qube break out of its qube. They are reliability and hardening bugs, and the table says who has to do what to hit each one.

## What each patch does

| # | Component | What went wrong | Who hits it | Patches |
|---|---|---|---|---|
| 1 | `qubes-mgmt-salt-dom0-virtual-machines` at `e0836d5424d9` | Since GUI protocol 1.9 the GUI daemon asks policy for `qubes.ClipboardPaste+text` and `qubes.ClipboardPaste+image`. The rule that lets a GUI qube paste into the qubes it manages has no argument, so it never matched. The default rule answered instead. | A user of a GUI qube on the R4.4 `main` branch | `01a` |
| 2 | `qubes-gui-agent-linux` at `da90c4ff73e9` | After a restart of the GUI daemon the agent reconnected and replayed all windows, but exited when the connection had broken in the middle of a message. The replay sent newer windows first, so the daemon lost the transient-for hint of a dialog. Two smaller defects sat in the same code. | Any qube whose GUI daemon restarts while windows are open | `02a` to `02e` |
| 3a | `qubes-anaconda` at `388f85b243a9` | The installer copied its own boot options into the installed system, but joined repeated options. `modprobe.blacklist=nouveau modprobe.blacklist=amdgpu` became one option with two words, and only the last `rd.qubes.hide_pci` survived. | An administrator who boots the installer with repeated options | `03a` |
| 3b | `qubes-anaconda-addon` at `60965dbc265f` | On a root volume that is not in a thin pool, first boot looked for the volume group under the physical volume and raised an error or picked a wrong name. Device numbers above 255 were cut to eight bits. | A user who installed with plain LVM, or with a device minor number above 255 | `03b` |
| 4 | `qubes-builderv2` at `2dfa6e104f91` | `update-templates-cache` pruned only the last template of the list, because the prune step ran after the loop. | Anyone who builds an ISO with a templates cache | `04a`, `04b` |

### Patch 1: the clipboard rules

The Salt template writes the policy file of a GUI qube. It already allowed `policy.EvalGUI` for the three spellings of the question. The paste rule itself had only the no-argument spelling, which a daemon of the R4.3 branch still uses. The patch adds the `+text` and `+image` lines next to it. It does not use `*`, so any other argument still goes to the default rule.

For Ctrl+Shift+V the default rule's `ask` counts as `allow`, so the visible result today is the same. The difference is that the rule of the template now decides, and not the default. No change is needed in `qubes-gui-daemon`, because its default policy file already uses `*`.

The test renders the real template and asks the real `qrexec` policy parser the four questions that matter.

### Patch 2: the GUI agent reconnect

Five commits, each one thing:

- `02a` reads a new clipboard into its own buffer and replaces the old clipboard only when the read is complete. A read that a restart cuts short then leaves the old clipboard in place, and not uninitialized memory.
- `02b` jumps back to the main loop after a successful reconnect, and does not exit. The message that was cut short is lost, so returning to the caller would finish it on the new connection. The variables that the main function uses across the jump are static. The jump point is saved before the first poll, and a jump goes straight to the code that handles buffered X events.
- `02c` replays the windows oldest first. New windows are put at the front of the list, so the old loop sent a dialog before its parent.
- `02d` stops the reconnect code from using a vchan that could not be created. It exits with a message, as the first connection does.
- `02e` stops the status file code from closing its file descriptor twice.

Known cost of `02b`: when the jump interrupts a window dump or an image transfer, the buffer of that message is not freed. This happens once per interrupted message, so the number of GUI daemon restarts bounds it. Several failed reconnects in a row still nest inside the reconnect callback, as they did before. A disconnect during the very first handshake still ends the agent.

The test builds the real `vmside.c` and `txrx-vchan.c` with AddressSanitizer and UndefinedBehaviorSanitizer. Only `libvchan` and the few Xlib calls of the replay are stand-ins.

### Patch 3a: repeated boot options

The repository is a queue of patches on top of Anaconda 41.35, so the fix is a new patch file, `0050`, with its `Patch0050` line in the spec file. The number leaves `0048` and `0049` to the open pull requests QubesOS/qubes-anaconda#43 and QubesOS/qubes-anaconda#44, which change other files. The spec line sits next to theirs, so whichever is merged last needs a trivial rebase of that line.

The patch writes one option for each value of the options that Anaconda joins with spaces, and it adds `rd.qubes.hide_pci` to that list. Quote handling and the `skip_grub` parsing from the same report are not part of this patch.

The test takes the method that copies the boot options out of the patched `base.py` and runs it with the real argument parser of the same tree. It does not start Anaconda.

### Patch 3b: the volume group of a plain LVM root

For a root volume in a thin pool, the table of the root volume names the pool. For a plain root volume it names the physical volume. The patch reads the name of the root volume itself in that case, which carries the volume group, and treats a name ending in `-tpool` as a pool only for a thin root. It also takes the device numbers with `os.major()` and `os.minor()`. The radio button state of the setup screen from the same report is not part of this patch.

### Patch 4: the templates cache

`04a` moves the prune step into the loop. It reports a template without a file by name, and does not hand the pattern to `mv`. It also separates the file names with NUL bytes. `04b` adds three tests to `tests/test_scripts.py`, which CI already runs.

## Test results

Each test runs against the original code and against the patched code.

| # | Test | Before | After |
|---|---|---|---|
| 1 | `test_template_gui_clipboard_policy.py` | 2 of 4 checks failed | all 4 passed |
| 2 | `test_gui_agent_reconnect.c` | 6 of 6 checks failed | all 6 passed |
| 3a | `test_preserve_boot_args.py` | 2 of 4 checks failed | all 4 passed |
| 3b | `test_get_default_tpool.py` | 5 of 6 checks failed | all 6 passed |
| 4 | three new tests in `tests/test_scripts.py` | 3 failed | 3 passed |

The decisive lines, all from `verification.log`:

```
$ test_template_gui_clipboard_policy.py on the original template
[FAIL] qubes.ClipboardPaste+text sys-gui -> work: AskResolution by 90-default-gui-daemon.policy

$ test_gui_agent_reconnect.c on the original agent
[FAIL] agent keeps running after the gui-daemon reconnects: exit status 1, wanted 0
[FAIL] replay sends a parent window before its dialog: exit status 3, wanted 0
[FAIL] agent exits with an error when the vchan cannot be recreated: dereferenced a NULL vchan

$ test_preserve_boot_args.py on Anaconda 41.35 with the original patch queue
[FAIL] two blacklisted modules stay two options: ['modprobe.blacklist=nouveau amdgpu']
[FAIL] two hidden PCI devices stay two options: ['rd.qubes.hide_pci=00:1f.0']

$ test_get_default_tpool.py on the original addon
[FAIL] plain LVM root on a partition: FileNotFoundError: /sys/dev/block/259:3/dm/name

$ new tests in tests/test_scripts.py on the original script
FAILED tests/test_scripts.py::test_update_templates_cache_prunes_every_template
```

After the patches the same commands pass. `verify.sh` also applies each agent commit alone, to show that each one turns its own check green. It builds the patched agent at `-O2` with the warnings of the Makefile as errors. It runs the existing Anaconda tests of the argument parser on the patched queue and `shellcheck` on the script. It also checks that every patched tree equals the one in `trees.json`.

### What was not tested

- Nothing was run on a Qubes OS system. No GUI daemon was restarted, no installer was booted, no first boot ran on an LVM layout and no ISO was built.
- The agent test replaces `libvchan` and Xlib. The jump in `02a` was therefore tested with a mock vchan and not with a real Xen ring.
- The main loop of the agent was not run. The test calls the reconnect code and the read functions directly, so the order of the jump point and the first poll in `main` rests on a code review.
- Other message handlers of the agent were not checked for state that a jump leaves half written. The review found the clipboard one.
- The Anaconda test runs one method with the real argument parser. It does not write a GRUB configuration.
- The LVM test replaces `dmsetup`, sysfs and `lvs`. No real device mapper table was read.
- The builder script now needs the GNU options for NUL separated input in `sort` and `tail`. They were checked with the tools of the build host only, and not in the builder's container images.
- The commits are not signed.

A review by a model of another family (named below) covered the code, the tests and the checks, not a Qubes OS system. It asked for the agent reconnect to be changed in two rounds. The changes are in the patches, and the table below lists each review.

## Files

| File | Content |
|---|---|
| `01a-*` to `04b-*` | The fixes and the builder tests, as `git format-patch` output |
| `test_template_gui_clipboard_policy.py` | Test for patch 1 |
| `test_gui_agent_reconnect.c` | Test for patch 2 |
| `test_preserve_boot_args.py`, `run-kernel-tests.py` | Test for patch 3a, and a runner for the existing Anaconda tests |
| `test_get_default_tpool.py` | Test for patch 3b |
| `verify.sh` | Clones the sources, applies the patches and runs every check |
| `trees.json` | Base commit and tree, and the commit and tree of every patch |
| `verification.log` | Output of `verify.sh` |
| `style-check.log` | Output of the commit message, tree and page checks |

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Reading the findings, writing the patches and tests, running the checks, writing this page | Claude Sonnet 5.5 |
| First review of all nine commits, which asked for a safer reconnect, a guard on thin pools and a stricter builder test | GPT-6.3 Astra (`openai/gpt-6.3-astra`) |
| Changes after the first review | Claude Sonnet 5.5 |
| Second and third review of the changed agent and storage commits | GPT-6.3 Astra (`openai/gpt-6.3-astra`) |
| Changes after the second review (jump point before the first poll, old clipboard kept) | Claude Sonnet 5.5 |
| Independent cross-family review of all patches, tests, checks and this page | Gemini 4 Carbon (`ai-gateway/gemini/gemini-4-carbon`) |
| Fix for the one finding in that review (this page only) | Claude Sonnet 5.5 |

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote the patches, tests, check scripts and page, GPT-6.3 Astra and Gemini 4 Carbon reviewed them, and nothing was checked on Qubes OS or by hand.
