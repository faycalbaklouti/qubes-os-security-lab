# L5b-open-link-confirmation-6-body: done

Target: https://github.com/Kicksecure/open-link-confirmation/pull/6 (in-place body edit, posted 2026-12-13T02:17Z with add_traces.py through `JQ-L5b/apply.py`).
Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e5bb7af4732d7931e29bf5426f3be481bb4b2ce3/proofs/Kicksecure__open-link-confirmation__6/README.md

## Gates
1. PR open, not draft, head `8342bc5541e3d5b89f6940d4abe7a580aac7bc37` = the head the proof built. 0 comments, reviews or threads; nothing quoted or answered, no maintainer request.
2. Proof: `.deb` builds of base 064fb33c and head 8342bc55 in a whonix-workstation-18 clone on nested Qubes OS 4.3.2. Before: with `link_confirmation_for_links=0`, `x-www-browser -CreateProfile l5inject_base` exits 0 and Tor Browser's profiles.ini gains `Name=l5inject_base`. After: exit 1, `NO_INJECTED_PROFILE`, error dialog (screenshot). Regression on head: a normal URL still gets the Confirm Open dialog and starts Tor Browser with it (ps output, screenshot in the proof). Passes, with the scope limits below written into the body.
3. Clarity: fixed a factual error and stated untested scope (below).

## What changed against the lane draft
- The draft's lead (and the proof README) said open-link-confirmation passes arguments "to the configured browser after `--`" and that Tor Browser parsed `-CreateProfile` after `--`. The base script sets `open_in_tool_extra_opts=""` and runs `"${open_in_tool_bin}" ${open_in_tool_extra_opts} "$@"` (no `--`), and the regression log shows `/usr/bin/torbrowser https://check.torproject.org/` with no `--`. The body now says the argument goes straight to the browser, and attributes "`--` isn't enough" to the Debian container tests in #5.
- Added the scope and trade-off from #5 that a maintainer needs: xdg-open, Python webbrowser and qubes.OpenURL already refuse a leading `-`; relative file names starting with `-` are now refused. Added that the base demo turned the dialog off, which the script also does for the first link in a disposable (lines 426-436 of the base script).
- Not tested, now stated: base GUI step never ran (base clone had msgcollector 3:17.3-1 without generic_gui_message.py, exit 127; head had 3:18.2-1). The TemplateVM step used a mock in place of qvm-open-in-dvm and the log doesn't show the arguments it got, so the draft's "passed `--` before normal URLs" is cut. The real qvm-open-in-dvm accepts `--` (usage line on main and release4.3), which the body cites instead.
- Screenshots: kept the error dialog (shows the new user-visible behaviour). Dropped the normal Confirm Open dialog and the blank, still-loading Tor Browser window: they repeat the regression log and stay in the proof README.
- Folds: before, after, regression. The bash -n / shellcheck -S error fold became one sentence.
- Lab qube name e2e-l5-olc -> test-ws and the internal run path prefix -> /root/e2e/ in the folded traces (the screenshot title bar still shows the qube name; images can't be edited).

## Rendered check
Live body identical to the dump (14295 chars), OPEN, head unchanged, <details> 3/3, fence lines 8, disclosure last. GitHub render: 3 <details>, 4 <pre>, 1 <img> pointing at the tracker raw URL (checked: HTTP 200, image/png, 61003 bytes via media.githubusercontent.com). Logged with log_action.sh.
