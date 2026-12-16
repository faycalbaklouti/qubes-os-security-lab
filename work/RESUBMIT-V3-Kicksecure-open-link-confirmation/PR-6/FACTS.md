# FACTS: Kicksecure/open-link-confirmation#6

Title (unchanged): Reject leading '-' arguments before browser invocation [bug:low]
Kind: bug, low. No security claim.

## Symptom
- `open-link-confirmation` is installed as `x-www-browser`. It hands its arguments to the browser (or, on a Whonix-Gateway, the editor) unchanged. An argument starting with `-` is parsed as a browser option instead of being opened as a link or file.
- Example shown on Qubes OS 4.3.2 in a Whonix-Workstation 18 qube with Tor Browser: `x-www-browser -CreateProfile <name>` makes Tor Browser create that profile.

## Who is affected and when
- Only a program that runs `x-www-browser` directly with an argument it doesn't control. `xdg-open`, Python's `webbrowser` and `qubes.OpenURL` already refuse a leading `-` (issue #5).
- With the default settings the user first sees the Confirm Open dialog showing the argument. The dialog is skipped when `link_confirmation_for_links=0`, and the script also skips it for the first link opened in a disposable.

## Cause
- The script passes `"$@"` to the browser without an end-of-options marker. Adding `--` doesn't fix it: Debian's `chromium` wrapper drops `--`, and Firefox ESR keeps parsing options after it (Debian container tests with real `chromium`, `firefox-esr` and `brave-browser` in #5).

## The change
- `preparation()`, which reads the arguments, now refuses any argument that starts with `-`. It shows a `Link Confirm Open ERROR` dialog and exits with 1 before the confirmation dialog, the Qubes TemplateVM redirect or any browser or editor runs.
- Trade-off: browser options passed on purpose (`x-www-browser --new-window <url>`) and relative file names starting with `-` are refused too. An absolute path (`/home/user/-file`) still works. Shown in the container run below: on the base `--new-window https://example.org/` reaches the browser as `[--new-window] [https://example.org/]`; with this commit it is refused (exit 1, browser not called).
- One commit, one file, +19/-1 (the previous head was +24/-1). The error dialog adds "For a file, use its absolute path." The repository keeps its tests in `org-ai-assisted/dist-ai`, so the PR adds no test.

## Why this design
- One check where the input is read covers every path (browser, editor on the gateway, TemplateVM redirect). It uses the same dialog pattern as the recursion guard in the same function.

## Verification
Where: Qubes OS 4.3.2, a throwaway Whonix-Workstation 18 qube (Debian 13.5, no net qube) with Tor Browser. Packages built from the base and from this commit with dpkg-buildpackage. All three arms used the same current upstream helper-scripts and msgcollector.
Before (stock package), dialog off: `link_confirmation_for_links=0 x-www-browser -CreateProfile olcv3_base` -> `x-www-browser-rc=0`, and profiles.ini gets `Name=olcv3_base`.
After (this commit): the same command with `olcv3_head` -> no profile (`NO_PROFILE_olcv3_head`). The same for an option after a URL (`x-www-browser https://check.torproject.org/ -CreateProfile olcv3_head_later` -> `NO_PROFILE_olcv3_head_later`). The refusal dialog waits for OK, so the 120 s timeout of the harness ended these runs (exit 124). In a container with a stand-in dialog the exit code is 1.
Reverted (stock reinstalled): `Name=olcv3_revert`, exit 0.
Default settings, before: the Confirm Open dialog offers to open `-CreateProfile olcv3_base_gui` in Tor Browser as a link (screenshot). After: the refusal dialog (screenshot).
Regression on this commit: a normal URL with the dialog off starts Tor Browser (`firefox.real --allow-remote https://check.torproject.org/`). With default settings it shows the usual Confirm Open dialog (screenshot).
Container (Debian trixie, stand-in browser that records its arguments): base passes all 8 cases unchanged. With this commit, the 4 cases with a `-` argument are refused (exit 1, browser not called): a leading `-`, a `-` after a URL, a browser option passed on purpose (`--new-window https://example.org/`), and a relative `-file.txt`. Two URLs, one URL, `/home/t/-file.txt` and `plain.txt` reach the browser with their arguments kept separate.
Container, TemplateVM redirect (stand-in for qvm-open-in-dvm): base passes `-CreateProfile x` to the tool. This commit refuses it without calling the tool and passes a normal URL unchanged.
The repository's CI suite (org-ai-assisted/dist-ai `open-link-confirmation-tests`): 63/63, 5/5, 1/1 on base and on this commit. CI skips fork PRs (the fork-PR guard in org-ai-assisted/developer-meta-files `reusable-dist-ai-tests.yml`), so it never ran on this PR.
Untested: the real qvm-open-in-dvm, a Whonix-Gateway, a plain Kicksecure install, and browsers other than Tor Browser (issue #5 has the Debian chromium/firefox-esr container tests).
Proof: PROOF_URL (README, full logs, three full-screen screenshots).

## Limits
- On a Whonix-Gateway, a link starting with `-` now gets this refusal (exit 1) instead of the gateway's "not supported" dialog (exit 0). Links never open on the gateway either way.
- A relative file name starting with `-` is refused (see the trade-off above).

## References
- Fixes #5

## Disclosure facts (for the last line, added by the lane, not the writer)
- Finding: unknown model (attribution.json).
- Patch: this revision written by Claude Opus 5.5 in this lane (the earlier commit was Claude Opus 5.5 too).
- Tests and the end-to-end run: run by Claude Opus 5.5 in this lane, on Qubes OS 4.3.2 and in a Debian trixie container. Screenshots checked by eye by the same agent.
- Text: written by Claude Fable 5.1 or Claude Opus 5.5 via prose_writer (whichever answered), cut by the council critic.
