# EXP-U53 summary: split-browser bookmarks, live check of U8-05

The live check is done, and it downgrades U8-05. On Qubes OS 4.3.2, bookmarks that a compromised disposable plants in `qubes-app-split-browser` 0.17.5 do open privileged `about:` pages with the system principal, and `file://` and `resource://` addresses, in later disposables. But no attacker code ran in any browser, `chrome://` pages were refused, and nothing reaches the attacker. So this is hardening without a demonstrated security impact. I propose `[bug:low]`, and the priority judge should confirm it. Under the user's decision of 14 Dec (non-security submissions stopped), I wrote a tracker note with the proof instead of PR text, and queued nothing in the judge queue.

## Findings

| # | Kind (proposed) | Component | Boundary | Config | Evidence | Result |
|---|---|---|---|---|---|---|
| 01 | `[bug:low]`, hardening, no security impact shown | `qubes-app-split-browser` 0.17.5 (`3bf9c08`): `sb.js`, `split-browser-bookmark`, `split-browser-login`, `sanitize_utf-8` in `split-browser` | compromised disposable to persistent bookmark store to later disposable; no break shown | opt-in contrib package; UTF-8 part needs the opt-in `20-utf-8.bash` | nested Qubes OS 4.3.2 on KVM (KSM on at L0), packages built as shipped, three browsers; script harness | stock fails, patched passes in all three browsers, stock reinstalled fails again; regression clean |

Tracker note and proof: `proof-for-publish/qubes-app-split-browser__bookmark-principal/README.md` (the same text is in `finding-01/report.md`). Patch: `finding-01/patch/` (3 commits on `3bf9c08`, tree `18b47a002b2a`, the tree that ran live). Clean surfaces: `covered-clean.md`.

## U8-05 claims against the live runs

| U8-05 claim | Live result |
|---|---|
| Planted bookmarks load with the system principal | Confirmed for `about:config`, `about:preferences`, `about:debugging`, `about:support` (parent process). `file://`, `view-source:file://` and `resource://` load with their own principals. |
| `chrome://` loads | Refuted: refused even with the system principal, in all three browsers. |
| `javascript:` runs | Refuted: `javascript:` and `data:` bookmarks stayed `about:blank`; the `IOUtils.writeUTF8` probe file was never created. |
| UTF-8 mode passes ESC, CR and bidi characters | Confirmed, opt-in only: ESC, CR, U+202E, U+2028, U+061C, U+200F were stored raw; a CR hides the URL column of that bookmark in the rofi chooser. A visible bidi reversal was not shown (the CR cut that row first). |
| Background process flood from many `bookmark add` requests | Not a problem: `flock` serializes the writes; five requests sent at once were all saved. The prototype commit for it was dropped. |
| Severity MEDIUM (security) | Downgraded to `[bug:low]`: no code execution, no data back to the attacker, a user pick is needed, planting http(s) bookmarks is by design, and Firefox opens its own bookmarks with the system principal too (`openTrustedLinkIn`, Places code). |

## Where and how it ran

Private nested lab on aws3 (`u53`): dom0 `qubes-core-dom0-4.3.53`, `xen-hypervisor-4.19.6-7`, dom0 boot_id `a8edcc3b-52eb-43a0-99ca-b28caec4a18b`, KSM on at L0 (no timing or memory claim depends on it). Persistent qube on `fedora-44-xfce` with `qubes-split-browser-0.17.5-1.fc44` (stock) or `0.17.5-2.fix.fc44` (patched), both built from `3bf9c08` with the repository's spec; `rpm -V` clean after every swap. Disposable templates: `fedora-44-xfce` with Firefox 162.0 and the matching `qubes-split-browser-disp` RPM; `debian-13-xfce` with Firefox 153.9.0esr, the stock deb, and for the patched run the patched `sb.js` in `/usr/local` (hashes logged); `whonix-workstation-18` with Tor Browser 15.0.17 and the stock or patched deb. Marionette was enabled in the disposable templates only to read tab principals. The compromised disposable was simulated by writing request lines as `user` to `/run/split-browser-disp/from-firefox`, the same channel `sb.js` uses.

Arms: stock (Firefox 162.0 bookmark flow through the real rofi chooser, plus newtab runs on ESR and Tor Browser), patched (Firefox 162.0 chooser flow plus clean newtab runs on ESR and Tor Browser, sent after the browser window existed), stock reinstalled (Firefox 162.0). UTF-8 mode had its own three arms with fresh URLs. Script harness: stock 5 of 7 fail, patched 7 of 7 pass, reverted 5 of 7 fail; `./scripts/run-shellcheck` clean on the patched tree.

Regression with the patch (all pass): Ctrl-d save and reopen, decoded UTF-8 URL with a space, two URLs in one newtab, Ctrl-Shift-u restart, download with a matching hash, Ctrl-Shift-s opening the dom0 copy prompt, print to PDF, login autotype from the "Log into" chooser (form received `u=alice&p=s3cr3tpass`).

Not covered: Mullvad Browser; `about:config` on the stock ESR and Tor Browser runs and `about:support` on the stock Tor Browser run (the first request arrived before the browser window existed). Infrastructure failures are kept in `finding-01/poc/raw/results/failed-runs/`: three qrexec vchan timeouts while a disposable started, and one manual `/usr/local` install that Whonix's Tor Browser AppArmor profile denied (related to rustybird/qubes-app-split-browser#5; the packaged install works).

## Duplicate check (14 Dec)

Both upstream heads are `3bf9c08` (`git ls-remote`). rustybird/qubes-app-split-browser has 0 PRs and 9 issues, none about bookmarks or principals (#5 is the related AppArmor report). QubesOS-contrib/qubes-app-split-browser has only version-bump PRs. Tracker `docs/submissions.md` and the judge queue (items, claimed, done, held) have no split-browser entry. Advisory 57's split-browser patch covers mawk/gawk and cookies, not this. No duplicate.

## What I suggest for the tracker

Coverage page row U8-05: change "Held, needs a live Firefox check" to "Tracker only. Live check on Qubes OS 4.3.2 in Firefox 162.0, ESR 153.9 and Tor Browser 15.0.17: planted `about:` bookmarks open with the system principal and `file:`/`resource:` bookmarks load in later disposables, but no script ran, `chrome://` was refused and nothing returns to the attacker. Hardening, `[bug:low]`; the null-principal change blocks all of them." with a link to the proof README once published. The proof folder is ready for `publish_and_push.py`.

## Notes on the prototype patch

- Commit 1 (`sb.js`, one line) is the whole browser-side fix; the clean ESR and Tor Browser runs had the stock persistent side and still refused everything.
- Commit 2 duplicates commit 1 for opening bookmarks and changes behaviour: a user's own `about:` or `file:` bookmarks stop opening. An upstream maintainer may want only commit 1, or only the `add` check. The commit message says so.
- Commit 3's `sys.stdin.reconfigure(newline="\n")` is a no-op on Linux (stdin already splits on `\n`); it could go.
- I fixed the commit messages in this session (tree unchanged): commit 1 wrongly said command-line URLs were affected (only `split-browser-bookmark get` uses `newtab`; command-line URLs go to the browser's argv), commit 3 claimed a bidi reversal that wasn't shown, and two subjects were over 60 characters. All three now pass `style-check --kind commit-msg` with 0 failures and 0 warnings; `--kind shape` passes (24 changed code lines).
- The patch code was written by Gemini 4 Neon in attempt 1. Under the 14 Dec rules, any upstream submission needs a Fable-written patch.

## Checks run on the texts

`style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab` on the README: 0 failures, 0 warnings (INFO only: topic passives and list subjects, re-read and kept). The spaCy detectors ran through the wrapper. Leak scan of the proof folder: no lab qube or host names, internal paths, lane IDs or public IPs; logs use role names (`persist`, `fedora-dvm`, `debian-esr-dvm`, `whonix-dvm`); the persistent qube's name is covered in rofi title bars only, and the README says so.

## Model provenance

Finding: EXP-U8 (its transcript is not on aws2, so the model is not recorded). This lane: attempt 1 had 179 Claude Opus 5.5 and 93 Gemini 4 Neon messages (refusal fallback); this session has 65 Claude Opus 5.5 and 19 Gemini 4 Neon messages. Gemini 4 Neon wrote the prototype patch code, the script harness, the lab setup scripts and the first versions of both test drivers. Claude Opus 5.5 wrote the package swap and pipeline scripts, the driver changes (retry, serial runs), the commit messages, this summary, `covered-clean.md`, the report and the proof README, and the redaction and proof-building scripts, and ran the diagnosis and reruns. There was no separate cross-family review of the downgrade; a judge may want one.

## Cleanup

The private lab `u53` on aws3 is gone: QEMU (PID 1941095), the serial proxy and the ssh mux were stopped by exact PID, and `/srv/e2e/u53` is deleted. No shared host, shared lab or lock was used. The scratch clones and build trees on aws2 are deleted; everything needed is in this lane dir.
