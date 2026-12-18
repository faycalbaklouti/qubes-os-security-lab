# Corrections made after council round 3 of DOCS-PROOFS-09-A2

Round 3 of DOCS-PROOFS-09-A2 was clean. Its reader asked three questions that showed three imprecise statements, and these four one-clause corrections answer them. Each item gives the page, the old sentence, the reason, and the paragraph as it now reads on the page.

## 1. QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube

Old: With the PR's current version, an existing qube with that name makes the run fail for its target instead.

Why: The reader of round 3 asked whether "that name" meant the random name; it means the unsuffixed `disp-mgmt-<target>` that the current PR keeps.

Now:

If that prints a name and no qubesctl run is in progress, look at the qube and remove it before the next qubesctl run (`qvm-remove <name>`). With the fix tested here, a qubesctl run creates `disp-mgmt-<first 12 characters of the target>-<8 hex digits>` and removes it when the run ends. `journalctl -u qubesd | grep disp-mgmt` shows the names it used. With the PR's current version, an existing `disp-mgmt-<target>` qube makes the run fail for its target instead.

## 2. Rudd-O__qubes-pass__passread-exit-status

Old: On `master`, `qvm-pass show ENTRY` exits 0.

Why: The fix is merged, so `master` no longer behaves this way; the sentence now names the tested base commit.

Now:

When the vault qube can't decrypt a password entry, the client command that reads it still reports success, with empty output. Before the fix, on `master` at `528bff5`, `qvm-pass show ENTRY` exits 0. With the one-line patch, `ruddo.PassRead` exits with the non-zero status of `pass` (`exit=2`). Valid entries, missing entries (`exit=8`), listing and inserting behave as before. This ran on bare-metal Qubes OS 4.3.2 on 12 December 2026, and the logs are [logs/test-stock.log](logs/test-stock.log) and [logs/test-patched.log](logs/test-patched.log).

## 3. Rudd-O__qubes-shared-folders__symlink-escape

Old: With `master`, a client with an "always allow" grant ...

Why: The fix is merged; the sentence now names the tested base commit.

Now:

A client qube allowed to mount one folder of a server qube could follow a symlink inside it to read and write files outside it. With `master` at `0a2fd607`, before the fix, a client with an "always allow" grant for `/home/user/shared` mounted `/home/user/shared/link/private`, where `link -> /home/user/outside`, without any prompt. It read `~/outside/private/key.txt` and wrote a file into that folder. The same worked after the client renamed the existing symlink over a shared directory. With the patched `ruddo.ConnectToFolder`, both requests were refused. Normal mounts, reads, writes and remounts worked with both. This ran on bare-metal Qubes OS 4.3.2 on 12 December 2026, from 11:19 to 11:33 UTC, and the logs are in [logs/](logs/).

## 4. QubesOS__qubes-video-companion__49

Old: Written with AI assistance: AI models found the bug, wrote the fix, the test and this page, and ran every test on Qubes OS 4.3.2, with nothing checked by hand.

Why: The lint ran in a container, not on Qubes OS (the page's own CI paragraph), so "every test on Qubes OS 4.3.2" claimed too much.

Now:

Written with AI assistance: AI models found the bug, wrote the fix, the test and this page, and ran the listing cases and the test on Qubes OS 4.3.2 and the lint in a container, with nothing checked by hand.
