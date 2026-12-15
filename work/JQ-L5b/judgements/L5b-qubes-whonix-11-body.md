# L5b-qubes-whonix-11-body: done

Target: https://github.com/Whonix/qubes-whonix/pull/11 (in-place body edit, posted 2026-12-13T02:27Z with add_traces.py through `JQ-L5b/apply.py`).
Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6231894643f731e1e3cd2fb5de27dd07f67bfc32/proofs/Whonix__qubes-whonix__11/README.md

## Gates
1. PR open, not draft, head `b392e8c99823268eec6174476fe0cd23a01c4b82` = the head the proof built. 0 comments, reviews or threads; nothing quoted or answered.
2. Proof: `.deb` builds of base f4176a73 and head b392e8c9 in a whonix-workstation-18 clone, boot after an IP change with a symlink to a root-owned 0600 file and a FIFO in the home config paths. Before: root file rewritten (sha 231c7e3f -> 5560c295, default_ws -> 10.137.0.231), service stuck in activating/start with replace-ips running. After: both paths refused, root file unchanged, service active/exited. Regression on head: regular ~/.xchat2/xchat.conf and /etc/resolv.conf updated (the regression qube's template got the head replace-ips, hash 3cca3cb7 in the lane's supplements.log). 9/9 unit edge cases. Passes.
3. Clarity: the lane draft was close; tightened the lead to say who can do what (unprivileged user, symlink to a root-owned file, FIFO hang) and made the trade-off precise (any path through a symlinked file or parent directory is skipped, per the code and unit check 5), where the old body said only "dotfile symlinks".

## What changed against the lane draft
- Plain-English lead and change paragraph; trade-off made exact.
- Key lines kept visible, with comment lines describing the setup instead of a long parenthetical.
- Kept a small unit fold (11 lines) because it covers cases the live run doesn't (symlinked parent directory, `..`); four folds in all: before, after, regression, unit.
- Kept the untested IPv6 scope. Lab qube names e2e-l5-ws / e2e-l5-olc -> test-ws / test-ws2 in the folded traces.

## Rendered check
Live body identical to the dump (19315 chars), OPEN, head unchanged, <details> 4/4, fence lines 10, disclosure last. GitHub render: 4 <details>, 5 <pre>, no stray fence. Logged with log_action.sh.
