# Whonix/kloak#60: end-to-end test of the revised fix

When kloak starts, a newline in the compositor's runtime dir or socket name adds an extra variable to the environment kloak runs with. The variables go through `/run/kloak_wl_compositor_data`, which the service reads as its `EnvironmentFile`. The revised PR skips such entries while `find_wl_compositor` collects its candidates. I built kloak as a Debian package from master and from the PR commit, installed each one in a Debian 13.8 KVM guest, and ran the same script against both, and then against master again.

| | |
|---|---|
| PR | [Whonix/kloak#60](https://github.com/Whonix/kloak/pull/60), fixes [#59](https://github.com/Whonix/kloak/issues/59) |
| Base (master) | `bf7ab35694247ae2b122b64f05b6edf88013e8cd` |
| PR commit | `bbf2b2044ffdef22a4a169c67f47bbcaa0e11942`, tree `63321de2aa1a8cae31489f9104d857437224bf3f` |
| Run date | 16 Dec 2026 |

## Results

| Case | Base package | PR package | Base again (revert) |
|---|---|---|---|
| 1. Newline in the socket name, all three kloak AppArmor profiles enforcing | extra line `KLOAK_WL_INJECTED=from-wayland-socket` written | file not written, `No Wayland compositors found on active VT!` | extra line written |
| 2. Newline in `XDG_RUNTIME_DIR`, scanner profile in complain mode | extra line `KLOAK_XDG_INJECTED=from-user-xdg` written | file not written, `No Wayland compositors found on active VT!` | extra line written |
| 5. Named socket `wayland-labwc`, enforcing | `WAYLAND_DISPLAY=wayland-labwc` written | `WAYLAND_DISPLAY=wayland-labwc` written | `WAYLAND_DISPLAY=wayland-labwc` written |
| 3. Real labwc on tty1, enforcing | clean file, keyboard held by kloak, `hello` typed into foot | same | same |
| 4. Real labwc on tty1 plus both hostile listeners in the same tty1 session, enforcing | clean file, `hello` typed into foot, keyboard free at the check (see below) | clean file, keyboard held by kloak, `hello` typed into foot | clean file, keyboard held by kloak, `hello` typed into foot |

"Clean file" means it holds exactly these three lines:

```text
XDG_RUNTIME_DIR=/run/user/1000
WAYLAND_DISPLAY=wayland-0
KLOAK_EXIT_ON_WL_CONNECT_FAILURE=1
```

In case 4 of the first base run, my grab of the test keyboard 5 seconds after `systemctl restart kloak` succeeded, so kloak didn't hold it yet. The file was clean and both kloak processes were running. The revert run installs the same base package and kloak held the keyboard there, so I read this as start-up timing in that one run, not as a difference between the packages.

In case 5 the fake compositor is a plain socket, so `kloakwl` then exits with `Could not roundtrip Wayland display`. That case only checks which socket the scanner picks.

## Decisive lines

Case 1 on the base package (`logs/base.log`):

```text
--- /run/kloak_wl_compositor_data after Case 1 (AppArmor enforcing): newline in the socket name:
XDG_RUNTIME_DIR=/run/user/1000$
WAYLAND_DISPLAY=wayland-0$
KLOAK_WL_INJECTED=from-wayland-socket$
KLOAK_EXIT_ON_WL_CONNECT_FAILURE=1$
```

Cases 1 and 2 on the PR package (`logs/head.log`):

```text
NOT_WRITTEN (/run/kloak_wl_compositor_data absent)
log_error: ERROR: No Wayland compositors found on active VT!
```

Case 4 on the PR package (`logs/head.log`):

```text
/run/user/1000 entries: ['rt\nKLOAK_XDG_INJECTED=from-user-xdg', 'wayland-0', 'wayland-0\nKLOAK_WL_INJECTED=from-wayland-socket', 'wayland-0.lock']
processes named labwc on tty1: ['  12077 tty1     labwc', '  12078 tty1     labwc', '  12079 tty1     labwc']
XDG_RUNTIME_DIR=/run/user/1000
WAYLAND_DISPLAY=wayland-0
KLOAK_EXIT_ON_WL_CONNECT_FAILURE=1
GRAB_CHECK: EBUSY ([Errno 16] Device or resource busy), kloak holds the keyboard
typed text seen by foot: 'hello\n'
```

## Environment

| Component | Version |
|---|---|
| Guest | Debian 13.8 (trixie) generic cloud image, KVM, 4 vCPU, 3 GiB |
| Kernel | `6.12.121+deb13-amd64` |
| kloak | `0.9.2-1`, built in the guest with `dpkg-buildpackage -b` from each tree |
| labwc / foot / seatd | `0.8.3-1` / `1.21.0-2` / `0.9.1-1` |
| AppArmor | `4.1.0-1`, kloak, kloakwl and find_wl_compositor profiles in enforce mode |
| python3-evdev | `1.9.1-1` |

| Package | sha256 |
|---|---|
| base `kloak_0.9.2-1_amd64.deb` | `c81d28c4024e4c8f3f7ee4cce997e1c6320c26548063c5116e2f40cff58ac961` |
| PR `kloak_0.9.2-1_amd64.deb` | `6ca0c37cf163d566055e47def60f452de644b6db9cb31a373badec0c5af2ff7a` |

The base package hash is the same as in the 12 Dec run of the earlier PR commit. Both builds print the same number of warning lines (`logs/build.txt`).

KSM was on on the KVM host. This test measures no timing or memory, so KSM doesn't affect it.

A Qubes OS qube has no compositor on a virtual console for `find_wl_compositor` to find, and `kloak.service` points Qubes users to Qubes Event Buffering instead. That's why the test ran in a plain Debian guest with a real tty1.

## How the cases work

[`kloak-e2e.sh`](kloak-e2e.sh) runs every case. Run it as root in the guest with `base`, `head` or `revert`. The scanner matches compositors by process name on the active VT. So each hostile listener is a Python script started through a symlink named `labwc`, on tty1, as the unprivileged user. Case 4 starts both listeners and then the real labwc from one shell in the same tty1 session, so all three have tty1 as controlling terminal. A `uinput` keyboard stands in for real hardware. The script types `hello` and checks that it reaches a foot terminal through kloak.

I also ran `py_compile`, bandit, black and pylint on the changed file. They give the same result on base and on the PR commit, see `logs/lint.log`.

## Not covered

A physical keyboard, VT switching and multi-seat setups weren't tested. The runtime-dir case shows the extra line on the base only with the scanner's AppArmor profile in complain mode (or on a system without AppArmor). Socket names and runtime dirs with characters outside the allow-list, such as `wayland-test+1`, are now skipped. No compositor the scanner knows uses such names.

## Files

- [`logs/base.log`](logs/base.log), [`logs/head.log`](logs/head.log), [`logs/revert.log`](logs/revert.log): the three runs
- [`logs/build.txt`](logs/build.txt): package hashes, versions and build warning counts
- [`logs/lint.log`](logs/lint.log): lint on base and PR commit
- [`kloak-e2e.sh`](kloak-e2e.sh): the test script

Written with AI assistance: the AI rewrote the fix, ran these tests and wrote this page from the logs.

<!-- models: Whonix/kloak#60 -->
## Models used for each step of Whonix/kloak#60

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB/attribution.json, DEEP-ATTRIB: no record ties the finding to a session) |
| verification | Claude Opus 5.5 (this lane: .deb builds and base/head/revert runs in a Debian 13.8 guest, 16 Dec); earlier proof of the old commit by Claude Opus 5.5 (lane L5-e2e-whonix) and Gemini 4 Carbon (lane L5b); advisory reviewers Claude Fable 5.2 and Gemini 4 Carbon |
| code | Claude Opus 5.5 (this lane RESUBMIT-V3-Whonix-kloak, transcript /srv/lanes/RESUBMIT-V3-Whonix-kloak/out.jsonl: every assistant message claude-opus-5-5, direct Anthropic route then the AI-gateway Anthropic route after a provider failover; no refusal fallback). Replaces commit 2c0d2db6, whose author session is unknown per attribution.json |
| review | GPT 6.3 Astra: council round 1 plan, round 2 patch, round 3 shape (ship, tree 63321de2), GPT 6.3 Astra: body council round 1 (cut and reader), no earlier pre-posting review recorded (attribution.json) |
| text | Claude Opus 5.5 in prose_writer.py's clean session (writer gate fell through to Opus 5.5); cuts by GPT 6.3 Astra (body round 1); checklist removal, trailer order and the disclosure sentence by Claude Opus 5.5 (this lane); earlier body texts by Gemini 4 Neon and an unknown session |
| kind judgement | [bug:low] kept as filed; the judge of the held #59 issue-edit (Claude Opus 5.5) agreed; this lane (Claude Opus 5.5) found no new impact |
<!-- /models: Whonix/kloak#60 -->
