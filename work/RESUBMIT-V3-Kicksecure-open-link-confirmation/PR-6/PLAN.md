# PLAN: Kicksecure/open-link-confirmation#6 rework (code and text)

Author of this plan and of the code: Claude Opus 5.5 (this lane).

## Problem

`open-link-confirmation` (installed as `x-www-browser`) passes its arguments to the browser unchanged, so an argument such as `-CreateProfile name` is parsed as a browser option (shown earlier on Qubes OS 4.3.2 with Tor Browser: the profile was created). PR #6 (one commit, +24/-1, no reviews or comments) refuses such arguments, but it adds a one-caller function and a `--` in `qubes_redirect` that can never take effect once the upfront check exits.

## Code options

1. Keep the PR as is and only redo the body. Cheapest, no new end-to-end run. But the `--` hunk is dead code (the string passed in `qubes_redirect` is `"$*"`, which starts with the first argument, already refused), and the new function duplicates the dialog variables next to `preparation()`, which owns the input and already shows an error dialog and exits (recursion guard). The shape review would ask to remove both.
2. Move the check into `preparation()`, reuse its global `title`/`msg`/`question`/`button` and the recursion guard's dialog call, drop the `--` hunk. One place, +18/-1. Needs a new end-to-end run (the tree changes).
3. Pass `--` to the browser in `final()` instead of refusing. Rejected: issue #5's Debian container tests show Debian's `chromium` wrapper drops `--` and `firefox-esr` keeps parsing options after it.

Maintainers' preference: the script's own structure. The input is read in `preparation()`, which already holds an input check with an error dialog (the recursion guard, `exit 211`), so the check belongs there. Aaron Rainbolt's e09d277 restored separate arguments in `final()`; the check keeps them separate. No maintainer comment exists on #6. I pick option 2.

The dialog call keeps the recursion guard's form (no `|| true`): if the dialog itself fails, the ERR trap shows the script-bug dialog and still exits 1, so the browser never runs either way.

## Tests and commits

The repository keeps no tests in-tree. Its AGENTS.md says they live in `org-ai-assisted/dist-ai` and CI runs them on PRs (but not on fork PRs). So: one fix commit, no test commit; the dist-ai suite is run on base, the old head and the new head as evidence; a dist-ai test for the refusal is a tracker follow-up (non-security, no submission). Title and commit subject stay `Reject leading '-' arguments before browser invocation`, so the title doesn't change.

## Text options

- A. Rewrite the body from FACTS.md with prose_writer: two or three visible sentences (what breaks, the fix, why not `--`, the trade-off), then the bold Testing and verification fold (three to five sentences plus the decisive lines), `Fixes #5`, the disclosure sentence. Drops the long trace folds, the screenshots in the visible text and the TemplateVM `--` claim.
- B. Keep the L5b body and edit it. Rejected: it describes code that no longer exists (`--` in `qubes_redirect`), the testing text is bare visible prose (against the 15 Dec rule), and it was drafted by a Gemini lane.

Examples for the writer: this repository has one merged PR (#2, 2018, empty body) because the maintainers push directly. I use three merged PRs from `Kicksecure/helper-scripts` (same organisation): #13, #19 and #25 by ben-grande. The organisation's PR template has a "Legal agreements accepted" checkbox. Ticking it is the account owner's statement, so the body leaves it out (as the current #6 body and the Whonix-onion-grater lane do); the judge gets a note.

Kind: `[bug:low]` kept (same tag as issue #5; `xdg-open`, Python `webbrowser` and `qubes.OpenURL` already refuse a leading `-`, so only a caller that runs `x-www-browser` directly with an untrusted argument is affected). No security claim.

## Verification plan

On the aws main Qubes OS 4.3.2 lab, a throwaway AppVM from `whonix-workstation-18`, no net qube: install the base `.deb` (stock), run `link_confirmation_for_links=0 x-www-browser -CreateProfile <name>` and check Tor Browser's `profiles.ini`; install the new-head `.deb` (patched) and repeat, plus the default path with the dialog (full-screen dom0 screenshot); reinstall base (reverted) and repeat; regression on the new head: a normal URL reaches Tor Browser, and the default Confirm Open dialog still appears. Also, with `/run/qubes/this-is-templatevm`, a stand-in `qvm-open-in-dvm` is not called for a `-` argument but is called for a normal URL. Remove the qube afterwards.

## Decision after round 1

Code option 2 and text option A, with round 1's accepted points (RESPONSES.md): Firefox ESR wording, the extra argument cases (container harness with a recording stand-in opener, plus the later-argument case on Qubes), a matched before/after dialog pair on one qube, and the dialog hint for files. The legal checkbox is left to the user (judge note).
