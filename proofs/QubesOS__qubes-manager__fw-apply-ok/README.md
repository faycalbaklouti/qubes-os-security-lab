# Qube Settings: OK after Apply starts a new "Allow full access" period (live, stock package)

In Qube Settings, a user ticks "Allow full access for 1 min" and clicks Apply, then waits until the minute has passed. Clicking OK then saves a new `accept` rule with a fresh 1-minute expiry, and the net qube applies it. This was run with the shipped qubes-manager 4.3.25-1 on bare-metal Qubes OS 4.3.2, in the real window, with real pointer clicks on the dom0 X display.

This folder is the proof of [QubesOS/qubes-issues#11395](https://github.com/QubesOS/qubes-issues/issues/11395), which is open as of 18 December 2026. No fix is proposed here.

Run 2 (11:06 to 11:10 UTC) has the full-screen captures and the video, and the numbers below are from it. Run 1 (10:25 to 10:27 UTC) is kept in `raw/run1-*`.

## Result (run 2)

After each step the script listed the firewall of the qube with `qvm-firewall work-test list`. Its EXPIRE column shows the time left, e.g. `+55s`. In the net qube it read the chain `qbs-10-137-0-11` with `nft list table ip qubes-firewall`.

| Step, time (UTC) | Firewall of the qube | Net qube chain |
|---|---|---|
| before (`s0`), 11:07:24 | 4 rules, nothing in EXPIRE | no plain `accept` |
| ticked, 1 min (`s1`), 11:07:43 | | |
| after Apply (`s2`), 11:07:47 | extra `accept` row, EXPIRE `+55s` | plain `accept` present |
| 75 s later, window open (`s3`), 11:09:01 | extra row gone | plain `accept` gone |
| after OK (`s4`), 11:09:08 | **new `accept` row, EXPIRE `+53s`** | **plain `accept` present again** |
| reopened Qube Settings: box ticked, "0 min" (`s5`), 11:09:16 | | |

`s0` to `s5` are the full-screen captures in `screen/`. After OK, the `--raw` listing showed the new rule with `expire=1797073802`.

Run 1 gave the same sequence (`+55s` after Apply, gone at 75 s, `+54s` after OK, plain `accept` back in the net qube).

[`raw/run2-issue.log`](raw/run2-issue.log) contains the commands and their full output. [`raw/run2-full-run.log`](raw/run2-full-run.log) has the same plus every click, key press and capture with timestamps.

## What was done

[`raw/issue-run.sh`](raw/issue-run.sh) drives the run, [`raw/k3.sh`](raw/k3.sh) holds the helpers, and [`raw/rec.sh`](raw/rec.sh) records the frames. As root in dom0:

1. The firewall of `work-test` was set with `qvm-firewall`: accept 192.0.2.10, dns, icmp, drop. An IP is used instead of a host name because the net qube has no DNS. An earlier attempt with `qubes-os.org` made `qubes-firewall` in the net qube fail to resolve the name and block everything ([`raw/attempt1-hostname-rule-netvm-could-not-resolve.log`](raw/attempt1-hostname-rule-netvm-could-not-resolve.log)).
2. `qubes-vm-settings --tab firewall work-test` was started as the desktop user on `:0`.
3. Pointer clicks with `xdotool mousemove --window <id> X Y click 1` on the real window, with coordinates read from a screenshot of it: tick "Allow full access for", click into the minutes box, Ctrl+A, `1`, click Apply.
4. Wait 75 s with the window open, then click OK.
5. Reopen Qube Settings and click Cancel.

After OK the script also ran `qvm-firewall --raw work-test list`.

## Environment

| Item | Value |
|---|---|
| Qubes OS | 4.3.2 (R4.3), bare metal |
| Xen | 4.19.6 (`xen-4.19.6-7.fc41`) |
| dom0 kernel | 6.18.64-1.qubes.fc41.x86_64 |
| KSM | off in dom0 (`/sys/kernel/mm/ksm/run` = 0; Xen page sharing 0). It doesn't matter here: the test checks when a rule expires, not timing performance or memory. |
| qubes-manager | 4.3.25-1.fc41, the shipped package, signed with key 1c3d9b627f3fada4. `rpm -V qubes-manager` was empty before and after. |
| Admin client | python3-qubesadmin and qubes-core-admin-client 4.3.36-1.fc41 |
| qubes-core-dom0 | 4.3.53-1.fc41 |
| Test qube | `work-test`, AppVM on fedora-44-xfce, running (IP 10.137.0.11 in run 2) |
| Net qube | `test-netvm`, AppVM, `provides_network=True`, `qubes-firewall` service on, running, no uplink |

Both qubes were created for each run and removed afterwards.

Upstream `main` at 55a87fe has the same `apply_rules()` code. So does `main` at a12e503 of 16 December 2026, because no commit since 55a87fe changed `qubesmanager/firewall.py`. It was not run live here. `main` is 4.4.0 and needs newer dom0 packages than 4.3.2 has.

## Screen captures

See [`screen/README.md`](screen/README.md). It covers six whole-screen PNGs, `screen/s0` to `s5`, and a WebM (VP9) video of the whole sequence with its caption file. The 75 s wait plays 10x faster in the video. It shows the mouse cursor, a ring and caption at each click, and captions for keys. These were drawn afterwards from the run log by [`raw/overlay.py`](raw/overlay.py), because the capture tool leaves out the pointer. An AI agent inspected all PNGs and several video frames visually. A locked KeePassXC test window from another test on the same machine is visible behind Qube Settings.

## Clean-up

`work-test` and `test-netvm` were removed (`qvm-check` reports both gone). qubes-manager was never changed: `rpm -q` shows 4.3.25-1.fc41 and `rpm -V` is empty. Two leftover qrexec "Operation execution" prompts were closed before run 2. They were `qubes.Filecopy` requests from a qube that no longer existed.

For run 2, the display state was saved first ([`raw/run2-display-state-before.txt`](raw/run2-display-state-before.txt)): screensaver timeout already 0, DPMS disabled, xfce4-screensaver not running. Do-not-disturb was turned on for the run and removed again afterwards, and the inhibitor was stopped. The screensaver and DPMS were left as found. At the end DPMS was enabled again. This run didn't do that, something else on the machine did.

## Not covered

- A second Apply (instead of OK) after the period ended. The code path is the same `apply_rules()` call, but these runs only clicked OK.
- Traffic from the qube. The net qube has no uplink, so the effect is shown in its nftables rules, not with packets.
- Upstream `main` (4.4.0) live. Only the unchanged code was compared.

Written with AI assistance: AI agents ran this test, Claude Opus 5.5 rewrote this page on 18 December 2026 and GPT 6.3 Astra reviewed the rewrite, with nothing checked by hand.

<!-- models: QubesOS/qubes-issues#11395 -->
## Models used for each step of QubesOS/qubes-issues#11395

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown |
| verification | unknown |
| review | earlier pre-posting review unknown (RESUBMIT-ATTRIB); this lane's council: round 1 plan critique by GPT 6.3 Astra, rounds 2 and 3 cut-only edits and reader by GPT 6.3 Astra |
| text | Claude Opus 5.5 (clean-context writer, prose_writer.py), cut-only edits by GPT 6.3 Astra (council), fact sheet, plan and restorations by Claude Opus 5.5 (this lane) |
| kind judgement | Claude Opus 5.5 and GPT 6.3 Astra (SEC-KIND-SWEEP-20261214, as that lane is configured; kept bug:low) |
<!-- /models: QubesOS/qubes-issues#11395 -->
