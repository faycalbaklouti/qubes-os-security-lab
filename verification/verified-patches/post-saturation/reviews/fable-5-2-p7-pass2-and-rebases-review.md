> **Published copy.** Refreshed on 8 December 2026 to include Rounds 1–8 (Rounds 7–8 summarize the 8 December upstream-rebase review published in full as [`fable-5-2-dec08-rebases-review.md`](fable-5-2-dec08-rebases-review.md); the copy of 7 December was taken from the round-3 version of the file). Source: the lab run directory `verify-fable-p7/review.md` (SHA-256 `9301d8c5f78837bb7281d1227d36ee7b08f446d4ed73ad25fde240bcbc913638`). Only these changes were made: public lab IP addresses and cloud instance IDs were replaced by placeholders, and links to files outside this repository were turned into plain text or re-pointed to the same file in this repository. Paths under `/srv/qubes-lab/` name lab directories that are not published.

# Independent code review of 23 patch files (14 Pass-2 files, 9 refreshed saturation files)

> **Update, 7 December 2026:** five later parts follow the round-1 review at the end of this file: the "Round-2 Re-Verification Addendum", the
> "Round-3 Final Signoff", the "Round-4 Lint Re-Verification Addendum", and two parts on stack files outside the 23: the "Round-5 Addendum"
> (`qubes-core-admin-linux-s5b-main.patch`: rebase correct; NEEDS-CHANGE, text only) and the "Round-6 Final Addendum" (that file and its
> `release4.3` twin with the text corrected: both PASS). The current status of all 23 files is in the round-4 part, section R4.9 (23 PASS,
> 0 NEEDS-CHANGE; nothing is promoted yet). The text between here and the round-2 addendum is the round-1 review, unchanged.

- **Reviewer: anthropic/claude-fable-5-2** (role name in this project: `Fable-QA-P7-Pass2`)
- Date: 6 December 2026. Work ran from 5 December 23:36 UTC to 6 December 03:50 UTC.
- Kind of review: defensive code-correctness review (quality assurance). The aim is to find mistakes in
  these patch files before anyone relies on them.
- This is the result of one reviewer. It does not stand in for the separate Gemini review that the
  project rules ask for.
- Files reviewed: the 14 patch files in
  `/srv/qubes-lab/tracker/patches/verified/post-saturation/pass2-unified/`, and the 9 patch files
  under `/srv/qubes-lab/tracker/patches/verified/saturation/` that were refreshed on 5 December
  2026. Their state is that of tracker commit `d43756b`; the tracker is now at `2bc39bd2ed` with the
  same patch files. The first 12 characters of each file's SHA-256 are in
  `logs/60-final-file-inventory.log`.

**Nothing in this review ran on a live Qubes OS system.** No dom0 was contacted. Every result below
comes from builds, test programs and models on the lab build machine. Section 8 says which is which.
No security impact is demonstrated by anything in this document.

One unintended side effect of this review on the lab's git mirrors (file times only, no content) is
reported in section 9.

## 1. Verdicts

All 23 files apply with `git am --whitespace=error` on their intended base (for file 22 that base
includes one earlier patch file, see section 5). Every one of the 69 commits has the
`Co-authored-by: sisyphus-dev-ai` line. No file has Windows line endings or anything that looks like
a secret. All five `SHA256SUMS` files match (`logs/60-final-file-inventory.log`).

**18 files: PASS. 5 files: NEEDS-CHANGE.** Of the five, one has a code defect (it does not compile).
The other four have correct code but wrong text, wrong commit history or a wrong author line.

### 14 files in `post-saturation/pass2-unified/`

| # | File | Verdict | Main reason |
|---|---|---|---|
| 1 | `qubes-core-admin-main.patch` | **PASS** (with notes) | 10 new tests fail without the change and pass with it (run with pytest); nothing else changes in the test suite. |
| 2 | `qubes-core-admin-r43.patch` | **PASS** (with notes) | Same, and every `enforce` call has one argument, as `release4.3` needs. |
| 3 | `qubes-core-agent-linux-main.patch` | **PASS** (with notes) | C tests: 23 failures without the change, 0 with it. Python tests: 10 fail without, 41 pass with. |
| 4 | `qubes-core-agent-linux-r43.patch` | **PASS** (with notes) | Same results on `release4.3`. |
| 5 | `qubes-core-admin-linux-main.patch` | **PASS** | 2 new tests fail without the change, pass with it; test suite 41 to 43 passed. |
| 6 | `qubes-core-admin-linux-r43.patch` | **PASS** (with a note) | 1 new test fails without, passes with; test suite 24 to 25 passed. |
| 7 | `qubes-core-admin-addon-whonix-main.patch` | **PASS** (with notes) | 10 of 10 tests pass with the real qubes package; every commit passes tests and lint on its own. |
| 8 | `qubes-core-admin-addon-whonix-r43.patch` | **NEEDS-CHANGE** (commit history and text; final code is fine) | Commits 1 to 3 fail the project's lint job, commit 2 fails a test, one commit message describes code that is not on this branch. |
| 9 | `qubes-core-libvirt-main.patch` | **PASS** (with a note) | Real libvirt 12.8.0 builds with 0 warnings; a double free and two wrong outputs are gone. |
| 10 | `qubes-core-libvirt-r43.patch` | **NEEDS-CHANGE** (code) | Real libvirt 10.5.0 does not compile with it: `'attrBuf' undeclared`. |
| 11 | `qubes-mgmt-salt-dom0-update.patch` | **PASS** | 7 of 7 tests on both branches; 3 of the 7 fail without the change. |
| 12 | `qubes-app-linux-gpg-sign-main.patch` | **PASS** (with a note) | `make check` passes with gcc and clang; without the change lower-case fingerprints are accepted. |
| 13 | `qubes-core-qubesdb-pass2-main.patch` | **PASS** (with notes) | 10 of 10 tests pass; 3 of 10 without the change. |
| 14 | `qubes-core-qubesdb-pass2-r43.patch` | **PASS** (with a note) | 5 of 5 tests pass; 2 of 5 without the change. Same code as the first two `main` commits. |

### 9 files in `saturation/` that were refreshed on 5 December

| # | File | Verdict | Main reason |
|---|---|---|---|
| 15 | `s2-qemu-stubdom/01b-qubes-gui-agent-xen-hvm-stubdom-main.patch` | **NEEDS-CHANGE** (text only; code compiles and reads correct) | The subject of commit 1/2 names two things the commit does not do. Two notes on behaviour. |
| 16 | `s2-qemu-stubdom/02-qubes-vmm-xen-stubdom-linux-s2.patch` | **NEEDS-CHANGE** (text only; code builds and its tests pass) | A code comment and a commit message say empty arguments are kept; the code drops them. Several notes, one of them important (PCI passthrough). |
| 17 | `s4-dom0-wm-gui/qubes-desktop-linux-manager-main.patch` | **NEEDS-CHANGE** (author line only; code is fine) | Commit 2/2 is authored `Qubes Security Audit <audit@qubes-os.local>`, which is not a real identity. |
| 18 | `s6-ipc-unpacker-usb-auth/qubes-app-linux-split-gpg-main.patch` | **PASS** (with notes) | 14 tests pass; 10 of them fail on upstream code. |
| 19 | `s6-ipc-unpacker-usb-auth/qubes-app-linux-split-gpg2-main.patch` | **PASS** | `mypy --strict` reports no issues at both commits; tests 26 to 33 passed. |
| 20 | `s6-ipc-unpacker-usb-auth/qubes-app-linux-usb-proxy-main.patch` | **PASS** (with notes) | Tests 12 to 18 passed; 5 of the 6 new tests fail on upstream code. |
| 21 | `s8-whonix-kicksecure/anon-gw-anonymizer-config.patch` | **PASS** (with notes) | Private key files stay at mode 600; public files keep the mode upstream gives them. |
| 22 | `s8-whonix-kicksecure/qubes-whonix.patch` | **PASS** (with notes) | A symbolic link or a named pipe in the user's home no longer redirects or blocks the root script. |
| 23 | `s8-whonix-kicksecure/whonix-firewall.patch` | **PASS** (with notes) | The repository's own test suite passes (95 of 95); three reviewer checks confirm the three changes. |

## 2. What the two words mean here

**NEEDS-CHANGE** is given when the file, as published, has at least one of these:

1. code that does not build, or does not do what the file says;
2. a statement that is factually wrong (in a commit message, a code comment or an author line);
3. a commit that fails the upstream project's own checks when taken on its own, although the last
   commit of the file passes.

The kind is written next to the verdict, so that a wrong sentence is not mistaken for wrong code.

**PASS** means none of the three was found. "With notes" means there are smaller observations a
maintainer may want to know. They are listed in section 5. A README is not part of a patch file, so a
wrong README sentence does not change a verdict. Those are in section 6.

## 3. The five files that need a change

### 3.1 `qubes-core-libvirt-r43.patch` (code)

**What is wrong.** With this file, libvirt 10.5.0 (the version on `release4.3`) does not compile:

```
src/conf/domain_conf.c:26241:36: error: 'attrBuf' undeclared (first use in this function)
```

The file changes Qubes patch 0009 so that it writes two attributes into a buffer called `attrBuf`.
That buffer exists in libvirt 12.8.0 (`main`). It does not exist in the same function in 10.5.0.

**How it was seen.** The real libvirt 10.5.0 source (release signature checked), all 19 Qubes patches
applied with `git am`, built with `-Dwerror=true` (`logs/35-libvirt-r43-real-build-and-tests.log`,
part 1). Without the file the same object compiles.

**Why the file's own test did not catch it.** The test passes (21 of 21) because its test program
defines `attrBuf` itself.

**The change is not needed on this branch.** On 10.5.0 the output was already correct before the
file: `<graphics type='qubes' domain='sys-gui' log_level='2'/>` (same log, "PRE" block).

**Smallest fix.** Remove the `attrBuf` change to patch 0009 from this file. With only that part left
out, the tree compiles with `-Dwerror=true` and 0 warnings, and the other fix in the file (patch 0003)
works: the double free that the sanitizer reports before is gone, and an unknown emulator type is
refused instead of being written back as `(null)` (same log, parts 2 and 3). Then test against the
real 10.5.0 source, not only the test program.

### 3.2 `qubes-core-admin-addon-whonix-r43.patch` (commit history and text)

The last commit of the file gives a correct tree: 9 of 9 tests pass, the lint job gives 10.00/10.
The problems are in the steps (`logs/29-addon-whonix-per-commit.log`):

- Commits 1/4, 2/4 and 3/4 each fail the lint command that upstream's automatic checks run:
  `E1121: Too many positional arguments for function call`. Commit 4/4 fixes it.
- Commit 2/4 fails one of its own tests (`test_w8…`, `'str' object has no attribute 'features'`).
  It adds the same block of code twice. Commit 3/4 removes the copy.
- The message of commit 3/4 says a change is delayed "via `active_template`". That attribute does not
  exist on `release4.3`.

**Smallest fix.** Move the two repairs into the commits that introduce the problems, and correct the
message of 3/4. The `main` file (number 7) has neither problem: all four of its commits pass.

### 3.3 `01b-qubes-gui-agent-xen-hvm-stubdom-main.patch` (text only)

The refresh put a new first commit in front of the 4 December commit. The lines the old commit
changes are identical to before.

**What is wrong.** The subject of commit 1/2 is "gui-agent-qemu: bound xen_refs allocation and
validate domid". The commit does neither. It does three other things: it frees the `xen_refs` array
on two error paths, frees it when the image is destroyed, and reconnects to the configured GUI domain
instead of domain 0. No limit is added and no domain number is checked in this commit. Its message
body also refers to lab file names ("so 01b applies cleanly standalone"), which mean nothing upstream.

**Smallest fix.** Reword the subject and body. The embedded copy of the same change inside file 16
already has an accurate subject: "free surface->xen_refs on destroy/error and reconnect to
qubesgui_domid".

**The code itself.** `qubes-gui.c` with both commits compiles inside a configured QEMU 11.1.3 tree
with warnings treated as errors: 0 warnings (`logs/47-qemu-11.1.3-object-compile.log`). It was not
linked or run. Read line by line, the new length checks match what the GUI daemon really sends: the
daemon sets the length with `sizeof` of the same structures, and sends length 0 for the
acknowledgement message.

Two notes on behaviour:

- **A display size that worked before now stops QEMU.** Commit 2/2 refuses surfaces taller than 6144
  pixels or wider than 16384 (the limits of the GUI protocol). The emulated graphics card lets a
  guest choose up to 16000 x 12000. The allocation function now returns nothing for such a size, and
  its caller in QEMU (Qubes patch 0004, `ui/display-surface.c`) has `assert(data != NULL)`. Before
  the file, a size such as 64 x 12000 was allocated; with the file it is refused
  (`logs/57-gui-agent-01b-surface-size-model.log`; a model of the one function, QEMU was not run).
  Only the guest's own device model is affected, so a guest can only stop itself. No normal screen
  size is taller than 6144 pixels; a guest has to pick an unusual mode on purpose. The commit
  message does not mention this effect. Suggested: say so, or limit the size instead of returning
  nothing.
- The commit deletes an upstream comment that explains why relative mouse mode doubles the movement.
  The behaviour stays; only the explanation is lost.

See section 6.1 for how this file and file 16 affect each other.

### 3.4 `02-qubes-vmm-xen-stubdom-linux-s2.patch` (text only)

**What is wrong.** Commit 1/3 adds this comment to `rootfs/init`: "so that empty arguments and
arguments containing newlines are passed to qemu unchanged". Its message says the old code "dropped
empty arguments … shifting the qemu command line". The new code also drops empty arguments, on
purpose (`""|-qubes-audio:*|-qubes-net:*) continue`), and the test in the same commit expects exactly
that (`-append '' -x` becomes `[-append] [-x]`). So for empty arguments nothing changes. Only
arguments that contain a line break are now kept whole.

**Smallest fix.** Correct the comment and the message of 1/3.

**Strongly suggested as well.** Commit 2/3 has no description, only a subject. It is the commit with
the largest effect in the file (see "PCI config writes" below). It should say what changes for a
passed-through PCI device. Section 6.4 lists the other commits without a description.

**What was checked and is fine.**

- The 5 December change (three context lines of the embedded patch made empty) is harmless: both
  forms apply with `patch --fuzz=0` and with `git apply --check`, and give the same file
  (`logs/49-stubdom-gui-agent-patch-interplay.log`).
- Real QEMU 11.1.3 source (release signature checked): the whole Qubes patch queue applies with the
  file exactly as it does without it. The two results differ only in `hw/xen/xen_pt.c` and
  `ui/display-surface.c` (`logs/46-…`). Those files, and the GUI agent with the embedded patch,
  compile with warnings as errors: 0 warnings (`logs/47-…`). No full build, nothing linked.
- Tests that the file adds (`logs/48-stubdom-linux-tests-pre-post.log`): `make -C tests check` passes
  at each of the three commits (gcc), and with clang on the final tree. The three Python tests pass
  at commits 2/3 and 3/3 against the real QEMU source. Without the code changes, 8 of the 14 C
  checks fail and all three Python tests fail (first report:
  `shift exponent 32 is too large for 32-bit type 'int'`).
- The explicit `blocking = 0` is a real fix. Upstream `libxenvchan` gets its structure from `malloc`
  and never sets that field (checked in upstream Xen 4.22.0, and in the lab's Xen 4.19.6 tree before
  the lab's own later commit there).
- Commit 3/3 changes the proxy helper and adds no test. Three reviewer scenarios
  (`logs/59-stubdom-vchan-proxy-commit3-probe.log`, helper source with stand-in Xen libraries):

  | Scenario | Before commit 3/3 | With it |
  |---|---|---|
  | Data arrives after the reader of the helper's output went away | helper killed by `SIGPIPE` | helper returns normally |
  | Other side disconnects; input and output are one descriptor | descriptor closed twice | closed once |
  | Other side disconnects while output is pending and the local socket takes no more data | helper spins, 4.0 s of CPU in 4.0 s, until stopped | returns after 1.0 s, no CPU used |

**PCI config writes (the rewrite of Qubes patch 0005).** This is the part to look at most carefully.
A model built from the real function text (`logs/50-xen-pt-0005-reviewer-model.log`; no QEMU, no Xen,
no device) gives, for four writes by a guest:

| Guest write | Upstream QEMU, no Qubes patches | Qubes patch queue today | With this file |
|---|---|---|---|
| Command register set to 0 (host device has decoding on) | stored value 0x0000 | 0x0003 | 0x0000 |
| One byte written at the command register (second byte held "interrupt off") | second byte kept (0x0407) | second byte overwritten (0x0007) | kept (0x0407) |
| New address written to a 32-bit address register | stored, QEMU updates its mappings | stored, mapping update **not** triggered | stored, mapping update triggered |
| Power state "D3hot" written (emulated field) | stored (0x0003) | lost (0x0000) | stored (0x0003) |

So with the file, all four rows are the same as plain upstream QEMU. Today's patch queue differs in
every row (in the third row the difference is the missing mapping update, not the stored value).
Today's 0005 also shifts a 32-bit `1` left by 32 for 4-byte registers, which C leaves undefined. The
file removes that.

The consequence to weigh: the file changes what QEMU does when a guest writes to the configuration
of a passed-through device. Two examples: address-register writes now make QEMU update its mappings
at once, and switching off decoding in the command register is now stored. That is how plain QEMU
behaves, and the logic reads correct, but **it has only been exercised by models**: the two cases
in the file's own test and the four above. It should be tried with a real passed-through device
(for example a network card in an HVM `sys-net`) before anyone deploys it. This lab cannot do that.

Further notes:

- `tests/test-init-dm-argv.sh` fails on the old script for a reason unrelated to the defect: its
  stand-in for `xenstore-read` prints only the first key, and the old script reads all keys in one
  call. With a stand-in that prints all keys, the old script fails only the line-break case and
  passes the empty-argument case (same log 48, "reviewer variant").
- `tests/test_stubdom_tcb_fixes.py` is not run by `make -C tests check`. If the GUI agent submodule
  is not checked out and `GUI_AGENT_DIR` is not set, it clones the submodule from GitHub.
- After a disconnect, output that the local socket does not accept within one second is dropped.
  Before, the helper kept trying (and used a full CPU while doing so).

### 3.5 `qubes-desktop-linux-manager-main.patch` (author line only)

**What is wrong.** Commit 2/2 has this author line:

```
From: Qubes Security Audit <audit@qubes-os.local>
```

`qubes-os.local` is not a real mail domain, and the name reads like an official body of the Qubes
project. Anyone who applies the file with `git am` gets a commit under that name. All other commits
in the 23 files are authored by the two GitHub accounts this project uses
(`logs/60-final-file-inventory.log`).

**Smallest fix.** Re-author the commit and export the file again.

**The code is fine.**

- Upstream's test suite (Fedora 41 container, virtual display): 426 passed and 1 skipped without the
  file, 441 passed and 1 skipped with it, 0 failures both times. All 15 new tests fail on upstream
  code (`logs/51-desktop-linux-manager-tests.log`).
- Commit 2/2 adds no tests. Four reviewer tests for it fail on upstream and at commit 1/2, and pass
  with both commits: the updater list now sorts rows of one class by label, a `RemoteVM` row no
  longer raises `KeyError`, an error dialog shows text containing `<` and `&` instead of an empty
  label, and so does a port label (`logs/52-…`).
- Upstream's three lint checks (`logs/53-desktop-linux-manager-lint.log`): `black -l88` is clean on
  the 12 files the patch touches; `mypy` is clean; `pylint`, run with upstream's command and the
  same astroid workaround that upstream's job applies, gives 0 messages and 10.00/10 before and
  after.

## 4. The four checks that were asked for by name

**4.1 One-argument `self.enforce` on `release4.3` (file 2): correct.**
On `release4.3` the function is `enforce(predicate)`. On `main` it also takes a reason. The r43 file
adds two calls, both with one argument (`qubes/api/admin.py:1895`, `qubes/api/misc.py:115`). All 115
calls in the patched r43 tree have one argument (`logs/58-core-admin-enforce-arity.log`). At run time,
on the real `release4.3` code, a bad `qubes.NotifyUpdates` request is answered with the normal
refusal (`PermissionDenied`), not with a `TypeError` (`logs/07-core-admin-reviewer-probes.log`).

**4.2 Two-commit backport for `qubesdb` on `release4.3` (file 14): correct.**
The file has two commits. Their code changes are the same as commits 1/4 and 2/4 of the `main` file.
5 of 5 tests pass with gcc and clang. Without the change 2 of 5 pass: the three that fail are the
two for the empty-path `RM` request and the one for an `OK` reply that carries data
(`logs/38-qubesdb-regression-harness.log`). To be aware of: commits 3/4 and 4/4 of the `main` file
also apply cleanly on `release4.3` and are not in this file, so `release4.3` gets two of the four
fixes.

**4.3 `mypy --strict` for split-gpg2 (file 19): correct.**
`mypy --strict splitgpg2` says "Success: no issues found in 6 source files" at commit 1/2 and at the
end (5 files on plain upstream). `pylint` gives 10.00/10 at each step
(`logs/41-split-gpg2-mypy-pylint.log`). Tests: 26 passed before, 33 with the file, 1 skipped both
times. 5 of the 7 new tests fail without the code change (`logs/42-split-gpg2-tests.log`).

**4.4 Public key file mode for anon-gw-anonymizer-config (file 21): preserved.**
Run with the real `sudo`, `openssl` and `basez` in a Debian 13 container; Tor itself was not started
(`logs/40-anon-gw-anonymizer-config-key-modes.log`):

- Private files: mode 600 before and after.
- Public files: the same mode before and after the file. In this container that mode is 664, not
  644, because of the container's own login settings (`pam_umask` with `USERGROUPS_ENAB yes`). The
  staging run, on its own image, reported 644. What matters holds in both: the file no longer changes
  the mode of public files.
- A model of the 4 December version (with its extra `umask 0077`) gives 660 for the public files.
  That is the mistake the refresh removed.
- Running the script a second time over existing files keeps all modes.
- The key directories are now 700 (before: 755 and 775).

## 5. Notes on each file

Only what adds to section 1 is listed. "Before" means the same tree without the file.

### Files 1 and 2: `qubes-core-admin-{main,r43}.patch`

- Applied before or after the P6 file, the result is the identical tree (`logs/01-…`).
- Whole test suite on `main`: the same 120 tests fail with and without the file in this environment;
  passed goes from 729 to 739 (`logs/04-…`, `logs/05-…`).
- On r43, the one-process run of the whole suite lists three tests in `vm/mix/net.py` as failing
  only with the file. This is not a regression. In that run all tests of that module fail, with and
  without the file (24 and 27; the three extra are the new tests). The three new ones fail in
  upstream's leftover-object check, which runs after each test. Run module by module, the same
  module passes: 24 before, 27 with the file (`logs/05-core-admin-regress-per-module.log`). The new
  test file and `net.py` also give the same result in either order in one process
  (`logs/62-core-admin-new-tests-and-upstream-runner.log`).
- Note: **upstream's own test run would not run 7 of the 10 new tests.** They are in a new file,
  `qubes/tests/test_security_hardening.py`, written as plain pytest functions. Upstream runs
  `./run-tests`, which loads a fixed list of modules from `qubes/tests/__init__.py` through
  `unittest`. The patch does not add the new file to that list, and `unittest` does not collect
  plain functions anyway. The 3 new tests in `vm/mix/net.py` are in a listed module. This is from
  reading the code: upstream's runner could not be started in the test container, which has no
  libvirt (same log).
- `black -l80` is clean, and the file adds no `pylint` message (`logs/06-…`, `logs/22-…`).
- 12 reviewer tests: 8 fail before, all 12 pass with the file (`logs/07-…`).
- Note: setting `default_guivm` or `default_audiovm` to a name with a dot is still not refused up
  front. The setting changes first, then a plain `ValueError` comes out. What the file does repair:
  the saved configuration loads again afterwards. Before, it did not.
- Note: for the `net.fake-*` features, a value of more than 4300 digits, or the character `²`, ends
  in a plain `ValueError` instead of the intended error type. The digit `٣` is accepted.
- Note: the passphrase check now refuses every control character, TAB included. Before, only a line
  break was refused. So a backup passphrase that contains a TAB is refused now where it was passed
  on before (from reading the change; no backup was run).
- Note: commit 1/2 puts seven separate changes into one commit, and its message is a subject line
  only (see section 6.4).

### Files 3 and 4: `qubes-core-agent-linux-{main,r43}.patch`

- Applied before or after the P6 file, the result is the identical tree (`logs/11-…`).
- C tests with sanitizers, gcc 14 and clang 19: 0 failures. On the sources without the file: 23
  failures (20 in `tar2qfile`, 2 in `vm-file-editor`, 1 in `gui-fatal`) (`logs/12-…`, `logs/14-…`).
- Python tests: 41 pass in total (33 without network, 4 that need name resolution, 4 that need
  `rsvg-convert`). Without the code changes 10 of them fail (`logs/14-…`, `logs/17-…`, `logs/18-…`).
- Firewall, in a model with real `nft` and network namespaces, IPv4 only (`logs/16-…`). Before: once
  the firewall service stops, a port that the rules blocked answers (`CONNECTED … ok-9090`). With
  the file: no new connection gets through after the stop (0 packets arrive on the far side), a
  connection that was already open keeps working, and starting the service again restores the rules.
- Note: `vm-file-editor`. If `/tmp/mimeopen.log` already exists, belongs to root with mode 0644, and
  the editor runs as the normal user, the document is now not opened and an error dialog appears.
  Before, it opened (`logs/20-core-agent-vm-file-editor-real-binary.log`).
- Note: `tar2qfile`. An archive with extra data after its end marker, and an archive made only of
  zero blocks, now end with exit status 1 (before: 0) (`logs/13-…`). From reading the code, dom0
  looks at this status during a restore. No real restore was run.
- Note: the C tests are not run by the repository's `run-tests` script, and they use fixed file
  names under `/tmp`.

### Files 5 and 6: `qubes-core-admin-linux-{main,r43}.patch`

- `qfile-dom0-agent.c` compiles clean with gcc and clang with sanitizers; `bash -n` is clean
  (`logs/24-core-admin-linux-tests.log`).
- Note (r43 only): the progress reader now takes the last word of a line, so a line such as
  `progress 100` is accepted. That is wider than before.

### File 7: `qubes-core-admin-addon-whonix-main.patch`

- 9 of the 10 tests fail without the code changes (`logs/26-…`). Loaded into the real qubes package,
  4 reviewer tests fail before and all 10 pass with the file (`logs/28-…`). The policy file was
  evaluated with the real qrexec policy reader (`logs/27-…`).
- Note: the check runs when a Whonix-Workstation's own network qube changes, or when it starts. If a
  qube in the middle of the chain is re-pointed (say `sys-vpn` is moved from `sys-whonix` to
  `sys-firewall` while a workstation uses `sys-vpn`), nothing is checked until the workstation next
  starts.
- Note: when a workstation's network qube is not a gateway and no gateway can be found (no
  `whonix-default-gw` feature, no `sys-whonix`), its network qube is set to "none" without a log
  line (from reading `set_ws_netvm`). That fails closed, but the user gets no explanation.

### File 9: `qubes-core-libvirt-main.patch`

- Real libvirt 12.8.0 (release signature checked), 20 Qubes patches applied with `git am`, built with
  sanitizers and `-Dwerror=true`: 0 warnings (`logs/31-…`, `logs/32-…`).
- Before: one malformed input makes the sanitizer report a double free in `virDomainDefParseXML`; an
  unknown emulator type is accepted and written back as `type='(null)'`; the Qubes graphics
  attributes are written outside their element (`domain='sys-gui' log_level='2'<graphics type='qubes'/>`).
  With the file: no report, the unknown type is refused, the output is
  `<graphics type='qubes' domain='sys-gui' log_level='2'/>`, and an element without `domain` passes
  the schema (`logs/34-libvirt-main-reviewer-inputs.log`).
- Note: a small memory leak in Qubes patch 0003 remains (110 bytes in 11 allocations in one test
  program). It is the same before and after and does not come from this file.

### File 11: `qubes-mgmt-salt-dom0-update.patch`

- Run directly with a stand-in updater that exits with 7: the script exits 0 before and 7 with the
  file, under `sh` and `dash` (`logs/33-salt-dom0-update.log`).

### File 12: `qubes-app-linux-gpg-sign-main.patch`

- Note: this is a deliberate change of behaviour. A caller that passes a fingerprint in lower case
  is now refused with exit 16 (`logs/36-gpg-sign.log`).

### Files 13 and 14: `qubes-core-qubesdb-pass2-{main,r43}.patch`

- Note: the test `Makefile` makes two kinds of compiler warning non-fatal for one upstream source
  file (`-Wno-error=sign-compare -Wno-error=unused-parameter`). On the documented base this is not
  needed: with the exemption removed, everything builds with 0 warnings and all tests pass, gcc and
  clang. It only matters on today's upstream `main`, where that upstream file has such warnings
  (addendum in `logs/38-…`). The project rule is not to silence warnings, so removing the exemption
  is suggested.
- Note: the README describes two fixes for the `main` file. The file has four commits. The two it
  does not mention keep the old value when memory runs out, and refuse `WATCH`/`UNWATCH` requests
  that carry data.

### File 18: `qubes-app-linux-split-gpg-main.patch`

- Builds with upstream's own flags at each commit. `make -C src check` runs 5, 14 and 14 tests at
  commits 1, 2 and 3, all pass. All C files compile clean with sanitizers, gcc and clang
  (`logs/54-split-gpg-build-tests-probes.log`). The tests use the real GnuPG 2.4.5 with temporary
  key rings, and stand-in programs in place of qrexec.
- Commit 3/3 adds no tests. Three reviewer checks confirm three of its statements: an argument with
  a valid character above U+100000 is refused before and accepted with the file; the wrapper now
  handles `--auto-key-locate=local,wkd`, refuses other values and reports a missing value; a message
  with a negative descriptor number sent to the server made it exit with a status chosen by the
  sender (4, 43) and is now refused with an error.
- Note: two changes are visible to users, and both are stated in the commit messages.
  `--trusted-key` is refused (the wrapper turns it into `--always-trust`), and `--trust-model`
  accepts only `always`, `direct` and `auto`. Upstream allowed `--trusted-key` on purpose for one
  tool, so whether to take this is upstream's decision.
- Note: the integration tests in `tests/splitgpg/tests.py`, which the file edits, need running
  qubes. They were not run.
- Checked: `gpg-import-key` now passes `--` to `qrexec-client-vm`. That program reads its options
  with `getopt_long` on `main` and `release4.3`, so `--` is accepted.

### File 20: `qubes-app-linux-usb-proxy-main.patch`

- Unit tests in a Fedora 41 container against upstream qubes-core-admin: 12 pass on upstream, 18 at
  each commit of the file (`logs/55-usb-proxy-tests-probes.log`).
- Commit 2/2 adds no tests. Five reviewer tests for it fail at commit 1/2 and pass at 2/2: port
  `1-1` is no longer reported when only `1-10` exists; an interface list made only of separators
  gives "unknown"; the clean-up in `usb-export` now runs both database commands and removes its
  process-number file; a bus name that is a path is refused; a device name outside `/dev/bus/usb` is
  refused. Valid input still passes (addendum in the same log).
- Note: the commit message gives "port 1 matching port 10" as an example. With the kernel's
  four-digit port numbers (`0001`, `0010`) that cannot happen. The stricter match is harmless.
- Note: this file is byte-for-byte the same as
  `post-saturation/p5-ipc-userspace/qubes-app-linux-usb-proxy-main.patch`. The README says so. Apply
  one of them.

### File 21: `anon-gw-anonymizer-config.patch`

- Bad input is now refused with a clear message where it was accepted before: a client name with
  `../`, a port value that carries a second configuration line, ports 0 and 65536, version 2
  (`logs/40-…`).
- Note: `virtport=99999999999999999999` (20 digits) still passes the range check.
- Note: one new `shellcheck` message, SC2174: with `mkdir -p -m`, the mode applies only to the last
  directory.

### File 22: `qubes-whonix.patch`

- It applies only on top of `frontiers/qubes-whonix-main.patch`, not on plain upstream
  (`logs/43-saturation-refreshed-am.log`).
- Run as root in a Debian 13 container with a normal user account
  (`logs/45-qubes-whonix-replace-ips-probe.log`):

  | The user's file is … | Before | With the file |
  |---|---|---|
  | a normal file | updated; mode and owner kept | the same |
  | a symbolic link to a root-owned file | the root-owned file is rewritten | skipped with a message; untouched |
  | inside a directory that is a symbolic link | a root-owned file there is rewritten | skipped with a message; untouched |
  | a named pipe | the script blocks (stopped after 8 s) | returns at once |
  | in a home directory owned by root | rewritten | skipped |

  After every call the process is root again (effective user and group 0). No temporary file is left.
- The script was not run under systemd. So "blocks the boot" in the commit message was not tested;
  that the script itself blocks was.
- `mypy --strict` reports no issues before and after (`logs/61-qubes-whonix-replace-ips-static.log`).
- Note: the pipe case and the root-owned-home case are skipped without any message.
- Note: a failure on the user's file no longer stops the stored address from being updated when
  other files were updated in the same run. The user's file is then not tried again on the next run
  (from reading the code). The commit message says this is intended.
- Note: the file adds no test. With its default settings `pylint` gives 5 size and complexity
  messages for the script, 1 before.
- Note: the commit is authored by the `sisyphus-dev-ai` account, as are both commits of file 15 and
  commit 3/3 of file 16. That is a real account of this project, so it does not change a verdict.
  The other account authored 64 of the 69 commits in the 23 files.

### File 23: `whonix-firewall.patch`

- The repository's own test suite, Debian 13 container, nftables 1.1.3: 95 of 95 on upstream, 95 of
  95 with this file, 97 of 97 with the P6 file on top. The one assertion the file changes fails on
  upstream code (`logs/44-whonix-firewall-dry-run-tests.log`).
- Three reviewer checks, one per change (`logs/56-whonix-firewall-reviewer-probes.log`):
  - Gateway, `EXTERNAL_UDP_OPEN_PORTS` and `EXTERNAL_OPEN_ALL`: the two rules had no interface
    before (`input udp dport 1194 counter accept`, `input counter accept`). With the file both start
    with `iifname eth0`.
  - Workstation, an IPv6 address in `outgoing_allow_ip_list`: before, the generated rules fail
    `nft --check` with a syntax error. With the file they pass.
  - Workstation rules loaded into a real kernel, in the container's own network namespace, with a
    dummy interface in place of the uplink: before, 3 of 3 IPv6 UDP packets leave. With the file, 0
    leave. IPv4 UDP: 0 both times. IPv6 TCP is allowed both times, as intended.
- This last check shows what the rule set lets through. It does not show that a real
  Whonix-Workstation has an IPv6 route to anywhere. No Whonix qube and no Tor were involved.
- Note: on its own, this file lets a workstation send router advertisements and redirects (both are
  in the new accept rule). The P6 file narrows the list to router solicitation and neighbour
  messages. Apply both.
- Note: the file changes one existing assertion and adds no test for the gateway change or the IPv6
  list.

## 6. Things that concern more than one file

### 6.1 Files 15 and 16 make the same change in two places

Commit 1/2 of file 15 (GUI agent repository) and the embedded patch that file 16 adds to the
stubdomain repository are the same change: both give the same resulting file (`2d19e339b7`). File 16
applies its copy during the build with `patch --forward`. Today the stubdomain repository points at
GUI agent commit `766724f8`, and there the build step works. Once the stubdomain repository points at
a GUI agent commit that already contains file 15, the same step stops the build:

```
Reversed (or previously applied) patch detected!  Skipping patch.
4 out of 4 hunks ignored
```

with exit status 1 (`logs/49-stubdom-gui-agent-patch-interplay.log`). The failure is loud, not
silent. Each file is correct on its own. Suggested: say in the README that the embedded patch and its
`Makefile.stubdom` line must be removed in the same step that moves the submodule forward. Upstream is
also likely to ask that the change go to the GUI agent repository only.

### 6.2 Two bases have moved since the files were made

Checked on 5 December 23:37 UTC (`logs/00-upstream-freshness.log`). All other bases are unchanged.

- `qubes-core-admin` `main`: `afb194637f` to `99478535f5`. File 1 still applies there and its tests
  pass (34 passed, 1 skipped). The P6 file `qubes-core-admin-main.patch` no longer applies (its
  second commit, at `qubes/vm/qubesvm.py:1502`), so the stack the README describes cannot be built
  on today's upstream (`logs/10-core-admin-upstream-moved.log`).
- `qubes-core-qubesdb` `main`: `0e21ba3580` to `ec67cc96a3`. File 13 applies there on its own and
  its 10 tests pass. Its two documented prerequisites no longer apply: `11322` has been merged
  upstream as `671215b`, and the s6 file fails to apply (`logs/37-qubesdb-am.log`, `logs/38-…`).

### 6.3 README statements that do not match what was measured

- `pass2-unified/README.md` gives test counts without saying which tests were counted: "40 passed"
  for file 1 and "39 passed" for files 2, 3 and 4. Measured here: 34 passed and 1 skipped for the
  two test files that files 1 and 2 add or change (both branches), and 41 passed for the six test
  files of files 3 and 4. The numbers differ; the outcome (everything passes) is the same.
- For file 10 it gives "21/21 passed". That is true for the file's test program, but the real
  libvirt build fails (section 3.1).
- For file 8 it gives "`pylint` 0 warnings". That is true only for the last commit (section 3.2).
- `saturation/README.md` says the nine files were refreshed "for strict `origin/HEAD` `git am`". For
  file 22 this holds only on top of the frontier file.

### 6.4 Commit messages: ten without a description, eleven that start with "security"

Neither point changes a verdict. Both would come up if these files were sent upstream
(addendum in `logs/60-final-file-inventory.log`).

- Ten of the 69 commits have a subject line and nothing else: 1/2 of files 1 and 2; 1/2 and 2/2 of
  file 5; 2/2 of file 6; 4/4 of files 7 and 8; 2/2 of files 9 and 10; 2/3 of file 16. Two of them
  carry a lot: 1/2 of files 1 and 2 (seven separate changes) and 2/3 of file 16 (section 3.4).
- Eleven subjects start with the word "security" (files 1, 2, 5, 6, 7, 8 and 16). This project's
  own rule is to state only what was demonstrated, and no security impact was demonstrated for any
  of them here. For comparison: of the last 500 upstream subjects in `qubes-core-admin`, none starts
  with "security", and one uses the `type(scope):` form at all.

## 7. Seen along the way, outside the 23 files

- The stacked `qubes-core-admin` trees carry 15 (`main`) and 18 (`release4.3`) messages from
  upstream's `pylint` job. None comes from files 1 or 2. They come from `11317c`, `11318`, `11319`
  and the `s5b` file (`logs/22-core-admin-pylint-attribution.log`). `pylint` ends with an error
  status when it reports messages, so upstream's lint job would fail on these trees.
- One test from `11318` (`TC_10_DispVMFirewall::test_030…`) failed once on the tree without files 1
  and 2 and did not fail again. Not looked into further.
- Every one of the 22 patch files in `saturation/s4-dom0-wm-gui/` has at least one commit with the
  author line described in section 3.5. File 17 is one of them; the other 21 are outside this
  review.

## 8. What kind of evidence this is

Four kinds of observation are used. They are not interchangeable.

| Kind | What it is | Used for |
|---|---|---|
| Real build | Unchanged upstream source (signature checked where one exists) plus the Qubes patches, compiled with warnings as errors | libvirt 12.8.0 and 10.5.0 (the 10.5.0 sanitizer build needed `-Dwerror=false`, the warning check was a separate compile); QEMU 11.1.3 (the changed files only, not linked) |
| Real programs, stand-in surroundings | The project's real programs and tests, with stand-ins for Qubes services | all Python test suites; the C test programs that the patches add (agent, qubesdb, gpg-sign, stubdomain helper); split-gpg with real GnuPG; `replace-ips` and `anon-auth-autogen` in a Debian container; the firewall scripts with real `nft` |
| Model | The real function text compiled into a small program with stand-in types, or real kernel rules in a network namespace | PCI config writes; surface size; the proxy helper; both firewall packet checks |
| Reading only | Statements checked by reading code, no run | marked "from reading" where used |

Not done, and so not claimed:

- no test on a live Qubes OS system, no dom0, no real qube, no Whonix, no Tor;
- no full QEMU or stubdomain build, and no run of QEMU;
- no PCI passthrough test with real hardware;
- no run of integration tests that need running qubes (split-gpg, usb-proxy);
- the firewall checks cover what the rules allow, not what a deployed system routes;
- each commit on its own was tested only for files 7, 8, 15, 16, 17, 18, 19 and 20. For the other
  files with more than one commit (1 to 6, 9, 10, 13, 14) only the final tree was tested.

## 9. What this review touched on the machine

- **Written:** only this file and `logs/` beside it. All trees are `git clone --shared` copies under
  `logs/scratch/`. `/srv/qubes-lab/tracker/` was only read: `git status` there is empty and no file
  has a time inside the review window (`logs/63-final-check-repos-and-tracker.log`).
- **One unintended side effect in `/srv/qubes-lab/repos/`, found in the final check.** No file
  content, branch, tag, index or working file of any lab mirror was changed or added by this review.
  But the modification *time* of up to 294 existing object files in 14 mirrors was set to the time
  of the review's `git am` runs. The cause: a `--shared` copy borrows the mirror's object store, and
  when `git am` in the copy produces an object that the mirror already has, git writes nothing but
  marks the existing file as recently used (shown with two throw-away repositories at the end of
  log 63). The only effect is that a later clean-up (`git gc`, `git prune`) in those mirrors treats
  these objects as recent. It cannot be undone, because the old times are not recorded. The brief
  said never to modify this directory; this is reported here as a deviation. A full copy instead of
  `--shared` would have avoided it.
- **Seen in the same check, not from this review as far as its records show.** At 00:35:21 UTC a
  `git fetch --quiet origin` ran in the lab mirror of `qubes-core-admin`. It moved `origin/main`,
  `origin/master` and `origin/main-staging` there from `afb194637f` to `99478535f5` and added one
  tag and 11 objects. Its record carries the mirror's own git identity; every git command of this
  review exports a different one (`fable-qa-p7`), no command in this review's scripts or logs
  fetches into a mirror, and at that minute this review was running a container test. Several
  other sessions were working on the same machine. It matters for everyone: scripts that take the
  mirror's `origin/main` as "the base" now get the newer upstream commit, on which the P6 file for
  `qubes-core-admin` no longer applies (section 6.2).
- **Processor:** at most two jobs at a time (`-j2`, containers with `--cpus 2`).
- **Disk:** `logs/scratch/` holds about 0.7 GB at the end.
- **Network:** `git ls-remote` and `git fetch` into scratch copies; `pip` into a scratch environment;
  package installs inside throw-away containers (`nftables`, `iproute2`, `sudo`, `basez`,
  `librsvg2-tools`); the QEMU 11.1.3 source and its signature from `download.qemu.org` (source
  deleted after use, signature and checksum kept); one source file read from the Xen repository on
  GitHub and two small patch files from `qubes-continuous-integration`.
- **Outside the review directory:** `pylint` wrote one statistics file under
  `/home/ubuntu/.cache/pylint/` (removed). `black` refreshed three files in the shared cache
  `/home/ubuntu/.cache/black/26.10.1/`, which existed before (left in place). An early upstream test
  run used `/tmp/qubestest.xml` briefly (the test removed it). A few small temporary files were
  written to `/tmp` on the build machine and removed in the same command. Two `gpg-agent` processes
  started for scratch key rings were stopped and their socket directories removed. Containers were
  rootless and run with `--rm`.
- **On the local workstation:** the draft of this file and the sources of the reviewer programs
  were kept in a directory of their own, `/tmp/opencode/fable-qa-p7/` (under 200 KB), and removed at
  the end. Nothing else under `/tmp/opencode` was touched.
- **Which machine:** the `aws` alias led to `<aws-lab-host>`, instance `<aws-instance>`, type
  `m8i.4xlarge` (16 processors, 61 GiB), as the machine's own metadata service reports. The
  workspace rules name `<aws-lab-host>`, `<aws-instance>`, `m8i.8xlarge`. It is not the instance
  the rules forbid. The disk was 94 to 95 % full throughout.

## 10. Logs

All under `logs/`. Reviewer test programs are in `logs/tests/`.

| Logs | Subject |
|---|---|
| `00` | upstream bases compared with GitHub |
| `01`–`10`, `22`, `58`, `62` | `qubes-core-admin` |
| `11`–`21` | `qubes-core-agent-linux` |
| `23`–`24` | `qubes-core-admin-linux` |
| `25`–`29` | `qubes-core-admin-addon-whonix` |
| `30`–`32`, `34`–`35`, `39` | `qubes-core-libvirt` |
| `33` | `qubes-mgmt-salt-dom0-update` |
| `36` | `qubes-app-linux-gpg-sign` |
| `37`–`38` | `qubes-core-qubesdb` |
| `40` | `anon-gw-anonymizer-config` |
| `41`–`42` | `qubes-app-linux-split-gpg2` |
| `43` | apply check of the nine refreshed files |
| `44`, `56` | `whonix-firewall` |
| `45`, `61` | `qubes-whonix` |
| `46`–`50`, `57`, `59` | the two stubdomain files and QEMU 11.1.3 |
| `51`–`53` | `qubes-desktop-linux-manager` |
| `54` | `qubes-app-linux-split-gpg` |
| `55` | `qubes-app-linux-usb-proxy` |
| `60` | checksums, commit counts, trailers and author lines of all 23 files |
| `63` | final check of the tracker and the lab mirrors for changes during the review |

## Round-2 Re-Verification Addendum

- **Reviewer: anthropic/claude-fable-5-2** (`Fable-QA-P7-Pass2`), 6 December 2026, 04:42 to 05:35 UTC.
- Asked: check, read-only, the eight patch files in
  `/srv/qubes-lab/runs/post-sat-20261204/p7-live-and-stack/fix-p7-fable/out/` and say whether all 23
  files of this review now pass. The eight files are those listed in `out/SHA256SUMS.txt`; all eight
  checksums match.
- The text above this addendum is the round-1 review. It is unchanged, except for one pointer line
  under the title. A copy of the round-1 file as it was is kept in `logs/review-round1.md`.
- As in round 1: nothing ran on a live Qubes OS system, and no security impact is demonstrated.
  This is still one reviewer; the separate Gemini review is not replaced by it.

### R2.1 Answer

**Not all 23 yet. 22 files pass. One file still needs a text correction.**

| Files | Status |
|---|---|
| 16 | Passed in round 1. The tracker holds the same bytes today (`logs/r2-09-cross-checks.log`). |
| 6 | Replaced by a file in `out/` that passes: files 8, 10, 13, 14, 16, 17. |
| 1 | File 15 (`01b-…`) in `out/`: the round-1 fault is fixed, but the fix added a sentence that is wrong for this branch. Text only; the code is unchanged and fine. |

Two things that are not verdicts but decide whether "22 of 23" is true in practice:

1. **Nothing is promoted yet.** The tracker still contains the round-1 versions of all seven files.
   The count above holds once the `out/` files replace them.
2. **Upstream moved again today.** `qubes-core-admin` `main` has three new merges. The stack of
   earlier patch files that file 1 sits on no longer applies there (section R2.5). File 1 keeps its
   PASS on its documented base; the stack needs a rebase, as `qubesdb` just got.

The eight files in `out/`:

| File in `out/` | Number here | Round 1 | Round 2 | Main reason |
|---|---|---|---|---|
| `qubes-core-libvirt-r43.patch` | 10 | NEEDS-CHANGE (code) | **PASS** | Real libvirt 10.5.0 now builds with warnings as errors: 0 warnings, 0 errors. |
| `qubes-core-admin-addon-whonix-r43.patch` | 8 | NEEDS-CHANGE (history, text) | **PASS** | Each of the four commits passes lint and tests on its own. Final tree identical to round 1. |
| `01b-qubes-gui-agent-xen-hvm-stubdom-main.patch` | 15 | NEEDS-CHANGE (text) | **NEEDS-CHANGE** (text only, a new sentence) | The subject is now right. Both messages now name a QEMU companion patch that cannot be applied on this branch. |
| `02-qubes-vmm-xen-stubdom-linux-s2.patch` | 16 | NEEDS-CHANGE (text) | **PASS** (with notes) | Comment and message now say what the code does. One clause of the new description is too broad (note). |
| `qubes-desktop-linux-manager-main.patch` | 17 | NEEDS-CHANGE (author) | **PASS** | Only the author line changed. Same trees as round 1. |
| `qubes-core-qubesdb-pass2-main.patch` | 13 | PASS (stale base) | **PASS** | Rebased onto today's upstream. 10 of 10 tests at the last commit, each commit passes. |
| `qubes-core-qubesdb-pass2-r43.patch` | 14 | PASS (2 of 4 fixes) | **PASS** | Now all four commits. 10 of 10 tests, each commit passes. |
| `s6-qubes-core-qubesdb-main.patch` | not one of the 23 | not reviewed | **PASS** (with notes) | Applies on today's upstream. Its own 5 tests pass; 0 of 5 without it. |

The numbers the fixing stage reports in `fix-p7-fable/SUMMARY.md` came out the same when measured
again here (libvirt 20 and 21 tests; whonix 5, 7, 8, 9; stubdomain 18 of 18 and 3; qubesdb 10 of 10
and 5 of 5). Two of its sentences do not hold as written; they are in R2.2 and R2.4.

### R2.2 The file that still needs a change: `01b-qubes-gui-agent-xen-hvm-stubdom-main.patch`

**What was fixed.** The subject of commit 1/2 is now "gui-agent-qemu: free xen_refs on destroy/error
and reconnect to qubesgui_domid", and the body lists the three things the commit does. That is
accurate. The code is what round 1 tested: both commits give the same trees as the tracker file
(`qubes-gui.c` blobs `2d19e339b7` and `90dfd1aebc`; `logs/r2-02-apply-and-tree-compare.log`).

**What is wrong now.** Both commit messages gained a note. It says that refusing sizes above
16384 x 6144 "requires the QEMU companion patch (p3-qemu-902/0004)". That patch exists, but it is
for another QEMU version (`logs/r2-07-stubdom-and-gui-agent.log`, part D):

- This file is for the `main` branch of the GUI agent. `qubes-vmm-xen-stubdom-linux` `main` builds it
  into QEMU 11.1.3. The named patch belongs to the QEMU 9.0.2 series of `release4.3`.
- In QEMU 11.1.3 with the stubdomain patches, the allocation and `assert(data != NULL)` are in
  `ui/display-surface.c`, lines 50 and 51. The named patch changes `ui/console.c` and
  `hw/display/vga.c`.
- Applied to those QEMU 11.1.3 files, 5 of its 7 hunks fail, and the assert is still there afterwards.
- No patch file in the tracker changes `ui/display-surface.c`, or that assert, for QEMU 11.

So on the branch this file is for, the companion the message points to cannot be used. A guest that
selects a display taller than 6144 pixels still stops its own QEMU, as round 1 described in section
3.3. A reader of the message would think this is taken care of. The note also names a lab folder
(`p3-qemu-902/0004`), which tells an upstream reader nothing. Round 1 made the same point about the
old text, and `SUMMARY.md` says lab file names were removed.

**Why this is NEEDS-CHANGE and not a note.** Round 1 gave that verdict to messages that describe
something which does not exist on the branch (file 8, `active_template`). This is the same kind.

**Smallest fix.** Reword the two notes: on `main` (QEMU 11.1.3) nothing handles the refusal yet;
`assert(data != NULL)` in `ui/display-surface.c`, added by Qubes patch
`0004-QubesGUI-display-options.patch`, is still reached; the existing patch for QEMU 9.0.2 does not
apply to QEMU 11. Or make the sentence true: file 16 already edits that Qubes patch 0004 for
QEMU 11, so the missing handling could be added there. A third way is to limit the size in the GUI
agent instead of returning nothing.

### R2.3 The four fixed files that now pass

#### `qubes-core-libvirt-r43.patch`: PASS

The change to Qubes patch 0009 that used `attrBuf` is gone. The rest is kept. Checked on the real
libvirt 10.5.0 source, with the 19 Qubes patches applied by `git am --whitespace=error` at each of
the two commits (`logs/r2-04-libvirt-r43.log`):

- Build with `-Dwerror=true` (configuration library, libxl driver, two test programs): 0 warnings,
  0 errors, at both commits. `domain_conf.c`, the file that failed in round 1, compiles.
- Upstream's own `genericxml2xmltest` and `virschematest` pass at both commits.
- Sanitizer build: the whole `genericxml2xmltest` runs clean (71 cases, no report). With the four
  reviewer inputs: an unknown emulator type is refused; the input that caused a double free before
  causes none; the Qubes graphics element is written correctly with and without `domain`.
- Without the file, the same build still shows the double free and accepts the unknown type.
- An element without `domain` passes the schema from commit 2/2 on, not before.
- The file's own test: 20 passed at 1/2, 21 at 2/2. On the unpatched queue 2 of them fail. The test
  no longer defines `attrBuf` itself, which is what hid the fault in round 1.
- The libvirt source after 2/2 is identical to the tree that round 1 built as "tracker file without
  the `attrBuf` part".

#### `qubes-core-admin-addon-whonix-r43.patch`: PASS

Checked at each commit (`logs/r2-06-addon-whonix-r43.log`):

| Commit | Lint (CI command) | Tests against the real qubes package |
|---|---|---|
| 1/4 | 0 messages, 10.00/10 | 5 passed |
| 2/4 | 0 messages, 10.00/10 | 7 passed |
| 3/4 | 0 messages, 10.00/10 | 8 passed |
| 4/4 | 0 messages, 10.00/10 | 9 passed |

- The repeated block in commit 2/4 is gone (one call site from 2/4 on).
- The message of 3/4 now describes only what the commit does. `active_template` appears nowhere in
  the series. Commit 4/4 now has a description.
- The final tree is identical to the round-1 final tree (`4dd5b28d30fc`), so the round-1 results for
  it stand. On upstream code, 8 of the 9 tests fail.

#### `02-qubes-vmm-xen-stubdom-linux-s2.patch`: PASS (with notes)

- The comment in `rootfs/init` and the message of commit 1/3 now say that empty entries are still
  dropped and that arguments with a line break are kept whole. Checked with a stand-in
  `xenstore-read` that prints every key: the upstream script already drops a trailing empty argument
  and splits an argument at a line break; the patched script keeps it whole
  (`logs/r2-07-…`, part B). That matches the new text.
- Commit 2/3 now has a description.
- Nothing else changed. Of the 14 files the three commits touch, 13 have the same content as in the
  tracker file; the 14th, `rootfs/init`, differs only in that two-line comment
  (`logs/r2-05-stubdom-02-blobs.log`). So the round-1 results on QEMU 11.1.3 stand.
- Tests again, at every commit: 18 of 18 checks with gcc (clang at 3/3); the 3 Python tests pass at
  2/3 and 3/3. On upstream code 8 of the 14 C checks and all 3 Python tests fail.

Notes:

- **One clause of the new description is too broad.** Commit 2/3 says the change makes "emulated
  register writes and BAR mapping updates match upstream QEMU". The round-1 model, run with six
  guest writes instead of four (`logs/r2-07-…`, part C): five give the same result as plain upstream
  QEMU. The sixth does not. A guest writes 0x00F3 to the power management control register (a power
  state plus four reserved bits). Upstream QEMU keeps 0x00f3. With the file QEMU keeps 0x0003.
  Today's patch queue keeps 0x0000. The difference is intended: the original Qubes patch exists to
  enforce the register's masks. Suggested wording: "so that QEMU keeps the value the register
  handlers computed and runs the same mapping updates as upstream QEMU; bits a handler protects are
  still not stored". This is a note because the code is right and the clause leads nobody to a
  wrong step. The clause also goes back to a sentence of this review; see R2.6.
- "Preserved intact" has one small exception: an argument that ends with a line break arrives
  without that last line break. It is the same before the file (the shell does it).
- The warning from round 1 is unchanged: the rewrite of patch 0005 has only been exercised by
  models and needs a test with a real passed-through device.

#### `qubes-desktop-linux-manager-main.patch`: PASS

- Three lines differ from the tracker file: the two commit ids and the author line of commit 2/2,
  now `faycalbaklouti <faycalbaklouti@users.noreply.github.com>`. The author date is unchanged.
- Both commits give the same trees as in round 1 (`e7eac0919787`, `8a85dec68e77`).
- Upstream's test suite again: 426 passed on upstream, 441 at commit 1/2, 441 at 2/2, 1 skipped each
  time. The four reviewer tests for commit 2/2 fail at 1/2 and pass at 2/2
  (`logs/r2-08-desktop-linux-manager.log`).
- Not caused by the patch, but seen: 2 of 14 runs of the suite crashed, once at commit 1/2 and once
  on unpatched upstream. Both crashes are in `qubes_config/global_config/policy_handler.py`,
  `reset()`; the one stack that was captured shows it called from a worker thread of the Global
  Config save code. The patch does not touch that code. The other 12 runs were complete and
  clean.

### R2.4 The three `qubes-core-qubesdb` files

Upstream `main` is `ec67cc96a3`. It contains the zero-initialisation change (`671215b`). On it the
tracker's `11322-…-zero-hdr-main.patch` and its s6 `main` file no longer apply; checked again
(`logs/r2-02-…`). `release4.3` is unchanged (`aeb3c8d848`). All results: `logs/r2-03-qubesdb.log`,
Fedora 41 container, gcc 14.3 and clang 19.1.

#### `s6-qubes-core-qubesdb-main.patch`: PASS (with notes)

- Applies on GitHub `main` with strict `git am`. Two commits.
- Commit 1/2 is the same change as the tracker's `11322-01-…-wextra-clean-main.patch` (same
  `git patch-id`). Commit 2/2 is the s6 change, adapted to the way upstream now initialises the
  header. `git range-diff` against the tracker's version shows differences only in those lines.
- Daemon sources with `-Wall -Wextra`: upstream today gives 12 warnings (gcc) and 11 (clang). After
  commit 1/2: 0. After 2/2: 0. This is a compile, not a link.
- Client sources compile clean with warnings as errors and sanitizers. The Python binding has the
  same number of warnings before and after (6 with gcc, 9 with clang).
- The s6 stage's own test: 0 of 5 on upstream and after commit 1/2; 5 of 5 after 2/2; both
  compilers; no sanitizer report.

Notes:

- **Do not apply the tracker's `11322-01` file first.** After it, this file fails at its first
  commit, because it is the same change (`logs/r2-09-…`, part C). When this file is promoted, the
  three `11322-*-main` files and the old s6 `main` file should be marked as replaced on `main`.
- The rebased commit calls `memchr()` in `client/qdb-client.c`, which has no `#include <string.h>`.
  It builds because `<sys/un.h>` brings the header in on glibc. Upstream's own code in that file
  relies on the same thing for three other string functions, so nothing new is introduced. Upstream
  may still ask for the include.

#### `qubes-core-qubesdb-pass2-main.patch`: PASS

- Four commits on top of the new s6 file. Tests at each commit: 2, 5, 7 and 10 pass, with both
  compilers and 0 warnings.
- The warning exemption that round 1 pointed out is gone from the test `Makefile`. These five lines
  are the only difference from the tracker file; the daemon changes are the same.
- Without the daemon changes 3 of the 10 tests pass.
- The earlier reviewer's reproducer shows both issues before and neither after.
- Note: `SUMMARY.md` says the file "also applies standalone". `git am` does succeed on plain
  upstream. But the tests then do not build: upstream's `db-cmds.c` has `-Wextra` warnings, and the
  test `Makefile` now treats every warning as an error. Apply the s6 file first.

#### `qubes-core-qubesdb-pass2-r43.patch`: PASS

- Now four commits, as round 1 suggested. The lines they add and remove are the same as in the
  `main` file (0 lines differ).
- Against the tracker's two-commit file: commit 1/4 differs only by the removed exemption, commit 2/4
  is identical, 3/4 and 4/4 are new.
- On `release4.3` plus the two unchanged prerequisite files: tests 2, 5, 7 and 10 at the four
  commits, both compilers, 0 warnings. Without the daemon changes 3 of 10 pass.
- The reproducer: both issues before, neither from commit 2/4 on.
- The same note as above applies if it is used without the prerequisites.

### R2.5 Upstream moved again since round 1

40 branch heads were compared with GitHub (`logs/r2-09-…`, part B). 36 are as in round 1. Two
repositories moved (`logs/r2-10-upstream-moved-again.log`):

- **`qubes-core-admin` `main`: `99478535f5` to `da440b65e2`.** The documented stack (five earlier
  verified files, then file 1) applies with strict `git am` on the base `afb194637f`, on
  `99478535f5`, and on the next two merges. It fails on `da440b65e2`, the merge of upstream pull
  request 979, which removes `import os` and `has_firewall()` from `qubes/vm/mix/net.py`. The first
  file to fail is `core-python/11317c-qubes-core-admin-duplicate-ip-firewall-main.patch`, at
  `qubes/vm/mix/net.py:26`. That file is not one of the 23. File 1 does not touch the removed
  lines; it cannot be applied today only because a file beneath it fails. Whether file 1 itself
  needs changes can be said only after that rebase. `release4.3` did not move.
- **`qubes-core-admin-linux` `main`: `27643ac15d` to `7a6f1dd943`.** No problem. File 5 and its two
  prerequisite files still apply with strict `git am`. Its 2 new tests pass. The whole `vmupdate`
  test directory: 45 pass on today's upstream alone, 47 with the stack.

### R2.6 Corrections to round 1

Two statements in the text above need correcting. The original text is left as it was.

1. **Section 9, the tracker.** It says the tracker was only read and that no file there has a time
   inside the review window. One file does. `tracker/.git/index` was rewritten at 23:35:33 UTC on
   5 December, 49 seconds before this review's directory was created. A plain `git status` does
   that: it refreshes cached file times in the index. No commit, branch or working file changes.
   It was most likely this review's first `git status` in the tracker. Other sessions were active,
   so this cannot be proven. Round 2 ran a plain `git status` there twice before this was noticed;
   the index time shows that neither rewrote it. The check at the end of round 2 runs git in a way
   that cannot rewrite the index.
2. **Section 3.4, the table of PCI config writes.** "All four rows are the same as plain upstream
   QEMU" is true for those four writes. It is not a general statement. The new commit message of
   file 16 turned it into one. R2.3 shows a fifth kind of write where the results differ.

### R2.7 What round 2 did and did not do

- **No shared clones this time.** Round 1 changed file times in the lab mirrors through
  `git clone --shared`. Round 2 cloned the eight repositories it needed fresh from GitHub, and every
  work tree is an independent copy (0 `alternates` files, 0 hard-linked objects). The libvirt 10.5.0
  source is an independent copy of the round-1 source tree, which was made from the signed release
  file. Round-1 scratch was only read.
- **Check for side effects** (`logs/r2-11-side-effect-check.log`): no file in the tracker (its
  `.git` included), in the lab mirrors or in `fix-p7-fable/` has a time inside the round-2 window.
- **Written:** this addendum and the pointer line; `logs/review-round1.md`; `logs/r2-*.log`;
  two programs in `logs/tests/` (`r2_*`); `logs/scratch2/`, about 0.4 GB after clean-up. The scripts
  that produced the logs are kept there (`r2_*.sh`, `ct-r2-*.sh`).
- **Processor:** at most two jobs at a time. **Containers:** rootless, `--rm`, all without network.
  **Network:** `git clone` and `git ls-remote` from github.com.
- **Local workstation:** one directory of its own, `/tmp/opencode/fable-qa-p7-r2/` (under 200 KB),
  removed at the end.
- **Not repeated, because the content is identical to what round 1 tested:** the compile of the
  stubdomain and GUI agent sources inside QEMU 11.1.3 (same blobs), and the real-core checks of the
  whonix final tree (same tree).
- **Not done:** no rebase of anything; no change to any file in `out/`; no live test; no test of
  PCI passthrough with real hardware; no link of the qubesdb daemon against a real libvchan.

### R2.8 All 23 files, verdict as of this addendum

"Tracker" means the file in the tracker, same bytes as in round 1. "`out/`" means the file in
`fix-p7-fable/out/`, not yet in the tracker.

| # | File | Bytes judged | Verdict |
|---|---|---|---|
| 1 | `qubes-core-admin-main.patch` | tracker | PASS on its base; its stack no longer applies on today's upstream (R2.5) |
| 2 | `qubes-core-admin-r43.patch` | tracker | PASS |
| 3 | `qubes-core-agent-linux-main.patch` | tracker | PASS |
| 4 | `qubes-core-agent-linux-r43.patch` | tracker | PASS |
| 5 | `qubes-core-admin-linux-main.patch` | tracker | PASS; still applies and passes on today's upstream |
| 6 | `qubes-core-admin-linux-r43.patch` | tracker | PASS |
| 7 | `qubes-core-admin-addon-whonix-main.patch` | tracker | PASS |
| 8 | `qubes-core-admin-addon-whonix-r43.patch` | `out/` | **PASS** (was NEEDS-CHANGE) |
| 9 | `qubes-core-libvirt-main.patch` | tracker | PASS |
| 10 | `qubes-core-libvirt-r43.patch` | `out/` | **PASS** (was NEEDS-CHANGE) |
| 11 | `qubes-mgmt-salt-dom0-update.patch` | tracker | PASS |
| 12 | `qubes-app-linux-gpg-sign-main.patch` | tracker | PASS |
| 13 | `qubes-core-qubesdb-pass2-main.patch` | `out/` | PASS, now on today's upstream |
| 14 | `qubes-core-qubesdb-pass2-r43.patch` | `out/` | PASS, now four commits |
| 15 | `01b-qubes-gui-agent-xen-hvm-stubdom-main.patch` | `out/` | **NEEDS-CHANGE** (text only; R2.2) |
| 16 | `02-qubes-vmm-xen-stubdom-linux-s2.patch` | `out/` | **PASS** with notes (was NEEDS-CHANGE) |
| 17 | `qubes-desktop-linux-manager-main.patch` | `out/` | **PASS** (was NEEDS-CHANGE) |
| 18 | `qubes-app-linux-split-gpg-main.patch` | tracker | PASS |
| 19 | `qubes-app-linux-split-gpg2-main.patch` | tracker | PASS |
| 20 | `qubes-app-linux-usb-proxy-main.patch` | tracker | PASS |
| 21 | `anon-gw-anonymizer-config.patch` | tracker | PASS |
| 22 | `qubes-whonix.patch` | tracker | PASS |
| 23 | `whonix-firewall.patch` | tracker | PASS |

The notes that round 1 attached to the PASS files (section 5) still apply to the unchanged files.

### R2.9 Round-2 logs

| Log | Subject |
|---|---|
| `r2-01-inventory.log` | the eight files: checksums, commits, trailers, authors, and each against the tracker file |
| `r2-02-apply-and-tree-compare.log` | fresh GitHub clones, strict `git am`, trees compared with the tracker files |
| `r2-03-qubesdb.log` | the three qubesdb files: warnings, tests at every commit, pre-fix runs, reproducer |
| `r2-04-libvirt-r43.log` | real libvirt 10.5.0: both builds, upstream tests, reviewer inputs |
| `r2-05-stubdom-02-blobs.log` | file 16: which files are identical to the tracker version |
| `r2-06-addon-whonix-r43.log` | file 8: lint and tests at every commit |
| `r2-07-stubdom-and-gui-agent.log` | files 15 and 16: tests, the empty-argument check, six PCI writes, the companion patch on QEMU 11.1.3 |
| `r2-08-desktop-linux-manager.log` | file 17: what changed, test suite at every commit, the occasional upstream crash |
| `r2-09-cross-checks.log` | tracker files unchanged, upstream heads, the `11322-01` overlap, `string.h` |
| `r2-10-upstream-moved-again.log` | `qubes-core-admin` and `qubes-core-admin-linux` on today's upstream |
| `r2-11-side-effect-check.log` | nothing changed in the tracker, the mirrors or `fix-p7-fable/` during round 2 |

## Round-3 Final Signoff

- **Reviewer: anthropic/claude-fable-5-2** (`Fable-QA-P7-Pass2`), 6 December 2026, 07:08 to 09:20 UTC.
- Asked: check, read-only, the patch files in
  `/srv/qubes-lab/runs/post-sat-20261204/p7-live-and-stack/fix-p7-fable/out/` after the second round
  of fixes, and sign off. There are 12 files there now. All 12 checksums in `out/SHA256SUMS.txt`
  match.
- Everything above this heading is the round-1 review and the round-2 addendum. Neither was changed.
  Only the pointer under the title now names this part. The file as it was after round 2 is kept in
  `logs/review-round2.md`.
- As before: nothing ran on a live Qubes OS system, and no security impact is demonstrated. This is
  one reviewer; the separate Gemini review is not replaced by it.

### R3.1 Answer

**I cannot sign off "all 23 pass". 21 pass. Two need a small lint change. Those two are not files
that the fixing stage worked on.**

1. **Everything that rounds 1 and 2 sent back is fixed.** Files 8, 10, 15, 16 and 17 pass. The two
   text corrections asked for in round 2 are accurate now (R3.2).
2. **Files 5 and 6 fail upstream's `lint` job.** They are `qubes-core-admin-linux-main.patch` and
   `qubes-core-admin-linux-r43.patch`. Round 1 gave them PASS without running that job. The omission
   was mine, not the fixing stage's. Run now, the job's commands report one line in each file, and
   on `main` also the formatting of the new test file (R3.3). Their code and their tests are fine.
3. **The rebase of the `qubes-core-admin` `main` stack is correct.** With the four rebased files the
   whole stack applies on today's upstream. No test fails at any of its 17 commits that does not
   also fail on unpatched upstream. The `p6` file passes. `11317c`, `11318` and `11319` still fail
   upstream's lint jobs, as their tracker versions do. That is not new and not caused by the rebase
   (R3.4).

| Files | Status |
|---|---|
| 14 | Passed in round 1, same bytes in the tracker today: 1 to 4, 7, 9, 11, 12, 18 to 23. |
| 7 | Replaced by a file in `out/` that passes: 8, 10, 13, 14, 15, 16, 17. |
| 2 | Files 5 and 6, tracker versions: NEEDS-CHANGE (lint only). Found in this round. |

Nothing is promoted yet. The tracker has the same bytes as in round 1, so the count holds once the
`out/` files replace the tracker versions. No upstream branch moved since round 2 (40 checked), and
every file in `out/` is still made for today's head of its branch (`logs/r3-08-cross-checks.log`).

The 12 files in `out/`:

| File in `out/` | Number here | Round 2 | Round 3 |
|---|---|---|---|
| `qubes-core-libvirt-r43.patch` | 10 | PASS | **PASS**, same bytes |
| `qubes-core-admin-addon-whonix-r43.patch` | 8 | PASS | **PASS**, same bytes |
| `01b-qubes-gui-agent-xen-hvm-stubdom-main.patch` | 15 | NEEDS-CHANGE (text) | **PASS** (with notes); only the two messages changed |
| `02-qubes-vmm-xen-stubdom-linux-s2.patch` | 16 | PASS (with notes) | **PASS** (with notes); only one message changed |
| `qubes-desktop-linux-manager-main.patch` | 17 | PASS | **PASS**, same bytes |
| `qubes-core-qubesdb-pass2-main.patch` | 13 | PASS | **PASS**, same bytes |
| `qubes-core-qubesdb-pass2-r43.patch` | 14 | PASS | **PASS**, same bytes |
| `s6-qubes-core-qubesdb-main.patch` | not one of the 23 | PASS (with notes) | **PASS** (with notes), same bytes |
| `11317c-qubes-core-admin-duplicate-ip-firewall-main.patch` | not one of the 23 | new | Rebase correct. As a patch: **NEEDS-CHANGE** (lint only), as before the rebase |
| `11318-qubes-core-admin-dispvm-firewall-main.patch` | not one of the 23 | new | Rebase correct. As a patch: **NEEDS-CHANGE** (lint only), as before the rebase |
| `11319-qubes-core-admin-firewall-expire-reload-main.patch` | not one of the 23 | new | Rebase correct. As a patch: **NEEDS-CHANGE** (lint only), as before the rebase |
| `p6-qubes-core-admin-main.patch` | not one of the 23 | new | **PASS** (with a note) |

What `fix-p7-fable/SUMMARY.md` reports for this round was measured again here. It came out the same,
with one exception: the sentence that `black -l80` is clean does not hold for the rebased files
(R3.4).

### R3.2 The two files whose text changed since round 2

For both files every commit gives the same tree as the round-2 file. Subjects, authors and dates are
unchanged. So only message text changed, and the test results of rounds 1 and 2 stand
(`logs/r3-04-text-files-01b-and-02.log`).

#### `01b-qubes-gui-agent-xen-hvm-stubdom-main.patch`: PASS (with notes)

The note in both commit messages no longer says that a companion patch takes care of the problem. It
now says: on `release4.3` (QEMU 9.0.2) a patch named `p3-qemu-902/0004` handles the refused size; on
`main` (QEMU 11.1.3) the Qubes patch `0004-QubesGUI-display-options.patch` still has
`assert(data != NULL)` in `ui/display-surface.c`, nothing handles it yet, and a guest that chooses a
display taller than 6144 pixels stops its own QEMU. Each part was checked:

- QEMU versions: `main` builds 11.1.3, `release4.3` builds 9.0.2 (`Makefile.vars` of both branches).
- The limits are 16384 and 6144 in the GUI protocol header. Commit 2/2 returns NULL outside them.
  The emulated graphics card allows a height up to 12000.
- On `main` the allocation call and the assert are in `ui/display-surface.c`, put there by that
  Qubes patch. No patch file in the tracker or in `out/` changes them for QEMU 11.
- The patch named for `release4.3` applies to the real QEMU 9.0.2 files, without fuzz, on top of the
  `release4.3` patch queue and the earlier lab patches its README lists. The two files then have
  exactly the content ids written in the patch. It removes the assert, and the resize path keeps the
  old surface when the allocation returns NULL (`logs/r3-05-p3-0004-on-qemu-9.0.2.log`). This is an
  apply check and reading. That patch was not built or run here; its own stage reports that.

Nothing in the note is wrong any more, so the round-2 reason for NEEDS-CHANGE is gone.

Notes:

- **The behaviour itself is unchanged.** On `main`, a display size that worked before the file now
  stops the guest's own QEMU (round 1, section 3.3). The message says so openly now. Upstream may
  still prefer a fix on the QEMU side, or a limit instead of a refusal, in the same series.
- `p3-qemu-902/0004` is a folder name of this lab. An upstream reader cannot look it up. Since the
  file is for `main`, the sentence about `release4.3` can simply be dropped when it is sent.
- Round 1, section 6.1, still applies: files 15 and 16 make the same change in two places.

#### `02-qubes-vmm-xen-stubdom-linux-s2.patch`: PASS (with notes)

- Commit 2/3 now says that QEMU keeps the value the register handlers computed, runs the same BAR
  mapping updates as upstream QEMU, and still does not store bits that a handler protects. That is
  what the round-2 model showed: five of six guest writes end as in plain upstream QEMU, the mapping
  updates are the same in all six, and the sixth differs only in reserved bits.
- Note: the message adds "(five of six tested guest writes match plain upstream QEMU ...)". That
  counts the writes of this review's model. A reader upstream cannot know which six. The sentence
  is true; the bracket can be dropped.
- The other round-2 notes stand: the rewrite of patch 0005 needs a test with a real passed-through
  device; the subject of 2/3 starts with "security(".

### R3.3 Files 5 and 6: NEEDS-CHANGE (lint only)

These are the tracker files. They are not in `out/`. Nobody changed them since round 1.

**What is wrong.** Upstream's `lint` job for `qubes-core-admin-linux` runs `black -l80` and then
`pylint` over the `vmupdate` directory. Both end without complaint on unpatched upstream and on the
stack below these files. With the files (`logs/r3-11-details.log`, part C):

| File | Commit | `black -l80` | `pylint` |
|---|---|---|---|
| 5, `main` | 1/2 | would reformat the new `vmupdate/tests/test_security_hardening.py` (3 places; longest line 141 characters) | exit 16: `qube_connection.py:349: C0325 Unnecessary parens after 'not' keyword` |
| 6, `release4.3` | 1/2 | clean | exit 16: `qube_connection.py:278: C0325`, the same line |

The line is `if not (0.0 <= progress <= 100.0):`, added by commit 1/2 of each file.

**Why NEEDS-CHANGE.** It is point 3 of section 2: a commit that fails the upstream project's own
checks. Round 1 used the same rule for file 8.

**Smallest fix.** Write `if not 0.0 <= progress <= 100.0:` in both files, and run `black -l80` on the
new test file of the `main` file. On a scratch copy that gives exit 0 from both tools on both
branches.

**What is fine.** Tests at every commit: 45, 47, 47 pass on `main` and 24, 25, 25 on `release4.3`
(before the file, commit 1/2, commit 2/2). `mypy` on `main` reports the same single error with and
without the file (`logs/r3-09-…`, `logs/r3-10-…`). The file for `main` still applies on today's
upstream.

**Tools.** `pylint` 4.1.5 and `black` 26.10.1 of this review, not upstream's CI image. The control is
the first row of each table: unpatched upstream is clean with the same tools.

### R3.4 The rebased `qubes-core-admin` `main` stack

Upstream `main` is `da440b65e2`. Two merges since the old base matter: pull request 992 moved the
call that writes the xenstore entries and gave it an argument; pull request 979 removed
`has_firewall()` and `import os` from `qubes/vm/mix/net.py`. The stack is seven files, 17 commits:
`11317a`, `11317c`, `11318`, `11319`, `s5b`, `p6`, then file 1. Four of them are new in `out/`.

**It applies.** All seven apply with `git am --whitespace=error` on a fresh GitHub clone, in the
documented order. File 1 and `p6` in either order give the same tree (`cc0c3c1abd1e`). The tracker
versions of `11317c` and `p6` fail there (`logs/r3-02-core-admin-stack.log`).

**What the rebase changed.** `git range-diff` of the old stack on `afb194637f` against the new one:
13 commits are the same change. Four differ, each only where upstream moved
(`logs/r3-02-range-diff-core-admin.txt`, 143 lines, read in full):

- `11317c`: one context line (`import os` is gone upstream).
- `11318`: the removed `has_firewall()` is written out as
  `os.path.exists(os.path.join(dir_path, firewall_conf))`, which was the body of the helper, in one
  line of code and four test assertions. `import os` is added to `qubes/vm/dispvm.py`.
- `11319`: `import os` is put back into `qubes/vm/mix/net.py`, where this patch needs it. One test
  assertion is adapted.
- `p6`, commit 2/4: the xenstore call stays where upstream now has it, inside the block that waits
  for the domain to start, with the domain id from libvirt.

None of the 13 functions and classes that upstream removed is still used in the new tree
(`logs/r3-11-details.log`, part B).

**Tests** (`logs/r3-07-core-admin-tests-per-commit.log`). Upstream's 39 unit-test modules and the
test file of file 1, one process per module, at unpatched upstream and after each of the 17 commits,
with `PYTHONPATH` as upstream's CI sets it:

- No new failure at any commit. Passed goes from 921 to 958; the 37 more are the tests the stack
  adds.
- 150 test ids do not pass in this container (it has, for example, no LVM and no Qubes helper
  programs). They are the same 150 on unpatched upstream and on every commit, so they say nothing
  either way.
- The 14 module results in `SUMMARY.md` are the same here.
- Each file's tests fail on the tree before it and pass with it: 11 for `11317c`, 7 for `11318`,
  4 for `11319`, 10 for file 1.
- `p6` has no tests in the patch. The P6 stage's separate test file (7 tests): 6 fail before `p6`,
  1 after. The one left tests an item that stage dropped; it fails on the old stack as well.
- Three reviewer tests for the place where commit 2/4 had to follow upstream
  (`logs/tests/r3_test_probe_core_admin_start.py`), run on six trees. The entries are written once,
  after the domain is created, with libvirt's id: true on upstream and on all five stack trees. If
  writing them fails, the new paused domain is destroyed before storage is stopped: false on
  upstream and up to commit 1/4, true from commit 2/4 on.

**Upstream's static checks at every commit** (`logs/r3-06-…`, `r3-06c-…`, `r3-06d-…`). Unpatched
upstream is clean. Numbers are what each file adds; the old stack gives the same numbers except
where noted:

| File | `pylint` messages | `black -l80` over `qubes/` | `mypy` |
|---|---|---|---|
| `11317a` (tracker) | 0 | clean | 0 |
| `11317c` | 2: a test name longer than the rule allows, a line of 83 characters | clean | 0 |
| `11318` | 8: `_expire_timer` set outside `__init__` (4), long lines in the tests (4) | `qubes/tests/vm/dispvm.py`, 3 places (2 before the rebase) | 0 |
| `11319` | 4: `_expire_timer` (3), access to that private attribute from `net.py` (1) | `qubes/firewall.py`, `qubes/tests/firewall.py` | 0 |
| `s5b` (tracker) | 1: a line of 82 characters | `qubes/api/__init__.py` | 0 |
| `p6` | 0 | adds nothing | 0 |
| file 1 (tracker) | 0 | adds nothing | 0 |

So upstream's `pylint` job and its `lint` job would stop at `11317c`, `11318` and `11319`. Under the
rule of section 2 that is NEEDS-CHANGE, kind "lint only". Three things to keep apart:

- **It is not a rebase fault.** The tracker versions have the same 14 messages and the same
  formatting spots. Round 1 listed the `pylint` part in section 7.
- **One spot is new.** The rebased `11318` has one more place that `black` would change: the last
  adapted test assertion is indented wrongly. It runs correctly.
- **`SUMMARY.md` says of `black -l80 --check`: "All 11 rebased/P6/Pass2 Python files clean".** The
  four rebased files change 13 Python files, and `black` would reformat 3 of them. Which 11 files
  were checked is not written down. Its `pylint` sentence (15 before, 15 after, none new) is right.

Two more notes on these files, also unchanged by the rebase (`logs/r3-14-test-030-wall-clock.log`):

- **Two of their tests depend on the wall clock.** `test_030…` of `11318` and `test_005…` of `11319`
  make a rule that expires "at the next full second" and then expect a timer. If the second turns
  over first, no timer is made and the test fails. Started 997 ms into a second, `test_030` failed
  in 7 of 9 rounds; `test_005` failed at one of 80 start times, twice. In normal runs that is rare
  (0 of 50 here), and it explains the single failure seen in round 1.
- `p6` brings no tests of its own. Upstream is likely to ask for some.

**Smallest fix for the three.** Set `self._expire_timer = None` in `Firewall.__init__` and give the
class a method to cancel the timer; shorten the five long lines and the one test name; run
`black -l80` on the three files; give the two tests a margin of several seconds.

### R3.5 Upstream's checks, file by file

Round 1 had not run every static job that upstream's CI runs. In this round the CI file of every
repository was read again and the missing jobs were run
(`logs/r3-09-static-jobs-not-run-in-round-1.log`). That is how the problem in files 5 and 6 was
found. "No addition" means the tool reports the same with and without the file, at every commit.

| Repository (files) | Upstream's checks | Where run |
|---|---|---|
| `qubes-core-admin` (1, 2) | `pylint`; `black` over `qubes/`; `mypy`; unit tests | `pylint`: round 1. Round 3: all three at every commit, no addition. Tests: round 1 final tree, round 3 every commit |
| `qubes-core-agent-linux` (3, 4) | unit tests; `shellcheck` | round 1 final tree; round 3 every commit |
| `qubes-core-admin-linux` (5, 6) | `black` and `pylint` on `vmupdate`; `mypy` (`main`); tests | tests: rounds 1 and 3. `black`, `pylint`: round 3, **fail**. `mypy`: round 3, no addition |
| `qubes-core-admin-addon-whonix` (7, 8) | `pylint` | rounds 1 and 2, every commit |
| `qubes-desktop-linux-manager` (17) | tests; `pylint`; `mypy`; `black -l88` | rounds 1 and 2 |
| `qubes-app-linux-split-gpg2` (19) | tests; `pylint`; `mypy --strict` | round 1 |
| `qubes-app-linux-usb-proxy` (20) | `mypy` | round 3, no addition (tests: round 1) |
| libvirt, salt, gpg-sign, qubesdb, stubdomain, split-gpg (9 to 16, 18) | package builds only, or no CI file | builds and tests of this review, rounds 1 and 2 |
| Whonix-side repositories (21 to 23) | GitHub workflows: `bandit`, CodeQL; firewall tests (23) | firewall tests: round 1. `bandit`, CodeQL: **not run in any round** |

Round 1 tested files 1 to 6 and 9 only at their last commit and said so. That is closed now
(`logs/r3-10-…`, `logs/r3-13-…`):

- Files 1 and 2: no new failure at either commit.
- Files 3 and 4, 12 commits each: the C tests pass with sanitizers wherever a C file changes (21,
  22, 26, 28, 30 checks); Python passes grow from 29 to 41; the five ids that fail here fail before
  the file as well (no network, one missing module); `shellcheck` counts do not change.
- File 9: commit 1/2 differs from the tree built in round 1 only in the schema file, and its own 22
  tests pass at both commits.

With rounds 1 and 2, every file that has more than one commit has now been checked commit by commit.

### R3.6 Seen along the way, outside the 23 and outside `out/`

- The `release4.3` versions of `11317c`, `11318`, `11319` and `s5b` in the tracker have the same
  lint problems: 18 `pylint` messages and 4 files for `black` on that stack. File 2 adds none.
- `p3-qemu-902/0004`: after it, `qemu_create_placeholder_surface()` in `ui/console.c` still uses the
  result of the allocation without testing it. That would matter if an allocation fails for another
  reason than the size limit. From reading.
- The P6 stage's test file still contains a test for the item that stage dropped (P6-1). It fails on
  every tree it was run on, old stack and new.
- Round-1 note, still true: upstream's own runner does not collect 7 of the 10 tests of file 1.

### R3.7 For the promotion step

- **Can go in:** the seven files that replace one of the 23, and `s6-qubes-core-qubesdb-main.patch`
  with the retirements listed in R2.4.
- **The four rebased files:** replacing the tracker versions is an improvement, because those no
  longer apply on upstream `main`, and the rebase is right. It does not make `11317c`, `11318` and
  `11319` ready for upstream; the lint points above remain.
- **Names.** `out/p6-qubes-core-admin-main.patch` replaces
  `post-saturation/p6-qubesd-net-whonix/qubes-core-admin-main.patch`. File 1 has the same file name
  in `pass2-unified/`; they must not be mixed up. For the four rebased files, four `SHA256SUMS`
  lines change (three in `core-python/`, one in the P6 folder), and so do READMEs that name the base
  `afb194637f`.
- **Not rebased, correctly:** the `release4.3` versions. `release4.3` did not move.
- **Files 5 and 6** need the change of R3.3 before they count as verified.

### R3.8 All 23 files, verdict as of this signoff

"Tracker" means the file in the tracker, same bytes as in round 1. "`out/`" means the file in
`fix-p7-fable/out/`, not yet in the tracker.

| # | File | Bytes judged | Verdict |
|---|---|---|---|
| 1 | `qubes-core-admin-main.patch` | tracker | PASS; applies again on today's upstream, on the rebased stack |
| 2 | `qubes-core-admin-r43.patch` | tracker | PASS |
| 3 | `qubes-core-agent-linux-main.patch` | tracker | PASS |
| 4 | `qubes-core-agent-linux-r43.patch` | tracker | PASS |
| 5 | `qubes-core-admin-linux-main.patch` | tracker | **NEEDS-CHANGE** (lint only; R3.3). Was PASS |
| 6 | `qubes-core-admin-linux-r43.patch` | tracker | **NEEDS-CHANGE** (lint only; R3.3). Was PASS |
| 7 | `qubes-core-admin-addon-whonix-main.patch` | tracker | PASS |
| 8 | `qubes-core-admin-addon-whonix-r43.patch` | `out/` | PASS |
| 9 | `qubes-core-libvirt-main.patch` | tracker | PASS |
| 10 | `qubes-core-libvirt-r43.patch` | `out/` | PASS |
| 11 | `qubes-mgmt-salt-dom0-update.patch` | tracker | PASS |
| 12 | `qubes-app-linux-gpg-sign-main.patch` | tracker | PASS |
| 13 | `qubes-core-qubesdb-pass2-main.patch` | `out/` | PASS |
| 14 | `qubes-core-qubesdb-pass2-r43.patch` | `out/` | PASS |
| 15 | `01b-qubes-gui-agent-xen-hvm-stubdom-main.patch` | `out/` | **PASS** with notes (was NEEDS-CHANGE) |
| 16 | `02-qubes-vmm-xen-stubdom-linux-s2.patch` | `out/` | PASS with notes |
| 17 | `qubes-desktop-linux-manager-main.patch` | `out/` | PASS |
| 18 | `qubes-app-linux-split-gpg-main.patch` | tracker | PASS |
| 19 | `qubes-app-linux-split-gpg2-main.patch` | tracker | PASS |
| 20 | `qubes-app-linux-usb-proxy-main.patch` | tracker | PASS |
| 21 | `anon-gw-anonymizer-config.patch` | tracker | PASS |
| 22 | `qubes-whonix.patch` | tracker | PASS |
| 23 | `whonix-firewall.patch` | tracker | PASS |

The notes that rounds 1 and 2 attached to the PASS files still apply.

### R3.9 Corrections to rounds 1 and 2

The earlier text is left as it was. These statements in it are corrected here:

1. **Files 5 and 6 (section 1, section 5, R2.1, R2.8).** PASS was given without running upstream's
   `lint` job for that repository. With the job they are NEEDS-CHANGE (lint only). So "18 PASS" in
   round 1 and "22 pass" in round 2 each counted two files too many.
2. **Section 7.** It names only `pylint` for `11317c`, `11318`, `11319` and `s5b`. `black` was not
   run on them then. It also fails for `11318`, `11319` and `s5b`.
3. **Section 7, the test that "failed once".** Most likely it was the wall-clock dependence shown
   in R3.4.
4. **Section 8.** The limit "only the final tree was tested" for files 1 to 6, 9, 10, 13 and 14 no
   longer holds; see R2 and R3.5.
5. **Round-1 logs 02 to 05** do not say which `PYTHONPATH` they used. The round-1 scratch has a
   `qubesdb` stand-in made just before them, which fits their numbers. Round 3 uses upstream's own
   stand-ins for the `qubes-core-admin` runs and writes the setting into the log.
6. **R2.8, file 1** ("its stack no longer applies on today's upstream"): it applies again with the
   rebased files.

### R3.10 What round 3 did and did not do

Kinds of evidence, as in section 8:

- **Real programs, stand-in surroundings:** every test run of this round (pytest in a Fedora 41
  container without network; upstream's stand-ins for libvirt and qubesdb in the `qubes-core-admin`
  runs, the round-1 stand-in for qubesdb in the agent runs; C tests with sanitizers).
- **Static tools:** `pylint`, `black`, `mypy`, `shellcheck` in the versions of this review, each
  with unpatched upstream as the control.
- **Apply checks on real source files:** two files of QEMU 9.0.2; the libvirt 12.8.0 patch queue.
- **Reading only:** marked where used.
- **Carried over, because the bytes or trees are identical:** all builds and tests of rounds 1 and 2
  for the eight `out/` files that are unchanged or changed only in message text.

On the machine:

- **Clones.** Ten QubesOS repositories fresh from GitHub, and two files of QEMU tag `v9.0.2`. Every
  work tree is an independent copy: 0 `alternates` files, 0 hard-linked objects. The libvirt source
  is again a copy of the round-1 source tree.
- **Check for side effects** (`logs/r3-12-side-effect-check.log`). Since the end of round 2 no file
  in the tracker (its `.git` included) or in the lab mirrors has a new time. In `fix-p7-fable/` no
  file changed after round 3 began. Scratch and logs of rounds 1 and 2 were only read.
- **Runs that were repeated.** The core-admin test run was started three times: first without
  package metadata (stopped, not used), then without upstream's stand-in directory (kept as
  `logs/r3-07a-…`), then as upstream's CI sets it (the run quoted here). The agent run was done
  twice because the first stopped before running a Python test. Each log says so.
- **Written:** this part and the pointer; `logs/review-round2.md`; `logs/r3-*` (19 files); three
  test programs in `logs/tests/` (`r3_*`); `logs/scratch3/`, 0.3 GB after clean-up, with the
  scripts that made the logs.
- **Processor:** two jobs at a time at most; a few short single commands overlapped a running job.
  **Containers:** rootless, `--rm`, no network. **Network:** `git clone`, `git fetch` and
  `git ls-remote` from github.com.
- **Local workstation:** one directory of its own, `/tmp/opencode/fable-qa-p7-r3/` (under 300 KB),
  removed at the end.

Not done:

- no live test, no QEMU build or run, no PCI passthrough test with real hardware;
- upstream's own runner for `qubes-core-admin` was not used (pytest, one process per module);
- no package build of any repository;
- `bandit` and CodeQL for files 21 to 23;
- no change to any patch file, nothing rebased, nothing promoted.

### R3.11 Round-3 logs

| Log | Subject |
|---|---|
| `r3-01-inventory.log` | the 12 files: checksums, what changed since round 2, authors, trailers |
| `r3-02-core-admin-stack.log`, `r3-02-range-diff-core-admin.txt` | old and new stack, both orders, commit-by-commit comparison |
| `r3-03-clones.log` | upstream heads of the fresh clones; note on the three starts of the test run |
| `r3-04-text-files-01b-and-02.log` | files 15 and 16: trees, message changes, each fact of the new note |
| `r3-05-p3-0004-on-qemu-9.0.2.log` | the patch named for `release4.3` on the real QEMU 9.0.2 files |
| `r3-06-core-admin-lint-per-commit.log` | `pylint`, `black`, `mypy` at every commit of the new stack |
| `r3-06b-…`, `r3-06c-…`, `r3-06d-…` | the same on the old stack; old against new; `black` per file and commit |
| `r3-07-core-admin-tests-per-commit.log` | unit tests at every commit; tests before and with each file; repeat runs; P6 tests; reviewer tests |
| `r3-07a-…-first-run.log` | the same without upstream's stand-in directory |
| `r3-08-cross-checks.log` | tracker bytes, upstream heads, bases of the `out/` files, what promotion touches |
| `r3-09-static-jobs-not-run-in-round-1.log` | files 2, 5, 6 and 20: upstream's static jobs at every commit |
| `r3-10-files-2-5-6-per-commit.log` | files 2, 5, 6: tests at every commit |
| `r3-11-details.log` | `black` per patch file; removed upstream names; files 5 and 6 in detail; the two `PYTHONPATH` settings |
| `r3-12-side-effect-check.log` | nothing changed in the tracker, the mirrors, `fix-p7-fable/` or older scratch |
| `r3-13-files-3-4-9-per-commit.log` | files 3, 4 and 9 at every commit |
| `r3-14-test-030-wall-clock.log` | the two tests that depend on the wall clock |

## Round-4 Lint Re-Verification Addendum

- **Reviewer: anthropic/claude-fable-5-2** (`Fable-QA-P7-Pass2`), 7 December 2026. Work ran from
  01:42 UTC to 03:35 UTC, when this part was appended; the closing checks ran right after.
- Asked: check, read-only, the eight patch files in
  `/srv/qubes-lab/runs/post-sat-20261204/p7-live-and-stack/fix-r3-lint-and-p3/out/`, and say whether
  all 23 files and the `qubes-core-admin` `main` stack now pass. All eight checksums in
  `out/SHA256SUMS.txt` match.
- Everything above this heading is the text of rounds 1 to 3. It was not changed. Only the pointer
  under the title now names this part. The file as it was after round 3 is kept in
  `logs/review-round3.md`.
- As before: nothing ran on a live Qubes OS system, and no security impact is demonstrated. This is
  one reviewer. The fixing stage's own summary says a Gemini review of these files is still open;
  this addendum does not replace it.
- The same fixing stage also changed a commit message in `fix-p3-fable/out/`. That belongs to
  another review and is not one of the eight files. It was not looked at here.

### R4.1 Answer

**Yes. All 23 files pass. The `qubes-core-admin` `main` stack passes as a stack, in its documented
order.** Both faults that round 3 reported are fixed, and nothing that was measured here got worse.

What that "yes" covers, and what it does not:

1. **Nothing is promoted yet.** The tracker still has the round-1 bytes. The verdicts are for these
   bytes: 14 tracker files, 7 files in `fix-p7-fable/out/`, and files 5 and 6 from
   `fix-r3-lint-and-p3/out/` (table in R4.9).
2. **The six stack files in `fix-r3-lint-and-p3/out/` belong together.** `fix-p7-fable/out/` still
   holds the round-3 versions of four of them under the same names. A mix can apply cleanly and then
   not work: the round-3 `11318` under the new `11319` is accepted by `git am`, and 49 tests fail
   (R4.4).
3. **Upstream moved again while this round ran.** `qubes-core-admin-linux` `main` got a merge at
   02:03 UTC. File 5 applies on it directly and passes there. An older tracker file below file 5 in
   the documented stack no longer applies (R4.6).
4. **Not covered by "pass":**
   - the `release4.3` versions of `11317c`, `11318`, `11319` and `s5b`. They were not changed, so
     the round-3 result stands: they fail upstream's lint jobs (R3.6). File 2 sits on them and adds
     nothing to that;
   - CodeQL, which no round could run. It can matter for file 22 only (R4.5);
   - what the stack files below file 1 do. This review checked that they apply, that upstream's
     static checks and tests give the same results at every commit as on unpatched upstream (apart
     from the tests the stack adds), and what the lint fix changed in them. Their content was
     reviewed by their own stages, not here.
5. **A weak spot in this review's own method was found in this round and closed.** It concerned the
   per-commit runs of `black` and `mypy` in rounds 3 and 4. The runs were repeated in a way that
   does not have it. No result changed (R4.3).

The eight files:

| File in `fix-r3-lint-and-p3/out/` | Takes the place of | Round 3 | Round 4 |
|---|---|---|---|
| `qubes-core-admin-linux-main.patch` | file 5 | NEEDS-CHANGE (lint) | **PASS** |
| `qubes-core-admin-linux-r43.patch` | file 6 | NEEDS-CHANGE (lint) | **PASS** |
| `11317c-…-main.patch` | `core-python/`, same name | NEEDS-CHANGE (lint) | **PASS** |
| `11318-…-main.patch` | `core-python/`, same name | NEEDS-CHANGE (lint) | **PASS** |
| `11319-…-main.patch` | `core-python/`, same name | NEEDS-CHANGE (lint) | **PASS** in its place in the stack. It now needs `11318` (R4.4) |
| `qubes-core-admin-s5b-main.patch` | `saturation/s5-admin-salt-ansible-aem/`, same name | not judged (tracker file); 1 `pylint` message, 1 file for `black` | **PASS** for what was checked here (R4.3) |
| `p6-qubes-core-admin-main.patch` | `post-saturation/p6-qubesd-net-whonix/qubes-core-admin-main.patch` | PASS | **PASS**; only context lines differ |
| `pass2-qubes-core-admin-main.patch` | file 1 | PASS (tracker file) | **PASS**; the same change as the tracker's file 1 |

All eight: 20 commits, authors `faycalbaklouti` or `sisyphus-dev-ai`, one `Co-authored-by` trailer
per commit, no Windows line endings, nothing that looks like a secret. Mail headers and commit
messages are identical to those of the versions this fix started from
(`logs/r4-01-inventory.log`).

The main numbers in `fix-r3-lint-and-p3/SUMMARY.md` for these files were measured again here: the
lint results at every commit, the final tree, the test counts. They came out the same. One small
difference: for `test_005` before the fix, the summary saw no failure in 80 starts; here it failed
once in 40 (R4.3). The summary does not mention the first note of R4.4.

### R4.2 Files 5 and 6: `qubes-core-admin-linux-{main,r43}.patch`: PASS

**What changed** (`logs/r4-04-files-5-and-6.log`). In commit 1/2 of both files the line
`if not (0.0 <= progress <= 100.0):` lost its brackets. In the `main` file, `black -l80` was also
run on the new test file. Commit 2/2 is the same change as before.

**It is the same program.** For each Python file that differs from the tracker version, the syntax
tree is identical: two files on `main`, one on `release4.3`. Brackets, line breaks and the choice of
quote characters are not part of a syntax tree. The other files of the two patches have the same
content as before.

**Upstream's `lint` job at every commit** (`black -l80 --check` and `pylint` on `vmupdate`). The
numbers are exit codes:

| Branch | Unpatched upstream and the 6 commits below the file | New file, commits 1/2 and 2/2 | Tracker file (control) |
|---|---|---|---|
| `main` | `black` 0, `pylint` 0 | `black` 0, `pylint` 0 | `black` 1, `pylint` 16 |
| `release4.3` | `black` 0, `pylint` 0 | `black` 0, `pylint` 0 | `black` 0, `pylint` 16 |

`mypy` on `main` reports the same single upstream error at all nine states, also when it is run
with the type packages that upstream's job installs. `black` and `mypy` were run a second time with
empty caches at every state, for the reason given in R4.3: the same results
(`logs/r4-15-mypy-type-packages-and-empty-cache-control.log`, parts B, D4 and F1).

**Tests, with upstream's own script** (`./run-tests.sh`, in the container): exit 0 at each of the
four states that were run. On `main` 45, 45, 47 and 47 tests pass (upstream, the stack below the
file, commit 1/2, commit 2/2). On `release4.3` 24, 24, 25 and 25. The file's own tests fail on the
tree before it: 2 on `main`, 1 on `release4.3`.

Both files apply with strict `git am` on the documented stack, and also directly on upstream. The
copies in `fix-p7-fable/out/` are the same bytes.

Notes, unchanged since round 1: all four subjects start with "security", and three of the four
commits have a subject line only.

### R4.3 The `qubes-core-admin` `main` stack: PASS as a stack

Upstream `main` is still `da440b65e2`. The stack, in order: `11317a` from the tracker, then
`11317c`, `11318`, `11319`, `s5b`, `p6` and `pass2` from `fix-r3-lint-and-p3/out/`. 17 commits.

**It applies** (`logs/r4-02-core-admin-stack.log`). All seven files apply with
`git am --whitespace=error` on a fresh GitHub clone. `p6` and `pass2` in either order give the same
tree, `0ddb0d11bf59`, the one the fixing stage names. The tracker's file 1 applies on the new stack
as it is and gives that same tree. `pass2-…` in `out/` is the same change: same `git patch-id` for
both commits. Apart from commit ids and index lines, only line numbers in hunk headers differ.

**What the lint fix changed.** Compared with the stack verified in round 3 (`git range-diff`,
`logs/r4-02-range-diff-core-admin.txt`, 290 lines, read in full; the final trees side by side in
`logs/r4-02-final-tree-diff-core-admin.diff`):

- 12 of the 17 commits are the same change. Five differ.
- Six files of the tree differ; three of them are test files.
- By syntax tree (`logs/r4-07-cross-checks.log`, part D), the program differs only here:
  - `Firewall.__init__` now sets `self._expire_timer = None`, before anything can use it.
  - There is a new method `Firewall.cancel_expire_timer()`. `Firewall.close()`, `Firewall.save()`,
    `Firewall._schedule_expire()` and `NetVMMixin._cancel_firewall_timer()` call it. Each of them had
    its own copy of the same four lines before.
  - Test `test_030…` of `11318` and test `test_005…` of `11319`: the rule now expires 5 seconds
    ahead instead of 1, and the last wait runs until just after that moment.
  - One test of `11317c` has a shorter name. Its code is identical.
- Everything else is layout: wrapped lines, re-wrapped comments, blank lines. For
  `qubes/api/__init__.py`, the file `s5b` changes, the syntax tree is identical.
- `p6` differs only in context lines, which follow the re-wrapped lines of `11319`.

**No check was switched off** (same log, part D2). The comments that silence a check are the same
lines in the old and the new files. None of the eight files touches `.pylintrc`, the CI file or
another tool setting. The tree has the same number of test functions as before (1540). No skip was
added.

**Upstream's three static jobs at every commit** (`logs/r4-05-…`, `r4-05a-…`, `r4-05b-…`). The
numbers are what each file adds: `pylint` messages / files `black` would reformat / `mypy` errors.

| File | Stack verified in round 3 | New stack |
|---|---|---|
| `11317a` | 0 / 0 / 0 | 0 / 0 / 0 |
| `11317c` | 2 / 0 / 0 | 0 / 0 / 0 |
| `11318` | 8 / 1 / 0 | 0 / 0 / 0 |
| `11319` | 4 / 2 / 0 | 0 / 0 / 0 |
| `s5b`, 7 commits | 1 / 1 / 0 | 0 / 0 / 0 |
| `p6`, 4 commits | 0 / 0 / 0 | 0 / 0 / 0 |
| file 1, 2 commits | 0 / 0 / 0 | 0 / 0 / 0 |

At all 18 states of the new stack `black` exits 0 and `mypy` reports the same four upstream errors.
`pylint` reports only what it reports for unpatched upstream: five import errors for a module that
is not installed here (sphinx), and the exit code that goes with them.

Rounds 3 and 4 ran `mypy` without network, so without the type packages that upstream's job
installs. Run once more with them (`logs/r4-15-…`, parts A to C): three upstream errors, the same
three at all 18 states. The same holds for file 2 on `release4.3`.

**A weak spot in this review's own method, found and closed in this round** (`logs/r4-15-…`, parts
D to G). `black` and `mypy` remember which files they have already checked, by path, size and time.
In most per-commit runs of rounds 3 and 4, the files of every commit carried the commit's time, and
`git am` had made the 17 commits within a second or two. A file that a commit changes without
changing its size was then not read again. On this stack that happened to one file:
`qubes/devices.py`, at four states in the middle of `s5b`. So the runs were repeated with empty
caches, 67 for `mypy` and 43 for `black`: every state of this stack and of the stacks of files 5,
6 and 20, and file 2 at its own commits. No result changed. Started this way, both tools report a
fault that was put in on purpose. `pylint` keeps no such list.

**Tests, run two ways.**

With pytest, one process per module, as in round 3 (`logs/r4-06-core-admin-tests-per-commit.log`):

- No new failing test at any of the 17 commits. Passed goes from 921 to 958.
- The 150 test ids that cannot pass in this container are the same on unpatched upstream and at the
  last commit.
- At every state, every module result equals the round-3 result.
- Each file's own tests fail on the tree before it and pass with it: 2 for `11317a`, 11 for
  `11317c`, 7 for `11318`, 4 for `11319`, 7 and 3 for the two commits of file 1.

With upstream's own runner, `./run-tests`, which no earlier round used
(`logs/r4-08-upstream-test-runner.log`; what stands in for what is in R4.8):

| State | Tests run | Failures | Errors | Skipped |
|---|---|---|---|---|
| unpatched upstream | 1177 | 5 | 17 | 126 |
| after `11317a` | 1179 | 5 | 17 | 126 |
| after `11317c` | 1190 | 5 | 17 | 126 |
| after `11318` | 1199 | 5 | 17 | 126 |
| after `11319`, each commit of `s5b` and of `p6`, and file 1 commit 1/2 | 1204 | 5 | 17 | 126 |
| after file 1 commit 2/2 | 1207 | 5 | 17 | 126 |

- The runner's error list has the same 22 entries at all 18 states. They are there on unpatched
  upstream, so they do not come from a patch. Most are plainly the container: no loop devices, a
  missing helper program, a missing library.
- The runner starts 30 tests that the stack adds.
- Its coverage data shows that every statement of `cancel_expire_timer()`, of `Firewall.__init__`
  and of `_cancel_firewall_timer()` was run.

**The timer itself.** Eight reviewer tests say what the expiry timer has to do
(`logs/tests/r4_test_probe_firewall_timer.py`; results in `logs/r4-06-…`, parts 5 and 6). It must
survive the constructor. A second save and a clone must replace it, not add a second one. `close()`,
the qube's clean-up and a save without expiring rules must cancel it. After it fires, the next one
must be set. In offline mode there is none. One of the eight tests asks for the new public method.

- On the round-3 stack 7 pass. The one that asks for the new method fails, as it must.
- On the new stack all 8 pass, after `11319` and at the last commit.
- The tests notice a fault put in on purpose. 149 tests pass on the unchanged tree: four upstream
  test modules (firewall, disposable qubes, their templates, networking) plus these 8. Of them, 92
  fail when `cancel_expire_timer()` does nothing, and 61 fail when `__init__` sets the attribute
  after loading instead of before.

**The two wall-clock tests** (`logs/r4-06-…`, part 8; `logs/tests/r4_test_probe_wall_clock.py`).

- Started 997 ms into a second, `test_030` failed in 3 of 3 rounds on the round-3 stack, and in 0 of
  3 on the new one.
- `test_005` failed once in 40 starts on the round-3 stack (at 999.0 ms), and in 0 of 40 on the new
  one.
- With a rule 5 seconds ahead, such a test can fail only if the process stands still for 4 seconds
  at that point. Each of the two tests now takes about 5 seconds. Upstream's own slowest test takes
  6.
- Both test modules ran 10 times in a row without a failure.

**`s5b` and `p6`.** Neither brings tests. For `p6` the P6 stage's separate test file gives the same
result as in round 3: 6 of 7 fail before `p6`, 1 after, and that one tests an item the stage
dropped. For `s5b` this review has no test that fails before its commits and passes after. What was
checked for `s5b`: it applies, the static jobs are clean and no test fails newly at each of its
seven commits, and its one changed commit is a re-wrapped line.

### R4.4 Notes on the stack files

None of these changes a verdict under the rule of section 2. The first one matters for promotion and
for sending the files upstream.

- **`11319` now needs `11318` to work, and `git am` does not say so**
  (`logs/r4-09-files-applied-alone.log`; `logs/r4-11-…`, part B).
  - The new `11319` calls `cancel_expire_timer()`. Only `11318` defines it.
  - `11317c` plus the new `11319`, without `11318`: applies with strict `git am`. Then 40 tests fail
    with `'Firewall' object has no attribute 'cancel_expire_timer'`, and 35 more end in an error.
    The round-3 `11319` in the same position: 114 tests pass.
  - The same happens with the round-3 `11318` under the new `11319`, which is what a partial
    promotion would give: applies, 49 tests fail.
  - In the documented order nothing is wrong: 123 tests pass.
  - Apart from that, since the rebase of round 3 the `main` version of `11319` does not apply at
    all without `11317c` (R4.7, item 1).
  - The tracker's `core-python/README.md` says of its patches that each "applies cleanly … both
    standalone and in combined repository series". For the `main` version of `11319` this is no
    longer so. `11317c`, `11318` and `s5b` still apply alone on upstream, and `11318` alone passes
    its tests.
  - This follows from the fix that round 3 suggested (one method to cancel the timer). It is fine
    for a stack. If `11318` and `11319` go upstream as two pull requests, the second has to be based
    on the first and say so. Suggested: one sentence in the message of `11319`, and the README
    sentence corrected.
- **Code that can no longer run once `11319` is applied** (from reading; the coverage data agrees).
  In `Firewall.save()`, `11319` calls `_schedule_expire()` and then sets `nearest_expire = False`.
  The two conditions at the end of `save()` can then never be true. So the older timer set-up behind
  them, and the callback `_expire_rules()` it names, cannot be reached in the final tree. Upstream's
  runner ran the 14 statements of that block after `11318`, and none of them after `11319` or at
  the last commit. `p6` still edits that callback. This was already so in the round-3 files; the
  lint fix did not cause it. One of the four calls of the new method is inside that block. An
  upstream reviewer will probably ask for the block to be removed.
- **Comments that silence a check.** The lines that the six stack files add carry 19 of them, the
  same 19 before and after the lint fix. 13 are `unused-argument`, mostly on event handlers, whose
  arguments the caller fixes; upstream's own code has 163 of these outside the tests. The other
  six: two `broad-except` and one `protected-access` in `11319`, one `no-member` in `p6`, one
  `type: ignore` and one `noqa` in file 1. The `protected-access` one is
  `self.firewall._on_expire_timer()` in `qubes/vm/mix/net.py`. It is a different line from the
  access to the timer that round 3 reported in that file; that one is gone. Upstream has 36
  `protected-access` comments in its own code outside the tests.
- **Lines longer than 80 characters** remain among the lines the stack adds: four lines of XML test
  data in `qubes/tests/firewall.py` (`11319`), two comments in `qubes/tests/ext_admin.py`
  (`11317a`), and the line with the `protected-access` comment (84 characters). No upstream check
  reports them. Upstream's `pylint` settings leave these two test files out, `pylint` did not count
  the comment that addresses it, and `black` does not break strings or comments. The fixing stage's
  summary lists those that are in its files.
- `11318` adds a public method. Its commit message does not mention it.
- In `qubes/tests/firewall.py`, `11319` puts `import contextlib` above the licence header. `black`
  accepts that with a blank line after it. Upstream may ask to move the line.
- The test that was renamed in the `main` version of `11317c` keeps its old name in the
  `release4.3` version.
- The two other tests of `11319` that use the clock set a rule 2 seconds ahead and wait 2.5
  seconds. That leaves at least one second before the rule runs out and half a second after. They
  passed at each of the four start points tried, on both stacks.

### R4.5 Checks that earlier rounds had left open

To answer "do all pass", the items that rounds 1 to 3 listed as not done were taken up.

- **Upstream's own test runner for `qubes-core-admin`.** Rounds 1 to 3 used pytest. Round 1 wrote
  that the runner could not be started. It can be. The results for `main` are in R4.3.
- **File 2 on `release4.3` with that runner** (`logs/r4-11-…`, part A). 1001 tests on unpatched
  `release4.3`, 1026 on the stack below the file, 1026 and 1029 at its two commits. 5 failures and
  17 errors at all four states, the same 22 entries. Round 1 had seen three tests of the file fail
  in a one-process pytest run on this branch. With upstream's runner they pass.
- **A round-1 note is now measured, not only read.** Upstream's runner starts none of the 7 tests in
  `qubes/tests/test_security_hardening.py`, the test file that files 1 and 2 add. It does start
  their 3 tests in `qubes/tests/vm/mix/net.py`. Files 1 and 2 keep PASS: nothing fails, and their
  commit messages say nothing about tests. But 7 of their 10 tests do not run in upstream's CI.
  Smallest fix: make them methods of a test class and add the module to the list in
  `qubes/tests/__init__.py`.
- **Upstream's `./run-tests` for `qubes-core-agent-linux`, files 3 and 4**
  (`logs/r4-12-core-agent-upstream-runner.log`). 39 tests before the file and 52 at its last commit,
  on both branches. The error list is the same before and after: 5 entries on `main`, 7 on
  `release4.3`. On `main` the build step of that script stops at a missing header, with and without
  the file.
- **The `bandit` job of the Whonix-side repositories** (`logs/r4-10-bandit-whonix-side.log`), with
  the bandit version that job installs (1.6.2).
  - File 22 changes the one Python file of its repository. The job's command exits 0 with 0 issues
    on upstream, at each commit below the file, and with the file.
  - File 21 does not change the one Python file of its repository.
  - The repository of file 23 has no Python file and no such job.
- **`mypy` as upstream's jobs run it,** with the type packages they install: R4.2 and R4.3.
- **Still not run: CodeQL.** It can matter for file 22 only (`replace-ips`). The CodeQL jobs of the
  other two repositories analyse Python files and workflow files (file 21's repository) or workflow
  files only (file 23's). Files 21 and 23 change neither kind.

### R4.6 Upstream moved again

40 branch heads were compared with GitHub (`logs/r4-07-…`, part B). Four moved since round 3, in
two repositories: in each, `main` and a `master` branch that points to the same commit
(`logs/r4-13-upstream-moved-after-round-3.log`).

- **`qubes-core-admin-linux` `main`: `7a6f1dd943` to `062c87ba0d`.** Merged at 02:03 UTC on
  7 December, after this round had made its clone. Upstream now checks the two size limits in
  `qfile-dom0-unpacker.c` itself.
  - File 5 changes none of the files that moved. It applies on today's head directly, and also after
    `pciback`. Lint job on today's head: `black` 0 and `pylint` 0 on upstream and at both commits.
    Tests: 45, 47 and 47 pass. Its two tests fail without its code.
  - The documented stack no longer applies there. The tracker's
    `saturation/s5-admin-salt-ansible-aem/qubes-core-admin-linux-s5b-main.patch` fails at its first
    commit, which changes the file that upstream has just changed. That file is not one of the 23 and
    not one of the eight. It needs a rebase, or that commit can go if upstream's change covers it.
    Not judged here.
  - `release4.3` did not move. File 6 is on today's head.
- **`qubes-app-linux-split-gpg2` `main`: `506ed5d5d1` to `80df0ec02c`.** Upstream changed one
  file, its integration tests. File 19 applies. The files it changes have the same content as on
  the old base. `pylint` 10.00/10 and `mypy --strict` clean on upstream and at both commits.
  Upstream's `./run-tests.sh --coverage` exits 0 with 27, 34 and 34 tests.

`qubes-core-admin` `main` did not move. The stack of R4.3 is on today's head.

### R4.7 Corrections and additions to rounds 1 to 3

The earlier text is left as it was.

1. **R3.4 and R3.7, "the rebase is right".** True for the stack. Not said then, because not
   checked: since that rebase the `main` version of `11319` does not apply without `11317c`.
   Upstream removed an import that `11319` has to put back, right next to a line that `11317c`
   adds. `11317c` still applies alone; `11319` does not.
2. **R3.4, "Smallest fix".** It suggested one method to cancel the timer. It did not say that this
   ties `11319` to `11318`. The fixing stage did what was suggested.
3. **R3.4 did not notice the unreachable block** that `11319` leaves in `Firewall.save()` (R4.4). It
   was in the files then.
4. **Round 1, section 5 and `logs/62-…`**: "upstream's runner could not be started in the test
   container". That was this review's set-up, not the container. The real libvirt module was
   imported where upstream's CI uses its stand-in.
5. **Round 1, section 5, `release4.3`.** The three tests of file 2 that failed in a one-process
   pytest run do not fail with upstream's runner (R4.5).
6. **R3.10, "Not done", and the last row of the table in R3.5.** Upstream's runner for
   `qubes-core-admin` and `bandit` for files 21 and 22 are done now. The repository of file 23 has
   no `bandit` job. CodeQL is still open.
7. **R3.8.** Files 5 and 6 are PASS again, with the new bytes.
8. **R3.4, R3.5 and R3.6, the per-commit numbers for `black` and `mypy`** (`logs/r3-06-…`,
   `logs/r3-09-…`). They were measured with the method that has the weak spot described in R4.3.
   Run again with empty caches in this round, where one of the 23 files or the `main` stack depends
   on them: the results stand. Not run again: the round-3 stack itself, which the new stack
   replaces, and the `release4.3` stack below file 2 at its other states.

### R4.8 What this round did and did not do

Kinds of evidence, as in section 8:

- **Real programs, stand-in surroundings.** Every test run of this round: pytest and upstream's own
  runners, in a Fedora 41 container without network. Stand-ins: upstream's own for libvirt and
  qubesdb (`test-packages`); the `qubes-linux-utils` libraries built from source in round 1, for the
  agent; and, for `./run-tests` of `qubes-core-admin`, an `lvm` command that reports "no logical
  volumes" in the form real LVM prints (compared with real `lvm` on the build host). Without it that
  runner cannot load its test list. The same surroundings for every tree; unpatched upstream is the
  control.
- **Static tools.** `pylint` 4.1.5, `black` 26.10.1 and `mypy` 2.4.1 from the round-1 environment;
  `mypy` 2.4.1 once more in a second environment with upstream's type packages; `bandit` 1.6.2
  unpacked from the Ubuntu 24.04 packages that the Whonix job installs. Not upstream's CI images.
  Unpatched upstream is the control in every table. `black` and `mypy` results were confirmed with
  empty caches (R4.3).
- **Syntax-tree comparison** (Python's `ast`). It shows that two files are the same program. It does
  not see comments.
- **Apply checks** with strict `git am` on fresh clones.
- **Reading only**, where marked.
- **Carried over** from rounds 1 to 3, for bytes that did not change.

On the machine:

- **Clones.** Eight repositories fresh from GitHub. Every work tree is an independent copy: 0
  `alternates` files, 0 hard-linked objects. The agent trees and the trees of file 20 were read from
  this review's own round-3 clones with `git archive`.
- **Check for side effects** (`logs/r4-14-side-effect-check.log`). Since the first command of this
  round, no file changed in the tracker (its `.git` included), in the lab mirrors, in
  `fix-p7-fable/` or in `fix-r3-lint-and-p3/`. Scratch and logs of rounds 1 to 3 were only read.
- **Seen, not caused by this round** (same log).
  - Eight files in this review's round-1 scratch are dated 00:46:39 UTC on 7 December, an hour
    before this round began. They are pytest cache files below `logs/scratch/venv/`. The fixing
    stage writes that it used that tool environment as a second check, and the time lies inside its
    working hours. Its list of written places does not name them. The tools themselves are intact:
    2666 package files match the hashes recorded when they were installed.
  - Two lab mirrors (`qubes-core-qrexec`, `qubes-core-vchan-xen`) have a `FETCH_HEAD` file from
    6 December 21:38 UTC: a `git fetch` by another session between rounds 3 and 4. No object file
    is new.
- **Runs that were repeated.**
  - Upstream's runner needed three starts: without an `lvm` command it loaded nothing; with one
    that prints nothing it failed to parse; the third start is the one used. The first two outputs
    are kept in `logs/scratch4/upstream-runner/`.
  - One reviewer test was wrong at first. It read the timer attribute directly, and before the lint
    fix that attribute does not exist until a timer is set. So it failed on the round-3 stack for a
    reason that has nothing to do with the stack. The first result and the corrected run are both in
    `logs/r4-06-…`.
  - The static checks were run a second time with empty caches (R4.3). Both sets of results are in
    the logs.
- **Written:** this part and the pointer; `logs/review-round3.md`; `logs/r4-*` (21 files); three
  programs in `logs/tests/` (`r4_*`); `logs/scratch4/`, under 0.1 GB after clean-up, with the
  scripts that made the logs.
- **Processor:** two jobs at a time at most; a few short single commands overlapped a running job.
  **Containers:** rootless, `--rm`, no network.
- **Network:** `git clone`, `git fetch` and `git ls-remote` from github.com; two workflow files from
  raw.githubusercontent.com; eight Ubuntu packages fetched with `apt-get download` and unpacked into
  scratch; `mypy`, three type packages and what they depend on from PyPI, into an environment
  inside scratch that was removed again afterwards. Nothing was installed on the host.
- **Local workstation:** one directory of its own, `/tmp/opencode/fable-qa-p7-r4/` (under 300 KB),
  removed at the end.

Not done:

- no live test, no package build, no QEMU build or run;
- CodeQL;
- upstream's CI images. Tool versions there differ from the ones used here;
- the `release4.3` versions of `11317c`, `11318`, `11319` and `s5b`: not fixed by the fixing stage.
  `black` still names the same four files on that stack (`logs/r4-15-…`, part F2). `pylint` was not
  run on it again;
- no review of what `11317a`, `11317c`, `11318`, `11319`, `s5b` and `p6` do, beyond the points in
  R3.4, R4.3 and R4.4;
- no change to any patch file, nothing rebased, nothing promoted.

### R4.9 All 23 files, verdict as of this addendum

"Tracker" means the file in the tracker, same bytes as in round 1. The two `out/` directories are
`fix-p7-fable/out/` and `fix-r3-lint-and-p3/out/`. Nothing in them is in the tracker yet.

| # | File | Bytes judged | Verdict |
|---|---|---|---|
| 1 | `qubes-core-admin-main.patch` | tracker | PASS; applies on the new stack as it is. Note: 7 of its 10 tests do not run in upstream's CI (R4.5) |
| 2 | `qubes-core-admin-r43.patch` | tracker | PASS; the same note |
| 3 | `qubes-core-agent-linux-main.patch` | tracker | PASS |
| 4 | `qubes-core-agent-linux-r43.patch` | tracker | PASS |
| 5 | `qubes-core-admin-linux-main.patch` | `fix-r3-lint-and-p3/out/` | **PASS** (was NEEDS-CHANGE); applies directly on today's upstream |
| 6 | `qubes-core-admin-linux-r43.patch` | `fix-r3-lint-and-p3/out/` | **PASS** (was NEEDS-CHANGE) |
| 7 | `qubes-core-admin-addon-whonix-main.patch` | tracker | PASS |
| 8 | `qubes-core-admin-addon-whonix-r43.patch` | `fix-p7-fable/out/` | PASS |
| 9 | `qubes-core-libvirt-main.patch` | tracker | PASS |
| 10 | `qubes-core-libvirt-r43.patch` | `fix-p7-fable/out/` | PASS |
| 11 | `qubes-mgmt-salt-dom0-update.patch` | tracker | PASS |
| 12 | `qubes-app-linux-gpg-sign-main.patch` | tracker | PASS |
| 13 | `qubes-core-qubesdb-pass2-main.patch` | `fix-p7-fable/out/` | PASS |
| 14 | `qubes-core-qubesdb-pass2-r43.patch` | `fix-p7-fable/out/` | PASS |
| 15 | `01b-qubes-gui-agent-xen-hvm-stubdom-main.patch` | `fix-p7-fable/out/` | PASS with notes |
| 16 | `02-qubes-vmm-xen-stubdom-linux-s2.patch` | `fix-p7-fable/out/` | PASS with notes |
| 17 | `qubes-desktop-linux-manager-main.patch` | `fix-p7-fable/out/` | PASS |
| 18 | `qubes-app-linux-split-gpg-main.patch` | tracker | PASS |
| 19 | `qubes-app-linux-split-gpg2-main.patch` | tracker | PASS; still applies and passes on today's upstream |
| 20 | `qubes-app-linux-usb-proxy-main.patch` | tracker | PASS |
| 21 | `anon-gw-anonymizer-config.patch` | tracker | PASS |
| 22 | `qubes-whonix.patch` | tracker | PASS; CodeQL not run |
| 23 | `whonix-firewall.patch` | tracker | PASS |

23 PASS, 0 NEEDS-CHANGE. The notes that rounds 1 to 3 attached to the PASS files still apply. The 12
files that round 3 verified in `fix-p7-fable/out/` have not changed since.

### R4.10 For the promotion step

- **Files 5 and 6:** take them from either `out/` directory. They are the same bytes.
- **The six stack files:** take all six from `fix-r3-lint-and-p3/out/`, together. Do not take
  `11317c`, `11318`, `11319` or `p6` from `fix-p7-fable/out/`: those are the round-3 versions under
  the same names.
- **Names.** `p6-qubes-core-admin-main.patch` replaces
  `post-saturation/p6-qubesd-net-whonix/qubes-core-admin-main.patch`.
  `pass2-qubes-core-admin-main.patch` is a refreshed copy of file 1,
  `post-saturation/pass2-unified/qubes-core-admin-main.patch`. File 1 can also stay as it is.
- **Text that goes out of date:** the `SHA256SUMS.txt` of four tracker folders; the sentence about
  applying "standalone" in `core-python/README.md`; the READMEs of `pass2-unified/` and
  `p6-qubesd-net-whonix/`, which name the old base `afb19463` for the `main` files.
- **Left to do, outside the eight files:** the `release4.3` versions of `11317c`, `11318`, `11319`
  and `s5b` (lint); `qubes-core-admin-linux-s5b-main.patch` on today's upstream (R4.6).
- The tracker's `check_index.py` pins none of the replaced files by checksum. This is from reading
  it; it was not run.

### R4.11 Round-4 logs

| Log | Subject |
|---|---|
| `r4-01-inventory.log` | the eight files: checksums, what each replaces, what differs from the round-3 input, hygiene; `fix-p7-fable/out/` |
| `r4-02-core-admin-stack.log`, `r4-02-range-diff-core-admin.txt`, `r4-02-final-tree-diff-core-admin.diff` | input and new stack, both orders, file 1 on the new stack, mixed stacks, commit-by-commit comparison |
| `r4-03-clones.log` | upstream heads of the fresh clones; container image |
| `r4-04-files-5-and-6.log`, `r4-04-range-diff-core-admin-linux-{main,r43}.txt` | files 5 and 6: apply, old against new, syntax trees, lint job and tests at every commit |
| `r4-05-core-admin-lint-per-commit.log` | `pylint`, `black`, `mypy` at every commit of the new stack |
| `r4-05a-…`, `r4-05b-…` | the same on the round-3 stack; one against the other |
| `r4-06-core-admin-tests-per-commit.log` | pytest at every commit; tests before and with each file; repeat runs; P6 tests; timer tests; faults put in on purpose; mixed tree; wall clock |
| `r4-07-cross-checks.log` | tracker bytes, upstream heads, changed definitions, switched-off checks, unreachable code, promotion table |
| `r4-08-upstream-test-runner.log` | upstream's `./run-tests` at every commit of the new stack; coverage of the timer code |
| `r4-09-files-applied-alone.log` | each stack file alone on upstream, three generations |
| `r4-10-bandit-whonix-side.log` | the `bandit` job for files 21 to 23 |
| `r4-11-runner-release4.3-and-files-alone.log` | upstream's runner for file 2; tests of files applied without the ones before them |
| `r4-12-core-agent-upstream-runner.log` | upstream's `./run-tests` for files 3 and 4 |
| `r4-13-upstream-moved-after-round-3.log` | files 5 and 19 on today's upstream |
| `r4-14-side-effect-check.log` | nothing changed in the tracker, the mirrors or the two fix directories; what was found changed in this review's own scratch |
| `r4-15-mypy-type-packages-and-empty-cache-control.log` | parts A to C: `mypy` with the type packages upstream's jobs install (main stack, file 5, file 2). Parts D to G: `mypy` and `black` once more with empty caches at every state; which earlier runs this concerns |

## Round-5 Addendum: qubes-core-admin-linux-s5b-main.patch

- **Reviewer: anthropic/claude-fable-5-2** (`Fable-QA-P7-Pass2`), 7 December 2026. Work ran from
  04:45 UTC to 05:15 UTC, when this part was appended; the closing checks ran right after.
- Asked: verify, read-only, the one rebased file
  `fix-r3-lint-and-p3/out/qubes-core-admin-linux-s5b-main.patch` (3 commits, sha256
  `fc21b8088cdb0e83c7d030bf89ac5f953f9c5c320af0bf997941bb284cc8003c`) on upstream
  `qubes-core-admin-linux` `main` `062c87ba0d`. It answers R4.6.
- This file is not one of the 23. R4.9 stays as it is: 23 PASS. The other eight files in that
  folder still have the bytes that round 4 verified.
- Everything above this heading is the text of rounds 1 to 4, unchanged; only the pointer under the
  title names this part. The file as it was after round 4 is kept in `logs/review-round4.md`.
- As before: nothing ran on a live Qubes OS system, no security impact is demonstrated, and this is
  one reviewer. The Gemini review of this file is still open.

### R5.1 Verdict: NEEDS-CHANGE (text only)

**The rebase is correct, and the code passed every check that was run. One half-sentence in the
message of commit 2/3 is not true.** The rebase did not touch that commit. The tracker's `main` and
`release4.3` versions of the file have the same sentence.

- **What is wrong.** Commit 2/3 says the old script "failed zvol_id (echoing 0) for p10+". By the
  OpenZFS source, `zvol_id` does not fail on a partition node. Run with a stand-in written after
  that source, the old script ends with an error for partition 10 and above and prints nothing. By
  the udev rule, the safe default then stays. So the exposure the message describes existed for
  partitions 1 to 9 only (R5.4).
- **Smallest fix.** Reword that sentence, in this file and in the tracker's
  `qubes-core-admin-linux-s5b-r43.patch`. For example: "… echoed 0 for partitions p1 to p9,
  overriding … For p10 and above it asked zfs about `<dataset>-part<N>`, failed, and left the
  default in place, also for zvols that are not Qubes volumes."
- **For the promotion step.** Replacing the tracker's file with this one is an improvement either
  way. The tracker's version no longer applies on upstream, and it has the same sentence. With this
  file the documented stack (`pciback`, this file, file 5) applies on today's upstream again. One
  line of `saturation/s5-admin-salt-ansible-aem/SHA256SUMS.txt` changes.

### R5.2 The rebase: correct

(`logs/r5-01-inventory.log`, `logs/r5-02-apply-and-compare.log`; `logs/r5-02-range-diff-s5b.txt`,
96 lines, read in full)

- **Base.** Upstream `main` was `062c87ba0d` at the start and at the end of this round.
- **It applies** with `git am --whitespace=error` on a fresh GitHub clone: alone, in the documented
  stack, and in three other orders. Each stack with all three files gives tree `0285ab495154`, the
  one the fixing stage names. The tracker's version stops at its commit 1/3, as R4.6 said.
- **Commits 2/3 and 3/3** are the same changes with the same messages, byte for byte.
- **Commit 1/3** keeps author, date and trailer. Its subject and message are new.
  - What was kept: the function `prepare_creds_return_uid()` is the same text after the tracker's
    1/3 on the old base and after the rebased 1/3. Every changed line of the new commit is in the
    old one.
  - What was dropped: the check of `UPDATES_MAX_BYTES` and `UPDATES_MAX_FILES`. Upstream commit
    `cfea834` now does that itself.
  - Dropping it loses no check. 20 values for each of the two variables were given to the real
    program in five builds. No value that the tracker's version refused is accepted now. Upstream
    is stricter in 4 of the 40 cases: it also refuses values above 2^63 - 1. The value `0`, "no
    limit", is still accepted.
  - The new message is accurate. The upstream commit it names exists with that subject and is part
    of `062c87ba0d`. Unpatched upstream refuses negative, non-numeric and out-of-range values, as
    the message says.
- **Hygiene.** 3 commits, author `faycalbaklouti`, one `Co-authored-by` trailer each, no Windows
  line endings, no trailing blanks, nothing that looks like a secret, no lab names in the messages.

### R5.3 Upstream's checks and behaviour at every commit

13 states: unpatched upstream, the 3 `pciback` commits, the 3 commits of this file, the 2 of file 5;
and the file alone on upstream (`logs/r5-04-build-and-behaviour.log`, `logs/r5-05-static-jobs.log`,
`logs/r5-06-clang-and-end-to-end.log`).

| Check | Result |
|---|---|
| `make -C dom0-updates` with upstream's Makefile (`-Wall -Wextra -Werror`), the command of the package build | exit 0, no compiler output, at all 13 states |
| the same C file with `-fsanitize=address,undefined`; clang 19 and its analyzer | builds without output; 0 sanitizer reports in 243 runs; no clang warning |
| upstream's lint job (`black -l80`, `pylint` on `vmupdate`) and `mypy` | `black` 0, `pylint` 0, the same single upstream `mypy` error, at all 13 states; empty tool caches every time |
| upstream's `./run-tests.sh` | exit 0 at all 13 states: 45 tests, 47 once file 5 is applied |

The file changes nothing below `vmupdate/`, so the last two rows only show that nothing moved there.

What each commit changes, before and after:

- **1/3, user name.** 27 names were given to the function directly and to the real program.
  - Before: 20 are accepted, 14 of them as uid 0. Among those 14 are the empty name, a name that
    does not exist, `0abc`, `+0` and `4294967296`. A name that begins with another number went to
    that number: `12x` to uid 12.
  - After: 6 are accepted (`root`, `nobody`, `0`, `00`, `65534`, `12`), each with the same uid as
    before. The other 21 are refused.
  - End to end, with upstream's packer feeding the real unpacker: before, a file sent under the
    user name `''` arrives owned by uid 0. After, the unpacker refuses and no file is written.
    Valid names deliver the file with the right owner, before and after.
- **2/3, zvol partitions.** With stand-ins for `zvol_id` and `zfs` at the paths the script uses:
  before, `/dev/zd0p1` of a Qubes volume gives 0. After, the script asks about the parent volume
  and gives 1. A partition of a volume that is not a Qubes volume gives 0.
- **3/3, `cpu-microcode-info`.** With a made-up `cpuinfo`: before, `KeyError: 'cpu family'` for
  each of four CPUs with a model number below 5. After, a normal table row.
- **The s5b stage's own three tests**, file byte for byte: 3 fail before this file, then 2, then 1,
  then all three pass.

Fifteen statements of section 4 of `fix-r3-lint-and-p3/SUMMARY.md` were measured again and came out
the same (`logs/r5-07-cross-checks.log`, part A).

### R5.4 The sentence in commit 2/3

The message says: "zvol_is_qubes_volume echoed 0 for p[0-9]$ and failed zvol_id (echoing 0) for
p10+, overriding 11-qubes-ignore-zvol-devices.rules' default QUBES_IS_PART_OF_QVM_POOL=1 and
exposing Qubes zvol partitions to dom0 udev probing if partition nodes appear."

- **The first half is true.** Line 15 of the old script prints 0 for a name that ends in `p` and
  one digit. Run here: `/dev/zd0p1` and `/dev/zd0p9` give 0 before the commit.
- **The second half is not.** The source of OpenZFS `zvol_id` was read in five versions (0.8.6,
  2.1.16, 2.2.7, 2.3.0, master). For a partition node it prints `<dataset>-part<N>` and exits 0.
  That is how OpenZFS's own udev rule makes the `/dev/zvol/…-part<N>` links.
- **What the old script then does** (run here with a `zvol_id` stand-in written after that source,
  and a `zfs` stand-in that fails for a dataset that does not exist): for `/dev/zd0p10` and
  `/dev/zd0p12` it prints nothing and exits 1. `zfs list` fails for the name with `-part<N>`, and
  the script runs under `set -e`.
- **What udev makes of that** (from reading the three rules; udev was not run): the program's
  output replaces the default 1 only if the program exits 0. So for partition 10 and above the
  default stayed: treated as a Qubes volume, not probed. That held for volumes that are not Qubes
  volumes too. The commit does change these cases, but not in the way its message says.
- **Where the sentence comes from.** The s5b stage's test uses a `zvol_id` stand-in that fails on
  every partition node. With that stand-in the old script does print 0 for p10+ (also run here).
- **Why this is NEEDS-CHANGE and not a note.** Rule 2 of section 2. Round 1 gave the same verdict
  to a message that describes something the code does not do (section 3.4). Here the message
  describes an exposure, for one class of devices, that the old code did not have.
- **How sure this is.** It rests on reading source and on the real script with stand-ins. This
  machine has no ZFS module and no zvol; real `zvol_id`, `zfs` and udev were not run.

### R5.5 Notes

None of these changes the verdict.

- **Commit 1/3 is hardening.** From reading: the only caller in the repository,
  `qubes-receive-updates`, passes its own numeric uid. The program is installed setuid root for
  group `qubes`, and it accepts `root` and `0` before and after. So the commit removes a silent
  fall-back to root for a wrong name. It takes nothing away from a caller who names root on purpose.
- In 1/3, the added `errno = 0;` in front of `getpwnam()` is never read. Harmless; upstream may ask
  to drop the line.
- The rebased file also applies on the old base `7a6f1dd943`. Its commit 1/3 no longer touches the
  lines that upstream changed.
- Upstream's `release4.3` does not have `cfea834`. So the tracker's `…-s5b-r43.patch` rightly
  keeps its limit part and was rightly not rebased.
- clang stops at upstream's own Makefile flags (`-pie` while only compiling), with and without the
  file. Upstream builds with gcc. Without that one flag clang reports nothing.

### R5.6 What this round did and did not do

Kinds of evidence, as in section 8:

- **Real programs, stand-in surroundings.** Fedora 41 container (image `61888e0ce0b1`), offline,
  root only inside the container's own user namespace. The two libraries the unpacker needs were
  built from `qubes-linux-utils` `main` `caf6beb0f4`. The unpacker and the packer are built by
  upstream's Makefiles. A reviewer shim prints the arguments of `setuid()` and `set_size_limit()`
  and changes nothing; a reviewer harness calls the one function. Stand-ins: `zvol_id`, `zfs`, a
  `cpuinfo` file.
- **Static tools.** `pylint` 4.1.5, `black` 26.10.1, `mypy` 2.4.1 from the round-1 environment, a
  fresh copy and empty caches for every state. `mypy` ran without upstream's type packages this
  time; R4.2 showed the same single error with them.
- **Apply checks** with strict `git am` on fresh clones. **Reading only:** the OpenZFS source, the
  udev rules, the caller and the spec file.

On the machine:

- Three repositories fresh from GitHub; 0 `alternates` files, 0 hard-linked objects.
- Since the first command of this round, no file changed in the tracker, the lab mirrors,
  `fix-p7-fable/`, `fix-r3-lint-and-p3/` or the s5b stage's folder. Scratch and logs of rounds 1 to
  4 were only read (`logs/r5-08-side-effect-check.log`).
- Repeated runs. The build-and-behaviour run: in the first, the leak check of the test build
  failed after the function had changed uid, and that was counted as a refusal; the first log is
  kept as `logs/r5-04a-…`. The short clang run, to print clang's message. And two report scripts
  (`r5-01`, `r5-07`) whose first versions filled a few cells from the wrong lines; their logs were
  written again.
- Written: this part and the pointer; `logs/review-round4.md`; `logs/r5-*` (11 files); two
  programs in `logs/tests/` (`r5_*`); `logs/scratch5/` (under 0.1 GB) with the scripts.
- Two jobs at a time at most. Containers rootless, `--rm`, no network. Network use: `git clone` and
  `git ls-remote` from github.com; six source files of OpenZFS from raw.githubusercontent.com.
- Local workstation: one directory of its own, `/tmp/opencode/fable-qa-p7-r5/`, removed at the end.

Not done: no live test; no package build; no real ZFS, zvol or udev; the `release4.3` file was not
tested again; no change to any patch file, nothing promoted.

| Log | Subject |
|---|---|
| `r5-01-inventory.log` | checksums, the file against the tracker's version, hygiene, upstream heads |
| `r5-02-apply-and-compare.log`, `r5-02-range-diff-s5b.txt`, `r5-02-unpacker-tracker-1of3-vs-rebased-1of3.diff` | apply in five orders, control, commit-by-commit comparison, what 1/3 kept and dropped |
| `r5-03-clones.log` | the two other clones, container image |
| `r5-04-build-and-behaviour.log`, `r5-04a-…-first-run.log` | build at every state; user names; limits; zvol script; `cpu-microcode-info`; the stage's tests; `./run-tests.sh` |
| `r5-05-static-jobs.log` | `black`, `pylint`, `mypy` at every state |
| `r5-06-clang-and-end-to-end.log` | clang; one file through upstream's packer and the real unpacker |
| `r5-07-cross-checks.log` | the fixing stage's numbers; every statement of the three messages; OpenZFS files read; promotion facts |
| `r5-08-side-effect-check.log` | nothing changed where this review must not write |

## Round-6 Final Addendum: s5b-main & s5b-r43 PASS

- **Reviewer: anthropic/claude-fable-5-2** (`Fable-QA-P7-Pass2`), 7 December 2026. Work ran from
  06:05 UTC to 06:25 UTC, when this part was appended; the closing checks ran right after.
- Asked: verify, read-only, the two files in `fix-r3-lint-and-p3/out/` in which the message of
  commit 2/3 was reworded after R5.1:
  - `qubes-core-admin-linux-s5b-main.patch`, for upstream `main` `062c87ba0d`, sha256
    `1bfd375d4d0d9cab8e14a3662a5f509062aa7d42fecce1aeab16f8ce32041cf9`;
  - `qubes-core-admin-linux-s5b-r43.patch`, for upstream `release4.3` `261db2ec53`, sha256
    `7fdee2ad4dea900260e7d1c39408f6fb87d76c584af19c68d5575a0769f335b5`.
- Neither file is one of the 23. R4.9 stays as it is: 23 PASS. The other eight files in that
  folder still have the bytes that round 4 verified.
- Everything above this heading is the text of rounds 1 to 5, unchanged; only the pointer under the
  title names this part. The file as it was after round 5 is kept in `logs/review-round5.md`.
- As before: nothing ran on a live Qubes OS system, no security impact is demonstrated, and this is
  one reviewer. The Gemini review of these two files is still open.

### R6.1 Verdict: PASS for both files

**Both files pass.** The sentence that R5.1 named is corrected in both, and nothing else changed.
The `release4.3` file was checked in full in this round for the first time.

| File | Made from | What changed | Tree of its documented stack | Verdict |
|---|---|---|---|---|
| `…-s5b-main.patch` | the file of round 5 (`fc21b8088cdb`) | one paragraph of the message of commit 2/3 | `0285ab495154`, as in round 5 | **PASS** |
| `…-s5b-r43.patch` | the tracker's file (`63525d8cddbb`) | the same paragraph | `99040eee6748`, as with the tracker's file | **PASS** |

"PASS" is the verdict of section 2: the code builds and does what the file says, no wrong statement
was found in a commit message or code comment, and every commit passes upstream's checks on its own.

### R6.2 Only the sentence changed

(`logs/r6-01-inventory.log`, `logs/r6-02-apply-and-compare.log`; both range-diff files, 22 lines
each, read in full)

- **Byte for byte**, each file against the file it was made from: three `From <commit id>` lines
  and the one paragraph differ (5 old lines, 7 new). Nothing else.
- **Code.** All three diffs of each file are byte-identical to before. The tree is the same at
  every commit. For `main`, all 8 commits of the documented stack have the trees round 5 tested.
- **Text.** The messages of 1/3 and 3/3, all subjects, authors, dates and trailers are unchanged.
- **The new paragraph** is the same in both files. It is the wording of R5.1, with the two parts
  R5.1 left out filled in from the old text, and nothing more.
- **Both apply** with `git am --whitespace=error` on fresh GitHub clones: in the documented stack
  (`pciback`, the file, then file 5 or file 6), alone, and in two other orders.
- **Hygiene.** No Windows line endings, no trailing blanks, no lab names, nothing that looks like a
  secret. The old wording ("p10+", "failed zvol_id") is gone from both.

### R6.3 The new sentence is true

(`logs/r6-04-build-and-behaviour.log`, parts Z and 5; `logs/r6-07-cross-checks.log`, parts B and G)

Round 5 had only a stand-in for `zvol_id`. This round built the real OpenZFS `zvol_id` from its
source (master and 2.2.7) and ran it. A reviewer shim gives the kernel's answer for three made-up
volumes; what `zvol_id` prints is its own code.

| What the message says | Result |
|---|---|
| "echoed 0 for partitions p1 to p9" | True. The old script prints 0 for `/dev/zd0p1` and `/dev/zd0p9` |
| "For p10 and above it asked zfs about <dataset>-part<N>" | True. Real `zvol_id` prints `tank/qubes/vm-work-private-part10` for `/dev/zd0p10` and exits 0. The old script hands that name to `zfs` |
| "failed" | True. The old script then prints nothing and exits 1. `zfs` is a stand-in here; real `zfs` exits 1 for a name it cannot open (its source, read) |
| "and left the default in place" | From reading. The udev manual says the `PROGRAM` key "is true if the program returns successfully"; a rule whose key is not true does nothing, so the value set by the rule before it stays. udev was not run |
| "also for zvols that are not Qubes volumes" | True. The same happens for `/dev/zd1p15` of a volume without the Qubes property |
| the two parts that did not change | True, as in R5.4 |

After the commit, on both branches, each partition node that was tried gives 1 if its volume is a
Qubes volume and 0 if it is not, below and above partition 10. The script and the udev rules are
the same files on `main` and `release4.3`.

### R6.4 The `release4.3` file, checked in full

13 states: unpatched `release4.3`, the 3 `pciback` commits, the 3 commits of the file, the 2 of
file 6; and the file alone (`logs/r6-04-…`, `logs/r6-05-static-jobs.log`).

| Check | Result on `release4.3` |
|---|---|
| `make -C dom0-updates` with upstream's Makefile (`-Wall -Wextra -Werror`) | exit 0, no compiler output, at all 13 states |
| upstream's lint job (`black -l80`, `pylint` on `vmupdate`); this branch has no `mypy` job | `black` 0, `pylint` 0, at all 13 states |
| upstream's `./run-tests.sh` | exit 0 at all 13 states: 24 tests, 25 once file 6 is applied |
| the C file with `-fsanitize=address,undefined`; clang 19 and its analyzer | 0 sanitizer reports in 189 runs; no clang warning |

- **1/3, user name.** The same results as on `main` for all 27 names: 20 accepted before, 14 of
  them as uid 0; 6 after, each with the same uid as before. The function is the same text on both
  branches.
- **1/3, limits.** Upstream's `release4.3` does not have `cfea834`, so this file keeps its own
  check. Before, `-1` becomes 18446744073709551615, and an empty value or `abc` becomes 0, which
  means no limit. After, 26 of 40 cases are refused; `0` and plain numbers up to 2^64 - 1 pass.
- **1/3, its statements.** "0 means no limit": measured with the real library. With a file limit of
  1 the second file is refused; with 0 both arrive. "`qvm-backup-restore --ignore-size-limit` passes
  `UPDATES_MAX_BYTES=0` and `UPDATES_MAX_FILES=0`": true, from reading `qubes-core-admin-client`
  `release4.3` (`logs/r6-06-limit-zero-and-callers.log`).
- **2/3 and 3/3.** The same code and the same results as on `main`.
- **End to end**, upstream's packer into the real unpacker: before, a file sent under the user
  name `''` arrives owned by uid 0. After, it is refused. Valid names work as before.
- **The s5b stage's three tests**: 3 fail before the file, then 2, then 1, then all three pass.

The `main` file went through the same programme again on its new bytes. The results are those of
R5.3.

### R6.5 Notes

None of these changes a verdict. The notes of R5.5 still apply to both files.

- **The two branches now check the limits differently.** `main` relies on upstream's check, which
  refuses values above 2^63 - 1. `release4.3` has the file's own check, which accepts up to
  2^64 - 1. If upstream brings `cfea834` to `release4.3`, this file needs the rebase `main` got.
- **A second caller.** R5.5 named the one caller inside the repository. `qubes-core-admin-client`
  also runs the unpacker, for a backup that is restored from another qube. From reading: it passes
  its own numeric uid, and limits that are plain non-negative numbers. Both checks accept those.
- **For the promotion step.** Both files replace the tracker's files of the same names in
  `saturation/s5-admin-salt-ansible-aem/`. Two lines of that folder's `SHA256SUMS.txt` change. The
  `main` file goes together with file 5; the tracker's `main` version no longer applies upstream.

### R6.6 What this round did and did not do

- **Real programs, stand-in surroundings.** Fedora 41 container (image `61888e0ce0b1`), offline,
  root only inside the container's own user namespace. Libraries built from `qubes-linux-utils`
  `main` `caf6beb0f4` and `release4.3` `252cbdb345`. Unpacker and packer built by upstream's
  Makefiles. Real `zvol_id` built from OpenZFS source with a stub header that defines the three
  constants it needs. Stand-ins: the kernel's answer to `zvol_id`, `zfs`, a `cpuinfo` file. The
  reviewer programs of round 5 again.
- **Static tools.** `pylint` 4.1.5, `black` 26.10.1, `mypy` 2.4.1 from the round-1 environment, a
  fresh copy and empty caches for every state. `mypy` without upstream's type packages (R4.2).
- **Reading only:** the kernel side of the ioctl and `zfs list` in the OpenZFS source, the udev
  rules and manual, the callers in `qubes-core-admin-client`.
- **On the machine.** Three repositories fresh from GitHub; 0 `alternates` files, 0 hard-linked
  objects. Since the first command of this round, no file changed in the tracker, the lab mirrors,
  `fix-p7-fable/`, `fix-r3-lint-and-p3/` or the s5b stage's folder. Scratch and logs of rounds 1 to
  5 were only read (`logs/r6-08-side-effect-check.log`). Two jobs at a time at most; containers
  rootless, `--rm`, no network. Network use: `git clone` and `git ls-remote` from github.com, 18
  OpenZFS source files from raw.githubusercontent.com.
- **Written:** this part and the pointer; `logs/review-round5.md`; `logs/r6-*` (10 files); one
  program in `logs/tests/` (`r6_zvol_shim.c`); `logs/scratch6/` (under 0.1 GB) with the scripts.
  Local workstation: one directory of its own, `/tmp/opencode/fable-qa-p7-r6/`, removed at the end.
- **Repeated:** no build or test run. Two report scripts (`r6-03`, `r6-07`) were run again after
  their first versions looked under a wrong file name or picked a wrong line; their logs were
  written again.
- **Not done:** no live test; no package build; no real ZFS module, zvol or udev; no change to any
  patch file; nothing promoted.

| Log | Subject |
|---|---|
| `r6-01-inventory.log` | checksums; each file against the file it was made from; the new paragraph; hygiene; upstream heads |
| `r6-02-apply-and-compare.log`, `r6-02-range-diff-m.txt`, `r6-02-range-diff-r.txt` | apply in four orders per branch; trees; commit-by-commit comparison; trees of round 5 |
| `r6-03-clones-and-sources.log` | the other clones; OpenZFS files fetched; what was read in them |
| `r6-04-build-and-behaviour.log` | real `zvol_id`; then per branch: build at every state, user names, limits, zvol script, `cpu-microcode-info`, the stage's tests, `./run-tests.sh`, clang, end to end |
| `r6-05-static-jobs.log` | `black`, `pylint`, `mypy` at every state, both branches |
| `r6-06-limit-zero-and-callers.log` | what the limit value 0 does in the library; who passes it |
| `r6-07-cross-checks.log` | the fixing stage's numbers; every statement of the messages; upstream's checks in one table; promotion facts; the udev manual |
| `r6-08-side-effect-check.log` | nothing changed where this review must not write |

## Round-7 Addendum: 8 December Upstream HEAD Rebases

- **Reviewer: anthropic/claude-fable-5-2** (`Fable-QA-P7-Pass2`), 8 December 2026. Work ran from 03:10 UTC to
  about 05:00 UTC.
- Asked: verify, read-only, the six patch files that were rebased today because upstream moved: four in
  `rebase-dec08/out/` and two in `rebase-qubes-manager/out/`.
- **This part is a summary.** The full text with all tables is
  `verify-fable-rebase-dec08/review.md`; the logs, scripts and reviewer tests are in that folder.
- Everything above this heading is the text of rounds 1 to 6, unchanged. The pointer under the title was
  not edited either, so it does not name this part. R4.9 stays as it is: none of the six is one of the 23.
- As before: nothing ran on a live Qubes OS system, no security impact is demonstrated or claimed, and this
  is one reviewer. The Gemini review of these files is separate.

### R7.1 Verdicts

**All six rebases are correct. Four files: PASS. Two files: NEEDS-CHANGE (author line only).** The two are
the `qubes-manager` files. Their code and their rebase are fine; their author lines are byte for byte those
of the tracker's files.

| # | File | Applies on | SHA-256 | Tree after it | Verdict |
|---|---|---|---|---|---|
| 1 | `rebase-dec08/out/qubes-core-qubesdb-r43.patch` | `qubes-core-qubesdb` `release4.3` = `main` = `v4.3.4` = `ec6e82998c` | `657011c156bf707f53ec0c019ac715293a06654b83a1b261301415f9de439f6f` | `4816265eeed7acb9d781f53c608d92ce7fe80dd3` | **PASS** (with notes) |
| 2 | `rebase-dec08/out/qubes-core-qubesdb-pass2-r43.patch` | the same, after file 1 | `53f9fe7dd96e696818a07d9e50643ee3394780c065f98a278c74739458231740` | `965390ac32aa77c29e09e4fd0213a96a4a7f46a9` (end of the stack) | **PASS** (with notes) |
| 3 | `rebase-dec08/out/qubes-core-admin-s5b-main.patch` | `qubes-core-admin` `main` `73933dd1f5`, after `11317a`, `11317c`, `11318`, `11319` | `9802242dd6935e66e2830a13c12f41fe10b8402c1d9726a7f202310c503766cb` | `5010f1fc103e9b7815b20e540b367f05c2dd0db5` | **PASS** (with notes) |
| 4 | `rebase-dec08/out/p6-qubes-core-admin-main.patch` | the same, after file 3 | `3141482082b80acd077a0ce783f8563b4286f417a739eacd10e06d4693b664d3` | `2e2738dbbe4a55ce95bcb2b1437b41a44208eae1`; with the unchanged `pass2` file after it `035f75e8fb0cbb97202c27917614012c8bbd6ea4` (end of the stack, in either order of `p6` and `pass2`) | **PASS** (with notes) |
| 5 | `rebase-qubes-manager/out/frontiers/qubes-manager-main.patch` | `qubes-manager` `main` `55a87fe7ae` | `d3c07ef0451e46f6a2dddec9ad4ea0c50df53303f61646e087769d9288adeea6` | `3e20d782ecef8a7ccfb347f5dd4411bd8f834a5b` | **NEEDS-CHANGE** (author line only) |
| 6 | `rebase-qubes-manager/out/saturation/s4-dom0-wm-gui/qubes-manager-main.patch` | the same, after file 5 | `9ead174cd1b3e212382f70271f42e389b8760f9be9e2bcfac47c5d90b891397c` | `c60c200445db2fcc522b513c93385a97035147ef` (end of the stack) | **NEEDS-CHANGE** (author line only) |

### R7.2 The two author lines

- File 6: `Qubes Security Audit <audit@qubes-os.local>`. This is the line of section 3.5, for which round 1
  gave the same verdict to another file of the same folder. It is **unchanged from the tracker**: header and
  message are byte for byte the same in tracker commit `2bc39bd` and in the file under review.
- File 5: `Qubes Security Lab <qubes-security-lab@users.noreply.github.com>`. The address has the form of a
  GitHub no-reply address, and GitHub has no account of that name (API and profile page answer 404). Also
  unchanged from the tracker. This review had not judged this line before; round 1 only counted it.
- Smallest fix: re-author the one commit of each file and export again, as was done for
  `qubes-desktop-linux-manager-main.patch` after round 1. The `release4.3` twins carry the same lines.
- Replacing the tracker's `main` files with these two is an improvement either way: the tracker's
  `frontiers` file no longer applies on upstream, and the author lines are the same as today.

### R7.3 What was checked

- **Apply.** `git am --whitespace=error` on fresh GitHub clones of `ec6e82998c`, `73933dd1f5` and
  `55a87fe7ae`; `git diff --check` and `git show --check` for all 25 commits of the three stacks: no output.
  The old files no longer apply on the new heads, and the new ones do not apply on the old bases.
- **Same change as before.**
  - Files 1 and 2 are the reviewed `main` files, commit for commit (`=` six times, same `git patch-id`).
  - Files 3 and 4: 15 of the 17 commits of the stack are `=`. Commit 2/7 of file 3 differs in two context
    lines. Commit 2/4 of file 4 is the hand-merged one.
  - File 6 is `=`. File 5 differs in the one hand-merged hunk.
- **The two hand-merged places keep both sides.**
  - `notify_failed_startup()` (file 4): the patch's reason text is made first, then upstream's escaping of
    non-ASCII characters is applied to it. Upstream's new test passes at all 23 states. Of 16 reviewer tests,
    8 fail before commit 2/4 and all pass after. On the old stack, which lacks upstream's escaping, 9 fail.
  - The "Restore error!" handler (file 5): upstream's `OSError` and its two reset lines are kept, and the
    patch's literal text is kept. Of 13 reviewer tests, 4 fail on upstream and all pass with the file. With
    the tracker's old file on the old base 11 fail.
- **Compiler, sanitizers, upstream's checks.**
  - `qubes-core-qubesdb`: build with `-Wall -Wextra -Werror` and sanitizers fails on upstream (12 errors
    with gcc, 11 with clang) and is clean from commit 1/2 of file 1 on. Upstream's Makefiles build with
    0 warnings on seven toolchains (gcc 12.2 to 16.2.1), on six of them also with the distribution's
    package build flags.
  - `qubes-core-admin`, 23 states: `pylint` 0 messages and 10.00/10, `black -l80` clean, `mypy` adds
    nothing; upstream's `./run-tests` has the same 23 failing entries at every state, upstream included.
  - `qubes-manager`, 3 states: `pylint qubesmanager` 10.00/10; upstream's tests 422 passed, 1 skipped.
- **Fails before, passes after,** at every commit of every file; the numbers are in section 3.4 of the full
  text. New in this round: two real `qubesdb-daemon` processes joined by `libvchan-socket`. Three kinds of
  malformed message are acted on before file 2 and refused after it. 35 of the 45 result lines are the same
  before and after, among them every line for normal use.
- **Messages and trailers.** 19 commits, one `Co-authored-by: sisyphus-dev-ai` trailer each. Messages are
  byte for byte those of the versions the files replace (files 1 and 2: of their `main` twins).

### R7.4 Notes (they change no verdict)

- File 1, commit 2/2: the message names `sanitize_hdr()`. No such function exists; it is `verify_hdr()`.
  What the sentence says about the daemon is true (measured). The reviewed s6 `main` file has the same
  sentence, and round 2 did not notice it.
- File 2 must be applied after file 1; alone it applies, but its tests do not build. Nothing in the
  repository runs its tests.
- File 3: commit 2/7 alone makes a duplicate assignment at the same moment end in an `AssertionError`;
  commit 6/7 repairs it. The file as a whole is right.
- File 6 must not be used without file 5.
- Files 1 and 2 have the names of the tracker's `r43` files, which are the only versions for `v4.3.3` trees.
  Keep those under another name.

### R7.5 Outside the six files

- **The unchanged `pass2-qubes-core-admin-main.patch` adds `qubes/tests/test_security_hardening.py` without
  a line in `rpm_spec/core-dom0.spec.in`.** Upstream's spec lists every Python file (133 listed, 133
  installed); with that file 134 are installed. An RPM build normally stops there. No package was built;
  two lists were compared. Rounds 1 to 4 did not look at the spec.
- The fuzzing result in `rebase-dec08/SUMMARY.md` carries no weight: upstream's harness, as shipped, stops
  at the first header and parses nothing. A reviewer variant that does parse found nothing in 150 seconds
  on upstream and after both files.

### R7.6 Limits, and one side effect

- No live test, no package build, no Windows build, no start of a qube through libvirt and Xen.
- **Side effect:** the inventory script of this round ran `git status` in the tracker, in `tracker-stage`
  and in the 124 lab mirrors without `GIT_OPTIONAL_LOCKS=0`, which changed the time of their `.git`
  directories at 03:11:51 UTC. No file changed; `HEAD`, status and diffs are the same before and after.
  It is the same slip as in round 1.
- Written: `verify-fable-rebase-dec08/` and this addendum. Temporary clones and one temporary container
  image were removed at 04:28 UTC.

## Round-8 Addendum: Re-Authored qubes-manager Patches PASS

- **Reviewer: anthropic/claude-fable-5-2** (`Fable-QA-P7-Pass2`), 8 December 2026, 05:05 to 05:55 UTC.
- Asked: check, read-only, that the four `qubes-manager` files in `rebase-qubes-manager/out/` were
  re-authored (by the fix stage, at 04:48 UTC) and that nothing else in them changed.
- **This part is a summary.** The full text is the Round-2 addendum at the end of
  `verify-fable-rebase-dec08/review.md`. The logs and scripts (`r2-*`) are in that folder.
- Everything above this heading is unchanged. **This addendum replaces the two NEEDS-CHANGE verdicts of
  R7.1** (files 5 and 6).
- As before: one reviewer, not the Gemini review. Nothing ran on a live Qubes OS system. No security
  impact is demonstrated or claimed.

### R8.1 Verdict

**All four files: PASS.** In each file only line 1 (the commit id) and line 2 (the author) differ from the
file it replaces. The author is now `faycalbaklouti <faycalbaklouti@users.noreply.github.com>` in all four.

| File in `rebase-qubes-manager/out/` | Applies on | SHA-256 | Tree after it | Verdict |
|---|---|---|---|---|
| `frontiers/qubes-manager-main.patch` | `main` `55a87fe7ae` | `5b3bd6ef3826643cd8203136844c871af9e019a319ac1cd14d300881061099ed` | `3e20d782ecef8a7ccfb347f5dd4411bd8f834a5b` | **PASS** |
| `saturation/s4-dom0-wm-gui/qubes-manager-main.patch` | the same, after the file above | `9653fbaf27390550595c30d62943c098d2b47c7a57ff5cd4a1bbda98392b29a8` | `c60c200445db2fcc522b513c93385a97035147ef` (end of the stack) | **PASS** |
| `frontiers/qubes-manager-r43.patch` | `release4.3` `15f8d8e193` (`v4.3.25-1`) | `632be6dc571d26c6fbef35d97bd66c1213bbcc26daf5672d8fc00573ab06d2ff` | `56dfa644da410168b61f51a6080389109e308c5e` | **PASS** |
| `saturation/s4-dom0-wm-gui/qubes-manager-r43.patch` | the same, after the file above | `841133043d1efdb250c7a4a38673dfebe8953e0c8bdca9da021e11ba23b4d03b` | `5e43de682497dcc1af4bb330634168332a42c8f1` (end of the stack) | **PASS** |

### R8.2 What was checked

- **Bytes.** `diff` of old and new file names lines 1 and 2 and no other; from line 3 on the files are
  byte for byte the same. `git patch-id --stable` is unchanged for all four.
- **Apply.** `git am --whitespace=error` on a fresh GitHub clone, old and new files side by side: no
  complaint, the same trees. For `main` these are the trees tested in round 7 (R7.1).
- **Commits.** The commit objects differ only in the name and the address of the author. Author dates,
  messages and the one `Co-authored-by: sisyphus-dev-ai` trailer of each are unchanged.
- **The author line** is the one the tracker's record of 30 November names. GitHub shows the commits of the
  project's public repository that carry it under the account `faycalbaklouti`.
- **The two `release4.3` files** are new to this review. They make the same change as the `main` files,
  apart from the one hunk where `main` has upstream's newer code. On `release4.3`: upstream's lint job is
  clean at all three states; of the 80 lab tests 50 fail before the files and all pass after them.

### R8.3 Notes (they change no verdict)

- **Upstream's test job on `release4.3` aborts in about one run in five here, with or without the files**
  (2 of 9 runs at each of the three states; `QThread: Destroyed while thread is still running`, after a
  test that starts a thread and does not wait for it). Every run that finishes passes all 395 tests. One
  failed run of this job says nothing about the files.
- `rebase-qubes-manager/SUMMARY.md` still lists the four old checksums and the old author of the s4 file.
- The notes of R7.4 on the two files stand: the s4 file must not be used without the frontiers file.
- Written: `logs/r2-*` and `scripts/r2*` in `verify-fable-rebase-dec08/`, and the two addenda. Temporary
  clones and one temporary container image were removed at 05:47 UTC. No side effect this time: the
  tracker, `tracker-stage` and the mirrors are as they were, their `.git` directory times included.
