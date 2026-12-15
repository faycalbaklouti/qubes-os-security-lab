# Facts for the text of QubesOS/qubes-core-agent-linux#715 (code kept, 14 Dec 2026)

For the prose step. Written by Claude Fable 5.2 on 14 Dec 2026 from the final diff (commit `032b7322`, tree
`ed0ed97a`), the published proof page and its logs. The thread was read at 21:26 UTC.

Each line is one fact with a suggested place: V visible, F fold, P proof folder only, X drop. The letter in brackets
is the reason a visible fact has: S symptom, C cause, W why this fix, T verification, L limit, R reference.

Proof page (already published, covers this exact tree):
https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cd09e801f9a4bca6ba639a3c441d1afec12084c0/proofs/QubesOS__qubes-core-agent-linux__qubes-open-desktop-entry/README.md
File names below are relative to that folder.

## The change as it is now

- Commit `032b7322` on `main` `573c5c05`, tree `ed0ed97a857e6f21a25967663a565b6c7331fb69`. The tree is the one of the
  PR head `eb8df404`; only the commit message differs (the tool co-author trailer is gone).
- Diff against `main`: 1 file, 8 insertions, in `qubes-rpc/qubes-open`.
- Commit subject, unchanged: "qubes-open: refuse to open desktop entries". The PR title is that subject plus
  ` [sec:mid]` (set by a judge on 14 Dec, 21:05 UTC).
- Commit message: `PR-715/commit-msg.txt`. Its first sentence names programs, so the text needs its own first
  sentence (D2.1).

## Security grounds (D4.1), each slot from evidence

| Slot | Fact | Source |
|---|---|---|
| Attacker | A compromised qube that the policy lets call `qubes.OpenInVM` on another qube. It controls the name and the content of the file it sends. | `f01_run.py` (the calling qube's commands) |
| Boundary | Between two qubes: the target qube is asked to show a file and runs a command of the sender's choice as its user instead. | `logs/stock-fc44.log`, `logs/stock-deb13.log` (marker lines with `uid=1000(user)`) |
| Precondition | The target qube runs an Xfce session (the default Fedora and Debian templates). The default policy asks the user before a call to a non-disposable qube, and that prompt doesn't show the file name. A disposable target needs no confirmation; there the command runs only inside the new disposable. | README "Environment" (policy line), repository file `qubes-rpc/policy` default; README "Not covered" for the disposable |
| Shown | On Qubes OS 4.3.2, `qvm-open-in-vm --view-only` with a file named `report.desktop` ran its `Exec=` line in target qubes based on fedora-44-xfce and debian-13-xfce with qubes-core-agent 4.3.48. With the change the file was refused and nothing ran. The test policy was `allow` for the two test qubes, so no prompt was involved. | README "Result"; the four logs |

Limits of the claim: the prompt was not part of the test (the policy line was `allow`). GNOME, KDE and Whonix
templates were not run; `exo-open` is not used there. A disposable target was not run.

## Fact list

| # | Fact | Place | Source |
|---|---|---|---|
| 1 | A qube that may call `qubes.OpenInVM` on a qube with an Xfce session can run a command there by sending a file named `*.desktop`, also with `--view-only`. | V [S] | README "Result" |
| 2 | Who: target qubes on the default Fedora and Debian Xfce templates. | V [S] | README "Environment" |
| 3 | Cause: `xdg-open` picks `exo-open` on Xfce, because `XDG_CURRENT_DESKTOP` from the session wins over the `DE=generic` that qubes-open exports. `exo-open` runs the `Exec=` line of a local `.desktop` file. The received file has mode 0600, or 0400 with `--view-only`; the mode makes no difference. | V [C], two sentences | commit message; `logs/stock-fc44.log` (`XDG_CURRENT_DESKTOP=XFCE`, `exo` version) |
| 4 | The change: qubes-open refuses a file that `xdg-mime query filetype` reports as `application/x-desktop`, with a message on stderr and exit status 1, before `xdg-open` runs. | V [W] | diff |
| 5 | Why the MIME type and not the file name: a desktop entry is a launcher, not a document, and the type is what the desktop itself reports. On the Windows agent the maintainer declined a list of blocked extensions (QubesOS/qubes-core-agent-windows#21). | V [W], only if a maintainer would ask | QubesOS/qubes-issues#11364 |
| 6 | Behaviour beyond the bug: the refusal applies on every desktop, not only Xfce. `xdg-mime` also reports the type for `*.DESKTOP` and `*.kdelnk`; on Xfce those were not run before (they went to `xfce4-panel --add=launcher`) and are refused now. On GNOME or KDE a received `.desktop` file is refused instead of opened. | V, one clause (D2.3) | README "Result", last paragraph; "Not covered" |
| 7 | What the user of the target qube sees: the existing dialog of `vm-file-editor`, "Unable to handle mimetype of the requested file (exit status: 256)!". | F | `logs/fixed-fc44.log` (`dst dialog:` line) |
| 8 | Live result: with qubes-core-agent 4.3.48 the `Exec=` line ran on both templates, with and without `--view-only`. With the change it was refused on both and no marker file appeared. | V [T], with the table | README "Result" |
| 9 | How the change was installed: Fedora, an RPM built from v4.3.48 plus the change. Debian, the patched script copied over the packaged one, no .deb built. | V [T] for Fedora in a few words; the Debian detail is the one untested item (fact 13) | `logs/build.txt`, `logs/template-prep.txt` |
| 10 | Other files open as before: `.txt`, `.html`, `.pdf` and `.png` started the same viewers before and after, on both templates. | V [T], one clause | README "Result", last column |
| 11 | `qubes.OpenURL` also calls qubes-open. `xdg-mime query filetype` prints nothing for a URL, so URLs open as before. Checked with xdg-utils 1.2.1 in a Debian 13 container, not through the live service. | F | current PR body, fold "URL handling"; not in the proof folder |
| 12 | Repository checks: `./run-tests` 35 tests pass and CI's shellcheck line is clean over 113 files, on `main` and on the commit. The repository has no unit test for qubes-open. | F | lane folder `PR-715/ci-logs/` |
| 13 | Not run: GNOME, KDE and Whonix templates, a disposable target, and a .deb build. | V [L], one sentence | README "Not covered" |
| 14 | No screenshot exists: the test system's display capture showed the text console, so the dialog is recorded as the process line in the log. | P | README "Not covered" |
| 15 | Test system: nested Qubes OS 4.3.2, KSM on at the outer host. Nothing measured depends on timing or memory. | X in the visible text (D2.5); the release only | README "Environment" |
| 16 | This is the Linux side of QubesOS/qubes-issues#11364, where our earlier text said Linux qubes were not affected. That was wrong for Xfce templates. | V [R], one sentence | current PR body; issue #11364 |
| 17 | Reference line: `Related to QubesOS/qubes-issues#11364`. No issue exists for the Linux side alone; the PR carries the explanation. | V [R] | - |
| 18 | Proof link: the page above, one link. | V [R] | - |

Visible limit: fact 13 is the one limitation sentence.

## One example (D1.3)

The table of fact 8, at most these rows (README "Result"):

| Target | `report.desktop` with `--view-only` | `.txt` / `.html` / `.pdf` / `.png` |
|---|---|---|
| Fedora 44 Xfce, qubes-core-agent 4.3.48 | `Exec=` ran as `uid=1000(user)` | geany / firefox / atril / ristretto |
| Fedora 44 Xfce, with this change | refused, "Unable to handle mimetype" dialog | same viewers |
| Debian 13 Xfce, with this change | refused, same dialog | same viewers |

## Folds

The body on the PR already has the runs as folds (before and after, Fedora and Debian). They are still right for
this tree. Two things to fix in them: the qube names `e2e-u12v-src` and `e2e-u12v-dst` and the marker name
`u12v-PWNED-<case>` are lab names (D2.5); name the qubes by role (`work`, `target`) and the marker file plainly. The
`dom0 boot_id` line and the `/run/lightdm` path can go.

## What the body on the PR says that needs to change

Read at 21:26 UTC (`snap/latest/body-715.md`, 20,629 characters). Write the text again from this list (D2.9).

- The first paragraph, "Security grounds: ...", was added by a judge on 14 Dec after a council of its own. Keep its
  content; it matches the table above.
- The visible text has a 5-line code block and a table; D1.3 asks for one example.
- "(nested lab)" and the lab names above.
- The `Models used:` line is missing.

## Model record for the `Models used:` line

| Step | Model | Source of the record |
|---|---|---|
| finding | Gemini 4 Carbon | `RESUBMIT-ATTRIB/attribution.json`, entry for this PR |
| verification | Claude Opus 5.5 (live runs, 12 Dec); Claude Fable 5.2 (repository checks and tree comparison, 14 Dec) | same entry; this lane |
| patch | Claude Opus 5.5 (12 Dec). Claude Fable 5.2 reviewed it as code author on 14 Dec and kept it; it only removed the trailer from the commit message. | same entry; this lane |
| review | Claude Opus 5.5 (judge, 12 Dec); GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon (shape round, 14 Dec) | same entry; council RCALW2B-715 round 1 |
| text | the model of the prose step. The body now on the PR is by Claude Opus 5.5. | same entry |

Suggested line, with the text step open: `Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5
and Claude Fable 5.2, patch by Claude Opus 5.5, review by Claude Opus 5.5, Claude Fable 5.2, GPT 6.3 Astra, Gemini 4
Neon and Gemini 4 Carbon, text by <model>.`

## State of the thread

Read from the hourly snapshot taken at 21:26 UTC on 14 Dec 2026: open, not a draft, head `eb8df404`, base `main`. No
review, no review comment and no comment by a person; the only comment is the Codecov bot's. The title and the first
paragraph were edited by a judge at 21:05 UTC.
