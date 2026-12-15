# Context for the critics: qubes-manager rich-text fix

Author of the plan, the patch and this note: anthropic/claude-fable-5-2. The finding came from a Claude
Opus 5.5 lane and was verified by a Gemini lane, whose patch `8fec450b` is option C of the plan.

This is the tree for the shape round. Rounds 1 and 2 (plan and first patch) were judged blocking by one
critic; round 3 judged the revision `43c7d41b` and ended clean (three critiques, no blocking point, all
for option B). Every point of the three rounds is answered in `RESPONSES-round-1.md` to
`RESPONSES-round-3.md` next to this note. After round 3 only two things changed: the commit message was
reworded as the critics asked, and `test_02` in `test_restore.py` now also checks that a record that is
not an error is not red (two more test lines). No line outside `qubesmanager/tests/` differs from the
tree round 3 judged. Everything below was measured again on this tree, the live run included.

## Where things are (this host, read only)

| What | Path |
|---|---|
| Checkout at the fix (`f0808070`, tree `d9ac6b060d33fa877824d5f762662afb4c1da910`, base `origin/main` = `55a87fe7`) | `/srv/lanes/EXP-U38-FABLE-PATCH/council-src/qubes-manager` |
| The first patch, judged in rounds 1 and 2 (`952689cf`) | `/srv/lanes/council/EXP-U38-FABLE-PATCH/round-2/inputs/` |
| The verification lane's patch | `/srv/lanes/EXP-U38-FABLE-PATCH/ref/EXP-U38-ver/bundles/0001-Escape-untrusted-qube-text-in-Qt-rich-text-widgets.patch` |
| CI job logs: `main` and the fix on Fedora 44 and 41, the 4.3 tag and its cherry-pick, the verifier's patch | `/srv/lanes/EXP-U38-FABLE-PATCH/logs/ci-*/` |
| The three unit arms and three mutations | `/srv/lanes/EXP-U38-FABLE-PATCH/logs/unit-arms/` |
| Live run on Qubes OS 4.3.2 with this commit: driver logs and full-screen captures per arm | `/srv/lanes/EXP-U38-FABLE-PATCH/e2e-out/` |
| Driver and stand-in services of the live run | `/srv/lanes/EXP-U38-FABLE-PATCH/e2e/` |
| Measurements the plan cites | `plan-evidence/` next to the plan |

## What was measured on this commit

| Check | Result |
|---|---|
| `checks:pylint` | 10.00/10 on `main` and on the fix |
| `checks:tests` (`run-tests.sh`), Fedora 44 and Fedora 41 | `main`: 422 passed, 1 skipped. Fix: 430 passed, 1 skipped |
| `checks:screenshots` | passes on both |
| New tests on `main` with only the test files added | 4 fail (the texts with markup), 4 pass (the ordinary texts) |
| New tests with the fix | 8 pass |
| New tests with the fix reverted | 4 fail, 4 pass |
| Helper without the span | 8 of 8 fail |
| Helper with a span but without `pre-wrap` | 5 of 8 fail |
| Every restore log record red, not only errors | 2 of 8 fail |
| Same suite on `v4.3.25-1` and on the cherry-pick (Fedora 41) | 395 passed and 403 passed |
| `style_check.py --kind shape` | 38 changed non-test code lines (WARN above 30: seven places in three modules take one to three lines each, the helper is 12 lines, 6 of them its docstring), 60 test code lines for 19 non-test lines (no warning), no FAIL |
| `style_check.py --kind commit-msg` | subject 40 characters (repository median 43, p90 56), no FAIL, no WARN |

`git diff --shortstat origin/main`: 9 files changed, 141 insertions(+), 13 deletions(-); outside tests and
the two package lists 24 added and 13 removed lines. The first patch had 115 insertions and 9 deletions;
the growth is itemised in `RESPONSES-round-1.md` and `RESPONSES-round-3.md`.

## Live run of this commit

The package `qubes-manager-4.3.25-1` as shipped, then the same package rebuilt with this commit
(cherry-picked onto `v4.3.25-1`: the same added and removed lines, three context conflicts in the two
package lists and in one `except` line), then the official package again. `main` is 4.4.0 and needs
`qubes-desktop-linux-common >= 4.4.0`, so its own package doesn't install on Qubes OS 4.3.2. The UpdateVM
and the qube holding the backup ran stand-in services that answer with fixed text containing
`<img src="data:...">` with a magenta test image (SVG, PDF). The numbers are magenta pixels on the
full-screen capture.

| Place | Official package (arms 1 and 3) | Patched package (arm 2) |
|---|---|---|
| 1, description with an SVG, with a PDF | image drawn (14166 and 15000) | shown as text, 0 |
| 1, description with the 75-byte `line-as-marker` SVG from Qt SVG's own tests (qtsvg commit e488f852; Qt's advisory for CVE-2026-6210 describes such a bad cast and names 6.8.8 as fixed, dom0 has 6.8.3) | the tool is killed by SIGSEGV in `libQt6Gui.so.6.8.3`, in both arms | text shown, the tool keeps running |
| 2, failed template operation | image drawn (16266) | the output stays plain text, 0; the red error line is under it as before |
| 7, "Failed to fetch template list" box | text, 0 | text, 0; same text and box size, the box sits 9 pixels lower |
| 3, backup error box | image drawn (14166) | text, 0 |
| 5, restore error box (header phase) | image drawn (14166) | text, 0 |
| 4 and 6, restore result box and log | image drawn (14166) | text, 0; "Finished with errors!" still bold red (327 red pixels in both) |

Arm 3 gives the same counts as arm 1 on every one of these screens, and the same crash. dom0's journal has two SIGSEGV records, one per
official arm, and none for the patched arm. Every capture named here was looked at.

## Must keep working (each checked on the official and on the patched package)

1. Template Manager list and help text: identical pixels below the panel in both arms.
2. The description of an installed template with its bold field labels: identical pixels.
3. Two templates listed by the real `qubes-templates-itl` repository (the UpdateVM set to a qube with the
   real service for this step): identical pixels. Template packages get a one-line description from the
   builder's spec, so real descriptions look as before.
4. A description with `<`, `&`, quotes and a second line: the official package drops `<angles>` and joins
   the lines; the patched one shows the text as the qube sent it.
5. A failed template operation still ends with the red "ERROR PERFORMING OPERATION" line, one empty line
   below the output, in both.
6. A normal backup to another qube finishes ("Backup finished.", 100%): identical pixels.
7. A normal restore (verify only) ends with the green "Finished successfully!" in the box and the log,
   and `-> Done.` in the log: the same in both (the pixels differ only in the size figure).
8. Ordinary errors look as before: a missing backup directory, and a missing backup file with the real
   service's five-line message: identical pixels.

## The other rich-text calls on `main` (`plan-evidence/sinks-on-main.txt`, 107 candidate calls, seven places changed)

| Source of the text | Calls | Why they are left alone |
|---|---|---|
| Made in dom0 or by qubesd: qube names, properties, sizes, state, help texts, qubesd error texts for start, stop, clone, remove, rename and settings | most of `qube_manager.py`, `settings.py`, `clone_vm.py`, `template_manager.py`, `bootfromdevice.py`, `about.py`, `informationnotes.py` | No other qube's text. `str()` of `CalledProcessError` names the command and exit status, never the output (`RunCommandThread`, `RefreshAppsVMThread`, `UpdateVMsThread`) |
| Typed by the user in dom0 | `firewall.py`, `backup.py:383` | The user's own text |
| From a qube, behind an allow-list | application comments in `appmenu_select.py` tooltips (`qubesappmenus/receive.py`: `[/a-zA-Z0-9.,:&()_ +-]`); `boot-mode.kernelopts.*` in `settings.py` (qubesd accepts `[A-Za-z0-9-.,_= ]` from a qube); paths from `get_path_from_vm()` | No `<` can get through |
| From the backup after it authenticated, or from dom0's qube list | restore and backup summary pages (`restore.py:240`, `backup.py:427`) | The qube holding the backup can't forge it without the passphrase; the first line is a table header |
| `admin.backup.Cancel` errors | `backup.py:492` | "Backup operation not running" or a permission error |
| Uncaught exceptions | `utils.handle_exception()` | No path found on which another qube's text reaches it |

## Known neighbours

Open PR QubesOS/qubes-manager#451 (not ours, October 2026, in conflict with `main` already) also adds
`qubesmanager/tests/test_restore.py` and touches `backup.py`, `restore.py` and `utils.py`; whichever lands
second rebases. Our open PRs there are #484 to #487; each still applies on top of this commit
(`git apply --check`). No issue or PR covers this bug (searched qubes-issues and qubes-manager, open and
closed).
