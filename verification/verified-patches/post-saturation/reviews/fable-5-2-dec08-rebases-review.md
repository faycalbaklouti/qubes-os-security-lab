> **Published copy.** Copied on 8 December 2026. This is the full `claude-fable-5-2` review (Rounds 1–2) of the six patch files rebased for the 8 December 2026 upstream heads and the four re-authored `qubes-manager` patch files (summarized in Rounds 7–8 of [`fable-5-2-p7-pass2-and-rebases-review.md`](fable-5-2-p7-pass2-and-rebases-review.md)). Source: the lab run directory `verify-fable-rebase-dec08/review.md` (SHA-256 `9f4103a0175fe6b7475ff3945701e82884421a16059e0cb4d4e8268408144df8`). Only these changes were made: public lab IP addresses and cloud instance IDs were replaced by placeholders, and links to files outside this repository were turned into plain text or re-pointed to the same file in this repository. Paths under `/srv/qubes-lab/` name lab directories that are not published.

# Round 7: independent check of six patch files rebased for the upstream heads of 8 December 2026

- **Reviewer: anthropic/claude-fable-5-2** (role name in this project: `Fable-QA-P7-Pass2`), 8 December 2026.
  Work ran from 03:10 UTC to about 05:00 UTC on the lab build machine (`aws`).
- **Asked:** check, read-only and with a sceptical eye, the six patch files that two rebase stages made today:
  four in `rebase-dec08/out/` and two in `rebase-qubes-manager/out/`. For each file: strict apply on a fresh
  upstream clone; whether it is still the same change as the version reviewed before; compiler and sanitizer
  runs; upstream's own checks; tests that fail before the file and pass after; commit messages and trailers.
- **This is the result of one reviewer.** It does not stand in for the separate Gemini review that the
  project rules ask for.
- **Nothing here ran on a live Qubes OS system.** No dom0 was contacted. Package freshness of the lab was not
  checked. No security impact is demonstrated or claimed by anything in this document. Section 6 says what
  kind of evidence each result is.
- PASS and NEEDS-CHANGE mean what section 2 of `verify-fable-p7/review.md` says: NEEDS-CHANGE is given for
  code that does not work, for a factually wrong statement (in a commit message, a code comment or an author
  line), or for a commit that fails upstream's checks on its own. The kind is written next to the verdict.
- One unintended side effect of this review (directory times only, no content) is reported in section 7.

## 1. Verdicts

**All six rebases are correct.** Each file applies with `git am --whitespace=error` on a fresh GitHub clone
of the named upstream commit, and the two stacks for which the rebase stage names a final tree end in that
tree. Each file makes the same change as the version that was reviewed before, apart from the places where upstream changed the same lines. In the two
places that were merged by hand, upstream's new behaviour and the patch's change are both present, and there
is a test for each that fails without it.

**Four files: PASS. Two files: NEEDS-CHANGE (author line only).** The two are the `qubes-manager` files.
Their code and their rebase are fine. Their author lines name identities that do not exist, and this review
gave NEEDS-CHANGE for one of these two lines in round 1 (section 3.5 of `verify-fable-p7/review.md`). Both
lines are byte for byte those of the tracker's files, so the rebase did not bring them in.

| # | File | Rebase | Verdict | Main reason |
|---|---|---|---|---|
| 1 | `rebase-dec08/out/qubes-core-qubesdb-r43.patch` | correct | **PASS** (with notes) | The same two commits as the reviewed `main` file. Build with warnings as errors: fails on upstream, clean after commit 1/2. Client test: 0 of 5 before commit 2/2, 5 of 5 after. |
| 2 | `rebase-dec08/out/qubes-core-qubesdb-pass2-r43.patch` | correct | **PASS** (with notes) | The same four commits as the reviewed `main` file. Its tests: 2, 5, 7 and 10 pass at the four commits; each commit's new tests fail on the commit before. Two real daemons: three kinds of malformed message are acted on before and refused after. |
| 3 | `rebase-dec08/out/qubes-core-admin-s5b-main.patch` | correct | **PASS** (with notes) | Only context lines moved. Lint clean and upstream's test runner unchanged at all 7 commits. 31 targeted tests: 20 fail before the file, all 31 pass after. |
| 4 | `rebase-dec08/out/p6-qubes-core-admin-main.patch` | correct | **PASS** (with notes) | The hand-merged function keeps upstream's escaping and the patch's reason text. Upstream's new test passes at every state. 16 reviewer tests: 8 fail before commit 2/4, 16 pass after, in both orders of the stack. |
| 5 | `rebase-qubes-manager/out/frontiers/qubes-manager-main.patch` | correct | **NEEDS-CHANGE** (author line only; code and rebase are fine) | Author is `Qubes Security Lab <qubes-security-lab@users.noreply.github.com>`. GitHub has no account of that name. Unchanged from the tracker. |
| 6 | `rebase-qubes-manager/out/saturation/s4-dom0-wm-gui/qubes-manager-main.patch` | correct | **NEEDS-CHANGE** (author line only; code and rebase are fine) | Author is `Qubes Security Audit <audit@qubes-os.local>`, the line of round 1, section 3.5. Unchanged from the tracker. |

### 1.1 Checksums, bases and trees

| # | SHA-256 of the file | Commits | Applies on | Tree after this file |
|---|---|---:|---|---|
| 1 | `657011c156bf707f53ec0c019ac715293a06654b83a1b261301415f9de439f6f` | 2 | `qubes-core-qubesdb` `release4.3` = `main` = `v4.3.4` = `ec6e82998c4a86d99ad7bd0ba1173a75c0029ba9` | `4816265eeed7acb9d781f53c608d92ce7fe80dd3` |
| 2 | `53f9fe7dd96e696818a07d9e50643ee3394780c065f98a278c74739458231740` | 4 | the same commit, after file 1 | `965390ac32aa77c29e09e4fd0213a96a4a7f46a9` (end of this stack) |
| 3 | `9802242dd6935e66e2830a13c12f41fe10b8402c1d9726a7f202310c503766cb` | 7 | `qubes-core-admin` `main` `73933dd1f5c4ae1669eae84835cf20afbd75ed29`, after `11317a`, `11317c`, `11318`, `11319` | `5010f1fc103e9b7815b20e540b367f05c2dd0db5` |
| 4 | `3141482082b80acd077a0ce783f8563b4286f417a739eacd10e06d4693b664d3` | 4 | the same commit, after file 3 | `2e2738dbbe4a55ce95bcb2b1437b41a44208eae1` |
| 5 | `d3c07ef0451e46f6a2dddec9ad4ea0c50df53303f61646e087769d9288adeea6` | 1 | `qubes-manager` `main` `55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b` | `3e20d782ecef8a7ccfb347f5dd4411bd8f834a5b` |
| 6 | `9ead174cd1b3e212382f70271f42e389b8760f9be9e2bcfac47c5d90b891397c` | 1 | the same commit, after file 5 | `c60c200445db2fcc522b513c93385a97035147ef` (end of this stack) |

The `SHA256SUMS.txt` files in the two `out/` folders match these values. The six files had the same
checksums at the end of the review as at the start (`logs/00-inventory.log`, `logs/90-side-effect-check.log`).

**The whole `qubes-core-admin` stack** on `73933dd1f5` (17 commits; `logs/20-ca-apply-and-compare.log`):

| Order | File | From | SHA-256 | Tree after it |
|---:|---|---|---|---|
| 1 | `11317a-qubes-core-admin-tag-created-vm-with-main.patch` | tracker, unchanged | `103fe9be80cdf19676c9c80743ddb687e12d5ca7afa0e1d6d21bbeed0d1693b9` | `83201e4d1262c3f430511bcae5e2f5d5225bee10` |
| 2 | `11317c-qubes-core-admin-duplicate-ip-firewall-main.patch` | `fix-r3-lint-and-p3/out/`, unchanged | `d89805d56058834768e78c7308f7ad04ee886964a4531eabdc698dd540aa5720` | `d560fe497833a224969540a97dcb2b2db68fc9cf` |
| 3 | `11318-qubes-core-admin-dispvm-firewall-main.patch` | the same folder, unchanged | `6cd965cc5286c7997845d5fd113ad468b40bfeb9fad6d38f398039a57f855e96` | `9ce94741cc57a61f262c3114073b8c5753be8a1c` |
| 4 | `11319-qubes-core-admin-firewall-expire-reload-main.patch` | the same folder, unchanged | `1c044eb49e0352dd3f06c41aa96e756a3e9d178865e7798b6de278a29d663eec` | `8d2b8cb5b97c61588ae1b645b6c88d1df417ae9c` |
| 5 | `qubes-core-admin-s5b-main.patch` | **file 3 of this review** | `9802242d…766cb` | `5010f1fc103e9b7815b20e540b367f05c2dd0db5` |
| 6 | `p6-qubes-core-admin-main.patch` | **file 4 of this review** | `31414820…664d3` | `2e2738dbbe4a55ce95bcb2b1437b41a44208eae1` |
| 7 | `pass2-qubes-core-admin-main.patch` | `fix-r3-lint-and-p3/out/`, unchanged | `a3fb116f068b2771d9d33b8d6894893b4992ea7742fee960690889ab2bce892a` | **`035f75e8fb0cbb97202c27917614012c8bbd6ea4`** (end of this stack) |

With `pass2` before `p6` the trees are `8dcafd428c7746fa641675beb4bdc1d0a528857e` after `pass2` and again
`035f75e8fb0cbb97202c27917614012c8bbd6ea4` at the end. The five unchanged files apply with line offsets only.
A fresh export of them would differ from the files on disk in `@@` and `index` lines and nothing else
(`logs/46-regenerate-and-compare.log`).

## 2. The two files that need a change (author line only)

### 2.1 What is wrong

| File | Author line | What was checked |
|---|---|---|
| 5, `frontiers/qubes-manager-main.patch` | `Qubes Security Lab <qubes-security-lab@users.noreply.github.com>` | The address has the form of a GitHub account's no-reply address. GitHub has no account `qubes-security-lab`: the API and the profile page both answer 404 (04:25 UTC). The project's two accounts, `faycalbaklouti` and `sisyphus-dev-ai`, answer 200. |
| 6, `saturation/s4-dom0-wm-gui/qubes-manager-main.patch` | `Qubes Security Audit <audit@qubes-os.local>` | `.local` is not a mail domain, and the name reads like an official body of the Qubes project. This is the same line as in round 1, section 3.5. |

Anyone who applies these files with `git am` gets a commit under that name (`logs/47-author-lines.log`).

**Both lines are unchanged from the tracker.** For each file, the whole mail header and message (author,
date, subject, text, trailer) is byte for byte the same in tracker commit `2bc39bd`, in the tracker-stage
copy, in `rebase-qubes-manager/orig/` and in the file under review. The author dates are unchanged too
(3 December 16:53:28 and 4 December 13:48:19, both +0000). The `release4.3` twins of both files, which were
not changed today and are not part of this review, carry the same two lines.

### 2.2 Why this is NEEDS-CHANGE and not a note

- Round 1 gave NEEDS-CHANGE (author line only) to `qubes-desktop-linux-manager-main.patch` for exactly the
  line of file 6. Round 2 passed that file after it was re-authored. Round 1 also said that the other files
  of `saturation/s4-dom0-wm-gui/` have the same line and were outside that review. File 6 is one of them
  and is inside this one.
- Round 5 gave NEEDS-CHANGE (text only) for a wrong sentence that a rebase had not touched. So "it was
  already there" does not change the verdict in this review; it only changes who has to act.
- The line of file 5 was never judged by this review. Round 1 counted it (64 commits in the tracker) and did
  not look into it. This round checked whether the account exists. It does not. An author line that names an
  account which does not exist is the same kind of defect as the line of file 6.
- The tracker's own record of 30 November
  (`verification/adversarial-review/second-pass/patch-evidence/authorship/summary.md`) says that every commit
  of the fix branches of nine repositories, `qubes-manager` among them, "is now authored and committed by
  `faycalbaklouti <faycalbaklouti@users.noreply.github.com>`". The two files were written after that date,
  on 3 and 4 December, with other author lines.

Not tested: whether GitHub would show such commits under an account that somebody registers later with the
name `qubes-security-lab`.

### 2.3 Smallest fix, and what it means for promotion

- **Smallest fix.** Re-author the one commit of each file (as was done for
  `qubes-desktop-linux-manager-main.patch` between rounds 1 and 2) and export the two files again. Nothing
  else has to change. The same applies to the two `release4.3` twins.
- **Replacing the tracker's `main` files with these two is an improvement either way.** The tracker's
  `frontiers/qubes-manager-main.patch` no longer applies on upstream `main` (it stops at
  `qubesmanager/restore.py:203`), and both tracker files have the same author lines. So promotion as it is
  makes nothing worse than it is today. The verdict says only that the author lines still have to be put
  right before the files are sent anywhere.
- **For the project owner to decide:** 64 patch files of the tracker carry the `Qubes Security Lab` line and
  21 carry the `audit@qubes-os.local` line (section 5, item 3). If "Qubes Security Lab" is the name the
  project wants to publish under, the address should be one the project holds.

## 3. The checks that were asked for

### 3.1 Strict apply, whitespace, trees

(`logs/10-qdb-apply-and-compare.log`, `logs/20-ca-apply-and-compare.log`, `logs/30-qm-apply-and-compare.log`,
`logs/01-clones-and-upstream-heads.log`)

- **Clones.** Five repositories fresh from GitHub at 03:13 UTC (three more later, for helper code and for
  upstream's CI definitions): no `alternates` file, no local mirror used.
  `git ls-remote` gave the three expected heads then and again at 04:11 UTC
  (`logs/91-upstream-heads-at-the-end.log`): `qubes-core-qubesdb` `release4.3` = `main` = `v4.3.4` =
  `ec6e82998c`; `qubes-core-admin` `main` = `73933dd1f5`; `qubes-manager` `main` = `55a87fe7ae`.
- **Apply.** All six files apply with `git am --whitespace=error` in their place in the stack. The trees are
  those of section 1.1. `rebase-dec08/SUMMARY.md` names the same two final trees (`965390ac32aa`,
  `035f75e8fb0c`). `rebase-qubes-manager/SUMMARY.md` names no tree; the two commit ids it gives are those in
  the `From ` lines of files 5 and 6.
- **Whitespace.** `git diff --check` over each whole stack and `git show --check` for each of the 25 commits
  (6 + 17 + 2): no output. No conflict marker in any final tree. No file mode changed. New files: the three
  test files of file 2 (mode 100644), and one test file of the unchanged `pass2` file.
- **The files are what `git format-patch` writes.** Each of the six was exported again from the commits as
  applied here. Apart from the commit ids in the `From ` lines, no line differs (`logs/46-…`).
- **Controls.** The versions reviewed before still give their known trees on their old bases:
  `0ddb0d11bf59401fda4a0b15d8d174d173531dff` for the `qubes-core-admin` stack on `da440b65e2`,
  `775f76b92c7a236a27340b42ff5266c78d75e745` for the two `qubes-core-qubesdb` `main` files on `ec67cc96a3`,
  `08290d8c4be0abe3692a56ec5a28e3f849d6ba95` for the old `r43` files on `v4.3.3`.
- **The old files really no longer apply, and the new ones do not apply on the old bases.**

  | Tried | Result |
  |---|---|
  | old `s5b` file on `73933dd1f5` | stops at commit 2/7, `qubes/ext/pci.py:431` |
  | old `p6` file on `73933dd1f5` after the new `s5b` | stops at commit 2/4, `qubes/vm/qubesvm.py:1483` |
  | new `s5b` or new `p6` on `da440b65e2` | stop at the same two commits |
  | tracker's `frontiers/qubes-manager-main.patch` on `55a87fe7ae` | stops at `qubesmanager/restore.py:203`. It still applies on the two merges before the last one, so pull request 477 is what broke it |
  | new `frontiers` file on `d7d1016` | stops at the same place |
  | old `11322`, s6 and `pass2` `r43` files on `ec6e82998c` | none applies |
  | new s6 `r43` file on `v4.3.3` | stops at commit 2/2, `client/qdb-client.c:577` |

### 3.2 Is it still the same change? (`git range-diff`, read in full)

**`qubes-core-qubesdb` (files 1 and 2).**

- Against the reviewed `main` files applied on the same commit: all six commits are `=`. The two pairs of
  files differ only in the commit ids of their `From ` lines; `git patch-id` is the same for each commit
  (`logs/11-qdb-cross-checks.log`). Upstream moved `main` from `ec67cc96a3`, where rounds 2 and 3 checked
  those files, to `ec6e82998c` by changing two files, `debian/changelog` and `version`.
- Against the old `r43` series on `v4.3.3` (7 commits; `logs/10-qdb-range-diff-old-r43-vs-new.txt`): three
  commits are `=`, three differ, one was dropped. Every difference follows from what upstream merged:
  - the commit that zeroed `struct qdb_hdr` is gone, because upstream merged its own version (pull
    request 86);
  - one cast in the warnings commit is gone, because upstream removed the check it was in (pull request 79);
  - the helper that frees multiread entries is gone from the s6 commit, because upstream has it now (pull
    request 77), and one clause of the commit message went with it;
  - `qdb_read_watch()` now starts from a zeroed header, written the way upstream writes it (`= { 0 }`);
  - the third commit that differs, "reject RM with an empty path", differs in two context lines only
    (upstream changed the lines right below the check it adds).
  Nothing else differs.

**`qubes-core-admin` (files 3 and 4).** Old stack on `da440b65e2` against new stack on `73933dd1f5`
(`logs/20-ca-range-diff-old-vs-new.txt`): 15 of 17 commits are `=`. Two differ.

- **File 3, commit 2/7.** Two context lines. Upstream commit `48cc783a` turned
  `yield PCIDevice(...), {}` into a `try` block that ends in `yield dev, {}`, and the commit's new method is
  inserted right after it. No added or removed line of the commit changed.
- **File 4, commit 2/4: the conflict that was resolved by hand.** Upstream commit `02a9fcea` (pull
  request 991) had changed the function the commit rewrites. The result:

  ```python
  async def notify_failed_startup(self, exc: BaseException):
      reason = str(exc) or (                                              # the patch: never an empty reason
          "startup cancelled"
          if isinstance(exc, asyncio.CancelledError)
          else type(exc).__name__
      )
      self.log.error("Start failed: %s", reason)                          # the log keeps the readable text, as upstream
      # event values must be ASCII; libvirt errors may be translated     (upstream's comment, kept)
      reason = reason.encode("ascii", "backslashreplace").decode("ascii") # upstream's escaping, now applied to the patch's text
      # let anyone receiving domain-pre-start know that startup failed
      await self.fire_event_async("domain-start-failed", reason=reason)
  ```

  (The notes on the right are this review's; they are not in the code.) Compared with the old file, the
  commit now removes upstream's line
  `reason = str(exc).encode(…)` and adds `reason = reason.encode(…)` instead of replacing the
  `fire_event_async` line. The rest of the commit (`_abort_spawn()`, `_abort_post_spawn()`, `start()`,
  `_start_locked()`, the lifecycle waiters) is the same text as before.
- **A check that does not depend on `range-diff`.** The added and removed lines of the whole old stack and
  of the whole new stack were compared: 2804 lines each, different only in this one place. And the
  difference between the old final tree and the new final tree is upstream's own change
  `da440b65e2..73933dd1f5` (17 files), again except this one place.
- **Order.** The fallback text is made first and escaped afterwards. That is the right order: a class name
  can itself be non-ASCII (reviewer test `m2`).

**`qubes-manager` (files 5 and 6).** Tracker files on `d7d1016` against the files under review on
`55a87fe7ae` (`logs/30-qm-range-diff-old-vs-new.txt`): file 6 is `=`. File 5 differs in one hunk of
`qubesmanager/restore.py`, the place upstream commit `1d0dcac` changed:

```python
        except (exc.QubesException, OSError) as ex:        # upstream: OSError is caught too
            QtWidgets.QMessageBox.warning(
                self, self.tr("Restore error!"),
                utils.plain_text_as_rich_text(ex))         # the patch: text shown literally
            self.backup_restore = None                     # upstream: forget the half-made restore object
            self.vms_to_restore = None                     # upstream
            self.restart()
```

(The notes on the right are this review's.)

- The added and removed lines of the two series are the same 126 lines. The difference between the old
  final tree and the new one is exactly upstream's change `d7d1016..55a87fe7ae` (13 files, 393 lines added,
  27 removed).
- Upstream's two other additions in that commit (the later wizard pages cope with a forgotten restore
  object) are untouched.
- File 6 differs from the tracker's file in commit id, two `index` lines and two `@@` line numbers. The
  tracker's file 6 still applies on top of the new file 5 and gives the same tree.

### 3.3 Compiler, sanitizers and upstream's own checks

**`qubes-core-qubesdb`** (`logs/12-qdb-build-test-e2e.log`, `logs/14-qdb-distro-builds.log`). Upstream has
no test or lint job for this repository; its CI file only includes the package builds. So the build is the
check. Seven states: upstream `ec6e82998c` and the six commits.

| Check | Result |
|---|---|
| The six C sources of `daemon/` and `client/`, gcc 14.3 and clang 19.1, `-Wall -Wextra -Werror -fsanitize=address,undefined` | Upstream fails: 12 errors with gcc, 11 with clang, in `db-cmds.c` and `db-daemon.c`. Clean from commit 1/2 of file 1 on, at every state |
| Upstream's `daemon`, `client` and `python` Makefiles as they are in the tree, gcc | Build with 0 warnings at all seven states. From commit 1/2 on the daemon Makefile has `-Wall -Wextra -Werror` |
| The same Makefiles with other compilers and with each distribution's package build flags: Fedora 45 (gcc 16.2.1), Debian 12, 13 and forky (gcc 12.2, 14.2, 16.2), Ubuntu 24.04 (gcc 13.3), Arch (gcc 16.2.1); four states each | 0 warnings everywhere, before and after. So turning on `-Wextra` under `-Werror` breaks none of these builds |
| The Python extension with `-Wall -Wextra` (not fatal) | 6 warnings with gcc, 9 with clang, the same at every state |
| The test Makefile of file 2 (`-Wall -Wextra -Werror` and sanitizers), gcc and clang; also Fedora 45 gcc 16 and clang 23 | 0 warnings; results in 3.4 |
| Real `qubesdb-cmd` with the leak check on, against a real daemon (`logs/16-qdb-cmd-leaks.log`) | Before commit 2/2 of file 1, `read` does not free the value it read (4 bytes reported for a 3-character value). No leak after |
| Sanitizer reports while two real daemons, `qubesdb-cmd` and the reviewer's clients ran (3.4) | none at any of the seven states |

With clang, upstream's own Makefiles fail at every state, unpatched upstream included
(`argument unused during compilation: '-pie'`). That is upstream's matter and no state changes it.

**`qubes-core-admin`** (`logs/50-ca-upstream-runner.log`, `logs/51-ca-lint.log`). 23 states: upstream, the
17 commits, and the 5 states that differ when `pass2` is applied before `p6`. Fresh copy and empty tool
caches for every state.

| Upstream job | Tools | Result at all 23 states |
|---|---|---|
| `checks:pylint` (`python3 -m pylint qubes`) | pylint 4.1.5, astroid 4.4.0, sphinx importable as `ci/requirements.txt` provides | exit 0, 0 messages, 10.00/10. (Without sphinx: the same five import errors for `qubes/dochelpers.py` at every state, upstream included) |
| `lint` (`black -l80 --check`) | black 26.10.1 and 26.12.0 from pip; black 26.5.1 of Fedora 45, the image family of upstream's job | exit 0 with all three |
| `mypy` | mypy 2.4.1 from pip, without network | 3 upstream errors, the same at every state; 2 with the type packages the job installs |
| `mypy`, upstream's exact command with `--install-types --non-interactive` | mypy 1.18.2 of Fedora 45, with network | "Success: no issues found in 63 source files" |
| `checks:tests` (`./run-tests`) | upstream's runner, Fedora 41 container | 1187 tests on upstream, 1217 at the end. The list of failing tests has the same 23 entries at every state, unpatched upstream included. No test stops being run |

Upstream's new test for the escaping, `test_830_start_failed_reason_ascii`, was run by the runner and passed
at every one of the 23 states.

Of the 23 failing entries, 22 are the ones round 4 saw on the older upstream in this container (no loop
devices, a missing helper program, a missing library). The 23rd, `test_264_kernelopts_common_gpu`, fails in
the same way on unpatched upstream and at the end of the stack (an extra `nomodeset` in the kernel options).
It was not looked into further.

**`qubes-manager`** (`logs/70-qm-checks.log`). Three states: upstream, after file 5, after file 6.
Fedora 41 container with PyQt6 6.8.1, the real `qubesimgconverter` from `qubes-linux-utils` `main`,
`qubes-core-admin-client` `main` `9bd168a068`.

| Upstream job | Result at all three states |
|---|---|
| `checks:pylint` (`python3 -m pylint qubesmanager`, clean tree) | exit 0, 0 messages, 10.00/10 |
| `checks:tests` (`make ui`, `make res`, `xvfb-run ./run-tests.sh`) | 422 passed, 1 skipped; the same 423 result lines at each state |

No upstream job runs `black` for this repository (its CI file defines `BLACK_ARGS` and never uses it). For
the record: with `black -l88`, 26 files of the package would be reformatted before and after, among them
all 8 files the two patches touch (`logs/71-qm-black-not-a-ci-job.log`).

### 3.4 Fails before, passes after

"Before" is always the tree just before the commit, on today's upstream.

**File 1, `qubes-core-qubesdb-r43.patch`**

| Commit | Before | After |
|---|---|---|
| 1/2 warnings | build with warnings as errors fails (12 and 11 errors) | clean |
| 2/2 client, Python, buffer | the s6 stage's client test (unchanged, 5 checks): 0 of 5, gcc and clang | 5 of 5 |
| 2/2, real Python extension against a real daemon | reading an invalid path after a missing key returns `None`, as if the key did not exist | raises `qubesdb.Error`, errno 22 |
| 2/2, real Python extension | writing a 5000-byte value is refused with a left-over errno 2 ("no such file") | refused with errno 22 |
| 2/2, real `qubesdb-cmd` | the value read is not freed | no leak |

**File 2, `qubes-core-qubesdb-pass2-r43.patch`.** Its own tests, built at each commit and on the daemon
sources of the commit before (gcc and clang, the same numbers):

| Commit | Its tests on the commit before | Its tests on itself |
|---|---|---|
| 1/4 OK reply with data | 1 of 2 | 2 of 2 |
| 2/4 RM with an empty path | 3 of 5 | 5 of 5 |
| 3/4 keep the old value when memory runs out | 5 of 7 | 7 of 7 |
| 4/4 WATCH and UNWATCH with data | 8 of 10 | 10 of 10 |

**Real programs, end to end** (`logs/13-qdb-e2e-by-state.log`; new in this round). Two real
`qubesdb-daemon` processes, a dom0 side and a VM side, built with sanitizers and joined by the real
`libvchan-socket`; the real `qubesdb-cmd`; the real Python extension; a small reviewer client that writes
raw messages to the daemon's socket; a small stand-in for the VM end of the channel. 45 result lines per
state. 35 are the same on upstream and after both files: write, read, list, multiread, watch, removal of a
directory, replication in both directions, a 3071-byte value accepted and a 3072-byte value refused, clean
exit on SIGTERM. The 10 lines that change are the ones the commit messages describe. Two belong to file 1
(the two Python rows of the table above). Eight belong to file 2:

| Message sent | Before | After | Changes at |
|---|---|---|---|
| The peer's "OK" reply carries, as its data, a whole WRITE message | the dom0-side daemon stores the key; `qubesdb-cmd read` returns `evil` | refused, logged as `FATAL: OK packet contains some unexpected data`, the channel is reset, the daemon keeps serving | 1/4 of file 2 |
| A local client's RM with an empty path | answered "not found" | answered "error" | 2/4 |
| A local client's WATCH or UNWATCH carries, as its data, a whole WRITE message | the WRITE is carried out and the key stored | answered "error", the data thrown away, no key stored | 4/4 |

The earlier reviewer's reproducer (unchanged) agrees: both issues show at states 00 to 02; the OK reply is
refused from 1/4 on and the empty path from 2/4 on.

**File 3, `qubes-core-admin-s5b-main.patch`** (`logs/52-ca-targeted-tests.log`). The file has no tests of
its own. Round 4 had no test for it that fails before and passes after. This round used the s5b stage's own
test file (unchanged, 16 tests) and 15 reviewer tests (`tests/test_r7_s5b_extra.py`).

| Commit | Tests that fail before it and pass with it |
|---|---|
| 1/7 feature checks on pre-set | 1 stage test |
| 2/7 PCI options, detach, pre-assign | 7 stage tests; 6 reviewer tests: the domain XML that the real `create_config_file()` writes keeps both protections for `False`, `0`, `no`, `off`; a value that is not boolean and an unknown option are refused; a refused assignment is not kept; detaching from a running qube reaches libvirt (before: `'options' is undefined`) |
| 3/7 UUID pattern | 1 stage test |
| 4/7 subdevices | 1 stage test; 2 reviewer tests (a list that holds top-level devices, one of them an `UnknownDevice`; a child of another device class with the same port name) |
| 5/7 revert | 1 stage test |
| 6/7 duplicate assignment | 1 reviewer test (see the note in section 4) |
| 7/7 parent given as a port | 1 reviewer test |

Before the file: 11 of 16 and 9 of 15 fail. After it, and with the file alone on upstream: 16 and 15 pass.
Five of the reviewer tests describe upstream's behaviour of yesterday's merges and pass at every state.

**File 4, `p6-qubes-core-admin-main.patch`**

| | before the file | after 1/4 | after 2/4 | after 3/4 | after 4/4 | old stack on its old base |
|---|---|---|---|---|---|---|
| P6 stage's own test file (42 tests), failing | 9 | 7 | 4 | 3 | 2 | 2 |
| the other reviewer's test file for the P6 stage (7 tests; the copy rounds 3 and 4 used), failing | 6 | 4 | 2 | 2 | 1 | 1 |
| round-3 reviewer tests for `start()` (3), failing | 2 | 2 | 0 | – | 0 | 0 |
| round-7 reviewer tests for the merged function (16), failing | 8 | 8 | 0 | – | 0 | 9 |

- The 2 (and 1) tests that still fail at the end test an item the P6 stage dropped (the device deny list),
  as round 4 said. They fail the same way on the stack reviewed before.
- **The 16 reviewer tests** (`tests/test_r7_start_failed_reason.py`) say what the merged function has to do.
  - 6 describe upstream's escaping. They pass on unpatched upstream and with the file.
  - 3 describe the patch's reason text ("startup cancelled", the class name, never empty). They fail before
    commit 2/4 and pass with it.
  - 3 need both, for example an exception with a non-ASCII class name and no text. Two of them fail
    before commit 2/4. The third (a cancel message with non-ASCII text) passes on upstream already, because
    upstream escapes whatever text an exception has. All three pass with the file.
  - 4 go through `QubesVM.start()` with stand-ins for storage, memory and libvirt: a translated libvirt
    error at domain creation, and a start cancelled while it waits for the "started" event. The first is
    upstream's behaviour and passes at every state. The other three fail before commit 2/4. With the file
    the order after a cancel is: event sent, new domain destroyed, storage stopped; the qube ends up halted
    and nothing is left behind.
  - Each reason is also fed to the real `send_event()` code, which is where issues 10357 and 11266 failed.
- **The control shows that these tests notice a lost merge.** On the old stack on its old base (the patch
  without upstream's escaping) 9 of the 16 fail: the three upstream tests that use non-ASCII text, the
  three that need both, and three of the four that go through `start()`. On the old base alone 13 fail.
- "Before the file" is the stack up to file 3. Unpatched upstream gives the same four numbers of failing tests.
- With `pass2` applied before `p6` the numbers are the same: 8 of the 16 fail before commit 2/4, 0 after.

**File 5, `frontiers/qubes-manager-main.patch`**, and **file 6**

| Tests | upstream | after file 5 | after file 6 |
|---|---|---|---|
| the 77 lab tests for file 5 (four files of earlier stages, unchanged) | 47 fail | 77 pass | 77 pass |
| the 3 lab tests for file 6 | 3 fail | 3 fail | 3 pass |
| 13 reviewer tests for the merged handler (`tests/test_r7_qm_restore_merge.py`) | 4 fail | 13 pass | 13 pass |

- The 13 reviewer tests open the restore wizard and let reading the backup fail, once in the constructor
  and once in `get_restore_info()`.
  - 8 describe upstream's change (an `OSError` is reported instead of raised; the restore object is
    forgotten; `restart()` is called last; the later pages cope). They pass on upstream and with the file.
  - 2 describe the patch (text from the backup source is shown literally, no link). They fail on upstream.
  - 2 need both: an `OSError` whose text contains markup. They fail on upstream.
  - 1 is a control (a plain multi-line message looks the same before and after).
- **Controls.** On the old base `d7d1016` all 13 fail. With the tracker's old files on that base 11 fail:
  the patch is there, upstream's change is not.
- Upstream's own test suite does not run the merged handler at all (it executes 19 % of `restore.py` and
  none of these lines). The lab tests and the reviewer tests do (`logs/72-qm-merged-lines-coverage.log`).

### 3.5 Commit messages, trailers, author lines

(`logs/45-hygiene.log`, `logs/47-author-lines.log`)

- **19 commits in the six files.** Each has exactly one trailer,
  `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>`, as its last paragraph.
- No Windows line endings, no trailing blanks on added lines, no tabs in messages, only ASCII in headers and
  messages, nothing that looks like a secret, no lab-internal names in the messages.
- **Messages are unchanged.** For files 3 to 6, every author line, author date, subject and message is
  byte for byte that of the version the file replaces. Files 1 and 2 have the messages of their `main`
  twins. Against the old `r43` file, one clause of file 1's commit 2/2 is gone ("free multiread entries on
  error paths"), rightly, because upstream does that itself now.
- **Authors.** Files 1 and 2: `faycalbaklouti`. File 3: `faycalbaklouti` for commits 1 to 5,
  `sisyphus-dev-ai` for 6 and 7. File 4: `sisyphus-dev-ai`. Files 5 and 6: see section 2.
- **File 6, the question that was asked:** its author line `Qubes Security Audit <audit@qubes-os.local>` is
  **unchanged from the tracker**, byte for byte, together with the rest of the header and the message.
- **Every identifier that a message names was looked up in the tree after the file.** One is not there:
  `sanitize_hdr()` in commit 2/2 of file 1 (note in section 4).
- The main statements of the messages of files 1 to 4 were checked against the code and the tests of this
  round. Not every clause was (for example the details about tags in commit 1/4 of file 4). For files 5
  and 6 only what the tests cover was checked (the text is shown literally, no link is made). Their
  messages are unchanged from the versions earlier stages reviewed.

## 4. Notes on each file

None of these changes a verdict. For the four PASS files the test is the one round 2 used (R2.3): the code
is right and the text leads nobody to a wrong step.

### File 1, `qubes-core-qubesdb-r43.patch`

- **A function named in the message of commit 2/2 does not exist.** The message says the daemon "already
  enforces QDB_MAX_DATA = 3072 via sanitize_hdr()". There is no `sanitize_hdr()` in this repository: not at
  any of the seven states, and not anywhere in upstream's history (`git log -S`). The function that does
  this is `verify_hdr()` in `daemon/db-cmds.c`; its comment begins "Sanitize message header".
  - What the sentence is there for is true. At all seven states the real daemon took a 3071-byte value and
    refused a 3072-byte one.
  - Suggested fix when the file is next touched: write `verify_hdr()`.
  - The same sentence is in the s6 `main` file and in the old s6 `r43` file. Round 2 of this review passed
    the `main` file and did not notice the name.
- More exactly, the daemon refuses a length of 3072 and above, while the checks this commit adds in the
  client accept 3072. This has no effect, because the daemon decides (measured, see above).
- Two notes of round 2 still apply.
  - Do not apply the tracker's `11322-01-…-wextra-clean-main.patch` first. It still applies on `v4.3.4` and
    is the same change as commit 1/2 (same `git patch-id`); after it, this file stops at its first commit
    (`logs/11-qdb-cross-checks.log`, parts A to C).
  - `memchr()` is used in `client/qdb-client.c` without `#include <string.h>`. It builds on every compiler
    tried here; upstream's own code in that file relies on the same.
- The subject of commit 2/2 is 89 characters long.
- Upstream also builds this code for Windows. No Windows build was done here.

### File 2, `qubes-core-qubesdb-pass2-r43.patch`

- **Apply it after file 1.** Alone on upstream `git am` accepts it, but its tests then do not build:
  upstream's `db-cmds.c` has `-Wextra` warnings, and the test Makefile treats warnings as errors (`logs/11-…`,
  part D). Round 2 said the same of the `main` file.
- **Nothing in the repository runs the new tests.** No Makefile, spec file or CI file refers to
  `tests/regression`. They run when someone calls `make -C tests/regression check`.
- Commit 2/4 says the old code "then read `path[-1]`", and claims no more. That is accurate. Through the
  daemon's message path the byte before an empty path is the type byte of the same header, so a sanitizer
  sees nothing there. Only a direct call with a separately allocated empty string shows the read (the
  file's own test and the earlier reviewer's reproducer do it that way).

### File 3, `qubes-core-admin-s5b-main.patch`

- **Commit 2/7 on its own makes one case worse, and commit 6/7 repairs it.** The case: two assignments of
  the same device at the same time, with a handler that waits.
  - On unpatched upstream the second one is refused with `DeviceAlreadyAssigned`.
  - From commit 2/7 to commit 5/7 it ends in an `AssertionError` from the collection's `add()`.
  - From commit 6/7 on it is `DeviceAlreadyAssigned` again (reviewer test `x8`, run at every state of the
    file).
  The file as a whole is right, and no upstream test covers the case, so upstream's checks pass at every
  commit. If the commits go upstream one by one, 6/7 belongs inside 2/7. The rebase did not cause this; the
  two commits were like this before.
- Commit 6/7 has a subject and no description.
- The subjects of commits 2/7, 4/7 and 5/7 are 76 to 78 characters long.
- In commits 6/7 and 7/7 the author and the co-author of the trailer are the same account.
- The file applies alone on upstream `73933dd1f5` (tree `8ddba67a378905bcfcf83bc0f3336bb5196503ea`) and
  passes all 31 targeted tests there.
- The 31 targeted tests execute 38 of the 41 statements on the lines the file adds. Upstream's own test run
  executes 23 of them (`logs/53-ca-targeted-coverage.log`).
- The comment of reviewer test `x12` ties it to yesterday's upstream change more closely than is right: any
  device without a parent in the list triggers the old error, not only an "unknown" one.

### File 4, `p6-qubes-core-admin-main.patch`

- **Most of the rewritten `start()` is exercised only by lab tests with stand-ins.** Of the 119 statements
  on the lines commit 2/4 adds to `qubes/vm/qubesvm.py`, upstream's own test run executes 19 and the
  targeted tests 86. `start()` did not run against libvirt and Xen in this round, or in any earlier round
  of this review.
- The log line gets the readable text and the event gets the escaped text, as upstream does it. For an
  exception without text, upstream logs an empty reason and the merged function logs the fallback text.
- The file does not apply alone on upstream: commit 1/4 needs the firewall and disposable changes of the
  files before it. That is the documented order.
- The subject of commit 1/4 is 103 characters long. In all four commits the author and the co-author are
  the same account.

### Files 5 and 6, the two `qubes-manager` files

- **File 6 must not be used without file 5.** Alone on upstream `git am` accepts it (tree
  `eb4e232de8a295e50b2ae0426c57fe970e6f690a`). Then upstream's lint job fails with four errors (the
  function `escape_for_rich_text` does not exist yet), its own three tests fail, and the three dialogs it
  changes would raise an error instead of opening. Its message says it builds on "the preceding rich-text
  hardening commit in this series".
- Upstream added three error dialogs since the old base that neither file touches (section 5, item 5).

## 5. Seen along the way, outside the six files

1. **The unchanged `pass2-qubes-core-admin-main.patch` adds a test file that the package's file list does
   not name** (`logs/54-ca-spec-manifest.log`).
   - `rpm_spec/core-dom0.spec.in` lists the Python files of the package one by one. On unpatched upstream
     the list and what `setup.py install` puts below `site-packages/qubes` are the same 133 files.
   - After commit 1/2 of that file there are 134 installed files, and
     `qubes/tests/test_security_hardening.py` is not in the list. The file does not touch `rpm_spec/`.
   - Upstream adds a spec line when it adds a test module (three upstream commits checked).
   - An RPM build normally stops on an installed file that no list entry covers. No package was built here;
     this is a comparison of two lists.
   - Rounds 1 to 4 passed that file and did not look at the spec.
   - Smallest fix: one line in the spec. Or move the 7 tests into modules that are already listed, which
     round 4 suggested for another reason (upstream's runner does not run them where they are).
   - The `release4.3` twin was not checked.
2. **The s6 `main` file** `saturation/s6-ipc-unpacker-usb-auth/qubes-core-qubesdb-main.patch` has the
   `sanitize_hdr()` sentence of file 1 (section 4). The two files differ only in commit ids.
3. **Author lines across the tracker's patch files** (`logs/47-author-lines.log`; counted, not judged one by
   one). Besides the two real accounts (409 and 143 commits) and four upstream authors of embedded patches:
   64 commits `Qubes Security Lab <qubes-security-lab@users.noreply.github.com>`, 21
   `Qubes Security Audit <audit@qubes-os.local>`, 4 `Security Audit <audit@qubes-lab.local>`, 4
   `Security Audit <audit@local>`, 1 `Qubes Security Audit <audit@localhost>`, 1
   `Verify <verify@users.noreply.github.com>`.
4. **The fuzzing result in `rebase-dec08/SUMMARY.md` (section 2.4, item E) carries no weight**
   (`logs/15-qdb-fuzz.log`, `logs/17-qdb-upstream-fuzz-harness-reach.log`).
   - Upstream's harness, as shipped, prints `unexpected command from peer: 0` for each of its own three
     seeds and stops. It starts from a zeroed structure, and the daemon code takes that for a header that
     was already read. So nothing of the input is parsed: 61 and 62 million runs reach 12 coverage points,
     before and after the files.
   - A reviewer variant (`tests/r7_qdb_fuzz_variant.c`) sets the structure up the way the daemon does.
     150 seconds each: 12.0 million runs on upstream and 13.9 million after both files, 149 and 150
     coverage points, leak check on, no sanitizer report. Each tree's corpus replayed on the other tree: no
     report.
   - This says something about the test tool. It is not a finding about the daemon.
5. **Three new error dialogs upstream that the two `qubes-manager` files do not touch.** The rebase stage
   named them and left them for the next audit pass. What this review can add, from reading only:
   - Upstream `55a87fe7ae` has three more dialogs of the form `ERROR: {0}` than `d7d1016`: the clone
     failure in `qube_manager.py`, and the start-from-CD-ROM failure in `qube_manager.py` and `settings.py`.
   - In `qubes-core-admin-client` `9bd168a068`, the messages that `start_expert()` and
     `get_drive_assignment()` build themselves hold a qube's name, the path the dom0 user chose, or fixed
     text. The loop device name that the backend qube returns is checked against `[a-z0-9/]` and is not put
     into a message.
   - Messages that come back from `qubesd` were not traced.
   - No security impact is demonstrated, and none is claimed.
6. **Promotion of files 1 and 2.** They have the names of the tracker's `r43` files, which are the only
   versions that apply to a `v4.3.3` tree (checked: the old files give tree `08290d8c4be0…` there, and the
   new file 1 stops at commit 2/2). `v4.3.4` was tagged today. Putting the new files in place of the old
   ones would remove the versions for `v4.3.3`. Keep the old ones under another name, as
   `rebase-dec08/SUMMARY.md` advises. Which version the package repositories carry was not checked.
7. **The `aws` alias** leads to `<aws-lab-host>`, instance `<aws-instance>` (`m8i.4xlarge`, 16 vCPU,
   61 GiB), not to the instance named in `AGENTS.md`. The rebase stage reported the same. The root disk was
   97 to 98 % full during the review (8 to 11 GB free).
8. **Statements of the two `SUMMARY.md` files.**
   - Confirmed by measuring again: every base, tree and checksum; which old files stop applying and where;
     the two hand-merged places; the build and test numbers for `qubes-core-qubesdb` (items A, B, D, F and
     the reproducer); the lint numbers and the `./run-tests` numbers for `qubes-core-admin` (the stage ran
     the runner at 2 states, this review at 23); every row of the `qubes-manager` table except `flake8`.
   - Not repeated: the per-module `pytest` totals for `qubes-core-admin` (929 to 966 passed), the `flake8`
     counts for `qubes-manager`, and the claims that no other patch file touches `qubesmanager/` and that
     `check_index.py` does not pin these files.
   - Outside this task and not looked at: the parts on QSB-127 and QSB-128, on the other repositories that
     moved, and on kernel 6.18.66.
   - Without weight: the fuzzing item (item 4 above).

## 6. What kind of evidence this is

| Kind | What it is | Where it was used |
|---|---|---|
| Apply and compare | `git am`, `git range-diff`, `git patch-id`, tree ids, `git format-patch` on fresh GitHub clones | all six files |
| Real programs, stand-in surroundings | The project's real programs and tests, with stand-ins for what a container cannot give | `qubesdb-daemon` (two processes), `qubesdb-cmd`, the Python extension, `libvchan-socket` in place of Xen's channel; upstream's test runners for `qubes-core-admin` and `qubes-manager` (upstream's stand-ins for libvirt and qubesdb; an `lvm` stand-in that reports no volumes; a virtual display) |
| Tests with stand-ins | Tests that call the real functions with mock objects | the stage tests and the reviewer tests for files 3 to 6 (no libvirt, no Xen, no qube, no backup, no PCI device) |
| Static tools | compilers with warnings as errors, sanitizers, `pylint`, `black`, `mypy` | files 1 to 6 as listed in 3.3 |
| Reading only | Source read, nothing run | the client functions in section 5, item 5; the Windows parts of files 1 and 2 |

**Not done:** no live test on Qubes OS; no package build (RPM, Debian, Arch); no Windows build; no start of
a qube through libvirt and Xen; no real PCI device; no real backup or restore through the windows of
`qubes-manager`; no review of what the six files do beyond what the tests and the comparison show (files 5
and 6 were never among this review's files before); no Gemini review. The other reviewer's report of today
was not read. Two lines of its summary came up in a search of mine and were not used.

## 7. What this review touched on the machine

- **Written:** this folder only (`review.md`, `logs/`, `scripts/`, `tests/`, about 2 MB), and the addendum that
  was appended to `verify-fable-p7/review.md`. That file's earlier 154,327 bytes are unchanged (SHA-256
  `23502842fcaf06d053bfe81eda832b798563d51eb58b5f4c7f4c8d72bb26cb9e`); a copy is in
  `logs/verify-fable-p7-review-before-round7.md`. The appended text is kept as
  `logs/round7-addendum-as-appended.md`. With it the file has 162,963 bytes (SHA-256
  `bb91413227b752a105f0a055cd1615b546ea47f38d9a702502dc7de3119c70a9`). The pointer under that file's title
  was not edited, so it does not name the new part.
- **Removed again:** `work/` in this folder (eight GitHub clones, the exported trees, Python tools from
  PyPI; 0.6 GB at most), at 04:28 UTC, right after the last test. One container image built for the
  `qubes-manager` runs on top of a lab image, removed at the same time.
- **Unintended, reported here: directory times.** `scripts/00-inventory.sh` ran `git status` in the tracker,
  in `tracker-stage` and in the 124 mirrors under `/srv/qubes-lab/repos/` at 03:11:51 UTC without
  `GIT_OPTIONAL_LOCKS=0`. `git status` then makes and removes `.git/index.lock`, which changes the time of
  the `.git` directory.
  - No file changed. The index files have their old times. `HEAD`, the status and both diffs of the tracker
    and of `tracker-stage`, and `HEAD` and status of all 124 mirrors, are the same at the end as at the
    start (`logs/90-side-effect-check.log`).
  - Every later command of this review in those places ran with `GIT_OPTIONAL_LOCKS=0`.
  - This is the same slip as in round 1 (section 9 of `verify-fable-p7/review.md`). The inventory script
    was written before the shared settings file that prevents it.
- **Seen in those places and not from this review:** the `.git` directories of the tracker and of
  `tracker-stage` carry the times 03:43:55 and 03:44:04 UTC (another session was writing
  `stage-p401-draft/` at that moment); `repos/qubes-vmm-xen/.git/FETCH_HEAD` carries 03:59:53 UTC (a
  `git fetch`; this review ran none in a mirror).
- The three input folders (`rebase-dec08/`, `rebase-qubes-manager/`, `fix-r3-lint-and-p3/`): all 717 files
  have the same checksums at the end as at the start. dom0 was not contacted.
- **Network:** GitHub (clones, `git ls-remote`, three account look-ups), PyPI, and the package mirrors of
  Fedora, Debian, Ubuntu and Arch from inside containers, for compilers and lint tools. All tests ran
  without network, except the Fedora 45 lint run and the builds on other distributions, which install their
  tools first.
- **Containers:** rootless, removed on exit, one or two processors each, at most eight at a time, low
  priority. Images that were already on the machine.
- **Repeated after a mistake of this review's own tools** (first results kept in the logs): a tree
  comparison that could not follow dangling links; one wrong expectation in a reviewer test for file 3; one
  mistake in the first version of the reviewer test for file 5; the fuzz script, which filled its
  container's temporary space with the daemon's messages; the Ubuntu build, where the stand-in channel
  library did not compile with its own strict flags. No result that is reported above changed.
- **Local workstation:** nothing written by this review; all commands ran over `ssh`.

## 8. Logs, scripts and tests

`scripts/README-runs.txt` says how each script was run. `logs/tests.sha256` has the checksums of the
reviewer tests in `tests/`.

| Log | Subject |
|---|---|
| `00-inventory.log`, `00-*-before.*` | checksums of the six files and of every earlier version; state of the protected places at the start |
| `01-clones-and-upstream-heads.log`, `91-upstream-heads-at-the-end.log` | fresh clones; upstream heads at the start and at the end |
| `10-qdb-apply-and-compare.log`, `10-qdb-range-diff-old-r43-vs-new.txt`, `11-qdb-cross-checks.log` | files 1 and 2: apply, trees, comparison with the `main` files and the old `r43` files, older files, patch ids |
| `12-qdb-build-test-e2e.log`, `13-qdb-e2e-by-state.log` | files 1 and 2 at seven states: warnings, builds, tests before and after, two real daemons end to end |
| `14-qdb-distro-builds.log`, `15-qdb-fuzz.log`, `16-qdb-cmd-leaks.log`, `17-qdb-upstream-fuzz-harness-reach.log` | builds with six other toolchains; fuzz runs; leak check; what upstream's harness reaches |
| `20-ca-apply-and-compare.log`, `20-ca-range-diff-old-vs-new.txt` | files 3 and 4: the 17-commit stack in both orders, controls, commit-by-commit comparison |
| `30-qm-apply-and-compare.log`, `30-qm-range-diff-old-vs-new.txt` | files 5 and 6: apply, controls, comparison, the merged handler |
| `40-export-states.log`, `states-*.txt` | the states that were tested, with commit and tree |
| `41-lint-tools.log` | tool versions |
| `45-hygiene.log`, `46-regenerate-and-compare.log`, `47-author-lines.log` | messages, trailers, comparison with the replaced versions; fresh export; author lines and account look-ups |
| `50-ca-upstream-runner.log` | upstream's `./run-tests` at 23 states |
| `51-ca-lint.log` | `pylint`, `black`, `mypy` at 23 states, three tool sets |
| `52-ca-targeted-tests.log`, `53-ca-targeted-coverage.log` | stage tests and reviewer tests for files 3 and 4 by state; which added statements they execute |
| `54-ca-spec-manifest.log` | installed Python files against the spec's list (section 5, item 1) |
| `70-qm-checks.log`, `71-qm-black-not-a-ci-job.log`, `72-qm-merged-lines-coverage.log` | files 5 and 6: upstream's two jobs, lab tests, reviewer tests; `black`; the merged lines |
| `90-side-effect-check.log`, `90-*` | state of the protected places at the end |
| `raw-*.tar.gz` | raw outputs of the container runs (test outputs, coverage data, daemon logs, fuzz corpora) |
| `verify-fable-p7-review-before-round7.md`, `round7-addendum-as-appended.md` | `verify-fable-p7/review.md` as it was before the addendum; the text that was appended |
| `tests.sha256` | checksums of the six reviewer test files in `tests/` |

## Round-2 Addendum: Re-Authored qubes-manager Patches PASS

- **Reviewer: anthropic/claude-fable-5-2** (`Fable-QA-P7-Pass2`), 8 December 2026, 05:05 to 05:55 UTC.
- **Asked:** check, read-only, that the four `qubes-manager` files in `rebase-qubes-manager/out/` were
  re-authored and that nothing else in them changed. The fix stage did the re-authoring at 04:48 UTC
  (`stage-p401-draft/logs/06-reauthor-qubes-manager.log`) and kept the replaced files in
  `rebase-qubes-manager/pre-reauthor/`.
- Everything above this heading is unchanged. Section 1 still says NEEDS-CHANGE for files 5 and 6.
  **This addendum replaces those two verdicts.** ("Round 2" counts the rounds of this folder; in
  `verify-fable-p7/review.md` the same work is the Round-8 addendum.)
- As before: this is one reviewer and not the Gemini review. Nothing ran on a live Qubes OS system. No
  security impact is demonstrated or claimed.

### A.1 Verdict

**All four files: PASS.** In each file only line 1 (the commit id) and line 2 (the author) differ from the
file it replaces. The author is now `faycalbaklouti <faycalbaklouti@users.noreply.github.com>` in all four.
That is the fix section 2.3 named, so the NEEDS-CHANGE of files 5 and 6 is resolved.

| File in `rebase-qubes-manager/out/` | Applies on | SHA-256 before | SHA-256 now | Tree after it | Verdict |
|---|---|---|---|---|---|
| `frontiers/qubes-manager-main.patch` | `main` `55a87fe7ae` | `d3c07ef0451e46f6a2dddec9ad4ea0c50df53303f61646e087769d9288adeea6` | `5b3bd6ef3826643cd8203136844c871af9e019a319ac1cd14d300881061099ed` | `3e20d782ecef8a7ccfb347f5dd4411bd8f834a5b` | **PASS** |
| `saturation/s4-dom0-wm-gui/qubes-manager-main.patch` | the same, after the file above | `9ead174cd1b3e212382f70271f42e389b8760f9be9e2bcfac47c5d90b891397c` | `9653fbaf27390550595c30d62943c098d2b47c7a57ff5cd4a1bbda98392b29a8` | `c60c200445db2fcc522b513c93385a97035147ef` (end of the stack) | **PASS** |
| `frontiers/qubes-manager-r43.patch` | `release4.3` `15f8d8e193` (`v4.3.25-1`) | `179248d73972a53b9ae6f3f0426d794747b5046d606dce997f86c58400f44401` | `632be6dc571d26c6fbef35d97bd66c1213bbcc26daf5672d8fc00573ab06d2ff` | `56dfa644da410168b61f51a6080389109e308c5e` | **PASS** |
| `saturation/s4-dom0-wm-gui/qubes-manager-r43.patch` | the same, after the file above | `fe2208ce915528ce0cc19ddd29e773dd32455f67f210c65c0329b88d9c1d232c` | `841133043d1efdb250c7a4a38673dfebe8953e0c8bdca9da021e11ba23b4d03b` | `5e43de682497dcc1af4bb330634168332a42c8f1` (end of the stack) | **PASS** |

- The two `main` files replace files 5 and 6 of this review (the checksums of section 1.1). Their trees
  are the trees tested in round 7, so its results for the code stand. So do its notes on the two files
  (section 4): the s4 file must not be used without the frontiers file.
- The two `release4.3` files replace the tracker's files of commit `2bc39bd`. They were not among this
  review's files before. A.3 says what was checked for them.

### A.2 What was checked

(`logs/r2-10-byte-compare.log`, `logs/r2-20-apply-and-compare.log`, `logs/r2-30-author-line.log`)

- **Bytes.** Old and new file have the same number of lines. `diff` names lines 1 and 2 and no other.
  From line 3 to the end the files are byte for byte the same. Line 1 differs only in its 40 hex digits.
- **`git patch-id --stable`** is the same before and after: `449f92d15dc43048cb3c7ecbd68eafa0584ee07c`
  (frontiers, `main`), `24c7625436a7a3b80fcb62058e6bfbe42b6b44b4` (frontiers, `release4.3`),
  `02114953f49e6f8df76b39d1662f4417ade48903` (both s4 files). `--verbatim` agrees.
- **Apply.** On a fresh GitHub clone (05:14 UTC; upstream has not moved) the old and the new files were
  applied side by side with `git am --whitespace=error`. There was no complaint. Both give the same trees,
  and these are the trees of the table. `git diff --check` and `git show --check` print nothing.
- **Commits.** The commit objects made from the old and the new files differ in the `author` line only,
  and there only in the name and the address. (The second commit also differs in `parent`, which follows
  from the first.) So the author dates (3 December 16:53:28 and 4 December 13:48:19, both +0000) and the
  messages are the same. Each message ends with the one trailer
  `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>`. `git range-diff` shows the
  `Author:` line as the only change in all four pairs.
- **Line 1.** The four new commit ids are real: each is reproduced from the tree, parent, author, date
  and message above, with the committer `faycalbaklouti` at 04:48:13 UTC, the time the files were written.
- **The author line** is the one the tracker's record of 30 November names (section 2.2), and the one of
  405 commits in the tracker's patch files. GitHub shows all 70 commits of the project's public repository
  that carry it under the account `faycalbaklouti`.
- **Control.** Strict `git am` refuses the `main` frontiers file on `release4.3`, and the `release4.3` one
  on `main`. Every number in the fix stage's log (trees, patch ids, commit ids, dates) agrees with mine.

### A.3 The two `release4.3` files

(`logs/r2-25-twins-and-other-copies.log`, `logs/r2-50-qm-checks.log`)

They are new to this review, so more was done for them than was asked.

- **They make the same change as the `main` files.** `git range-diff` between the two stacks: the s4
  commit is `=`. The frontiers commit differs in one hunk, the "Restore error!" handler, where `main` has
  upstream's newer code (`1d0dcac`, which is not in `release4.3`).
- **Upstream's lint job** (`pylint qubesmanager`, with the `release4.3` branches of the two helper
  repositories): 10.00/10 and no message on unpatched `release4.3`, after the frontiers file, and after
  the s4 file.
- **The 80 lab tests of the earlier stages:** 50 fail on unpatched `release4.3`. After the frontiers file
  3 fail, the three that test the s4 file. After the s4 file all 80 pass.
- **Upstream's test job** (`./run-tests.sh`, 395 tests), 9 runs at each of the three states: 7 runs pass
  all 395 tests and 2 runs abort. This is the same at every state, unpatched upstream included (A.4).
- **Not done:** reviewer tests of my own for `release4.3`, and a line-by-line reading of the two files.
  Their messages are word for word those of the `main` files.
- The test image was built again today. As a check of it, the final `main` tree gives the numbers of
  round 7 again (lint 10.00/10; 422 passed, 1 skipped; 80 lab tests and 13 reviewer tests pass).

### A.4 Notes (they change no verdict)

- **Upstream's test job on `release4.3` aborts in about one run in five here, with or without the files.**
  - The process is ended in the set-up of the test that follows `test_209_shutdownvm` or
    `test_214_restartvm` in `qubesmanager/tests/test_qube_manager.py`. Both tests start a real
    `ShutdownVMThread` and do not wait for it. Where Qt's own message was made visible, it reads
    `QThread: Destroyed while thread is still running`.
  - Counts: 2 of 9 runs at each of the three states. On unpatched `release4.3`, while looking for Qt's
    message with other pytest options: 12 of 60 more runs. The first run after the frontiers file was one
    of the aborted ones, which is why the job was repeated.
  - So one failed run of this job says nothing about the files, and "395 passed" needs a run that finishes.
  - The two tests are the same on `main`. This review's 7 runs of the job on `main` states all finished;
    no more was done there.
- `rebase-qubes-manager/SUMMARY.md` was written before the re-authoring. Its section 4 still lists the
  four old checksums, and its note for publishing still names the `audit@qubes-os.local` author.
  `out/SHA256SUMS.txt` has the new checksums.
- At 05:52 UTC the draft tree `stage-p401-draft/tree/` held the four new files, and its two checksum lists
  named them. The tracker and `tracker-stage` still hold the old files.
- The other patch files were not looked at. In the draft tree 62 commits still carry the
  `Qubes Security Lab` line and 19 the `audit@qubes-os.local` line (section 5, item 3).

### A.5 Limits, and what this round touched

- Kind of evidence: file comparison, `git am` on a fresh clone, and container runs with stand-ins
  (section 6). No live test and no package build.
- Written: `logs/r2-*` and `scripts/r2*` in this folder, this addendum, and the Round-8 addendum in
  `verify-fable-p7/review.md`. The temporary clones and the temporary image `localhost/r8-fable-qm-tmp`
  were removed at 05:47 UTC. Network: GitHub, and Fedora's mirrors and PyPI for the image; all tests ran
  without network.
- No side effect this time. Every git command in the tracker, in `tracker-stage` and in the mirrors ran
  with `GIT_OPTIONAL_LOCKS=0`. Their `.git` directories have the times they had before the round, and
  `HEAD`, status and diffs are the same (`logs/r2-90-side-effect-check.log`).
