from common import *
RAW = "/srv/qubes-lab/runs/completion-20261212/L1-e2e-dom0/raw/"
build = """# fc44 RPMs built the way Fedora/Qubes build them: rpmbuild of rust-notification-emitter.spec.in in a
# fedora:44 container with rust-packaging (system crates; Rust 1.100.0) and qubes-utils-devel/libs 4.3.19
# from yum.qubes-os.org r4.3 vm fc44.
# Build workarounds for Fedora 44 crate packaging (not related to this project): the spec's
# "BuildRequires: qubes-utils-devel" line was dropped from the crate subpackage (installed by hand instead), and
# empty README.md files were created for crates whose packaged sources lack the README.md that their
# lib.rs include_str!()s (endi, hashbrown, ordered-stream, toml_*, winnow, zbus*). cargo test: 7 passed.
# The PR targets main (1.2.0); the template has release4.3's 1.1.2. The PR commit was cherry-picked onto
# tag v1.1.2-r4.3 (857e8adc) without conflicts:
#   bp24 = v1.1.2-r4.3 + cherry-pick of ba5b801d  -> dc12156c5c62c89ea23b7e481287046a0ab350ae
before: official qubes-notification-agent-1.1.2-1.fc44 (signed, as installed in fedora-44-xfce)
        /usr/bin/qubes-notification-proxy-client sha256 59453e84cb62b24c23acee952e48b44c045f9271a192024dc8ecd665c9d72191
after:  qubes-notification-agent-1.1.2-1.l1notifbp24.fc44.x86_64.rpm  sha256 d9279d813211df3e363e7f29b233c19ca4868deb50678851b3685ddaceeb76ec
        /usr/bin/qubes-notification-proxy-client sha256 35e73c4e5c7b678ab2e0107377d1841aaeca2e18927f1ac6f1d81682b3f0bd81
# install: throwaway template clones of fedora-44-xfce; e2e-l1-ntpl keeps the official agent, e2e-l1-ntplp gets
# rpm -Uvh --oldpackage qubes-notification-agent-1.1.2-1.l1notifbp24.fc44.x86_64.rpm; one AppVM on each.
"""
readme = f"""# QubesOS/qubes-notification-proxy#24: end-to-end test

PR: https://github.com/QubesOS/qubes-notification-proxy/pull/24 ("client: return an error instead of exiting on
UnknownError"), head `ba5b801d01a25a20a3f5370d48ffc30c6a1931dd`, base `main`. Tested 2026-12-12 11:26-11:27 UTC.

Evidence tier: live, bare metal. The agent built from the PR commit (cherry-picked onto release 1.1.2, which is
what Qubes OS 4.3 ships in templates) was installed in a throwaway clone of fedora-44-xfce; the dom0 side is the
unchanged `qubes-notification-daemon-1.1.2-1.fc41` with `xfce4-notifyd-0.9.6`. KSM: off in dom0.

Environment: {ENV}

## What was run (in a qube, as the user)

```
N='gdbus call --session --dest org.freedesktop.Notifications --object-path /org/freedesktop/Notifications --method org.freedesktop.Notifications.Notify'
$N e2e 0 '' 'L1 test 1' 'category x-gnome.music' '[]' "{{'category': <'x-gnome.music'>}}" 8000
$N e2e 0 '' 'L1 test 2' 'plain notification right after' '[]' '{{}}' 8000      # 0.5 s later
$N e2e 0 '' 'L1 test 3' 'normal notification' '[]' '{{}}' 8000                 # ~8 s later (regression)
```

| | official agent 1.1.2 | agent with this PR |
|---|---|---|
| 1st call (dom0 rejects the vendor category) | `NoReply: Remote peer disconnected`; agent log: `panicked at src/bin/notification-proxy-client.rs:356:63: not yet implemented`, systemd restarts it (NRestarts 0 -> 1) | `org.freedesktop.DBus.Error.Failed: Notification rejected by dom0`; agent keeps running (same PID, NRestarts 0) |
| 2nd call 0.5 s later | `NameHasNoOwner ... activation request failed: unit is invalid`; nothing shown in dom0 | returns ID 2; shown in dom0 |
| 3rd call later (regression) | returns ID 2; shown | returns ID 3; shown |

Screenshots (full-screen captures of the dom0 display): `screenshots/before-fullscreen.png` (2 s after call 2: no
"L1 test 2" notification), `screenshots/after-fullscreen.png` ("e2e-l1-npr: L1 test 2 (after)" shown),
`screenshots/*-regression-fullscreen.png` (call 3 shown in both). Other lanes' qube status pop-ups and windows of the
shared test machine are visible too.

## Not covered

The exact `main` head (1.2.0) was not installed: Qubes OS 4.3 ships 1.1.2 in templates and dom0, and the PR commit
applies unchanged to 1.1.2. Notification actions and replies were not exercised.

Files: `raw/run-n24.log`, `traces.md`, `screenshots/`.
"""
tested = """Tested end to end on a bare-metal Qubes OS 4.3.2 machine: this commit cherry-picked onto the 1.1.2 agent that 4.3 ships (no conflicts), built as the fc44 RPM and installed in a fedora-44-xfce template clone; dom0 keeps `qubes-notification-daemon-1.1.2`. A `Notify` call with category `x-gnome.music` made the official agent panic (`not yet implemented`), and a second notification 0.5 s later failed with `NameHasNoOwner` and never appeared. With this change the first call returns `org.freedesktop.DBus.Error.Failed: Notification rejected by dom0`, the agent keeps running, and the second notification appears in dom0 (full-screen screenshots in the proof). Normal notifications work in both runs. Raw log, screenshots and traces: <PROOF_URL>"""
S = RAW + "shots/n24/"
write("sn24", dict(dir="QubesOS__qubes-notification-proxy__24", logs=[RAW + "logs/run-n24.log"], readme=readme, tested=tested, build=build,
      files=[[S + f, "screenshots/" + f] for f in ("before-fullscreen.png", "after-fullscreen.png", "before-regression-fullscreen.png", "after-regression-fullscreen.png")]))
