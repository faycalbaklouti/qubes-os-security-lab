# Whonix/kloak#60 end-to-end test

I built kloak from the base and from the PR head as Debian packages, installed each one in a Debian 13.8 KVM guest, and ran the same tests against both. On the base package, a newline in the Wayland socket name or runtime dir ends up as an extra line in `/run/kloak_wl_compositor_data`. The PR head package rejects both and does not write the file. A real labwc session on tty1 still works with it.

## What was tested

PR: [Whonix/kloak#60](https://github.com/Whonix/kloak/pull/60)

| | SHA |
|---|---|
| Base | `bf7ab35694247ae2b122b64f05b6edf88013e8cd` |
| PR head | `2c0d2db6b334e113492f7ebdc0fc529ad5d04fa4` |

## Environment and versions

| Component | Version |
|---|---|
| Guest OS | Debian 13.8 (trixie), KVM guest |
| Kernel | `6.12.121+deb13-amd64` |
| Console | virtual console tty1 (`fgconsole` prints `1`) |
| Seat manager | seatd |
| Compositor | labwc `0.8.3-1` |
| AppArmor | apparmor `4.1.0-1` |
| evdev bindings | python3-evdev `1.9.1-1` |

AppArmor loaded all three kloak profiles in enforce mode: `/usr/bin/kloak`, `/usr/bin/kloakwl` and `/usr/libexec/kloak/find_wl_compositor`.

Both builds are `kloak_0.9.2-1_amd64.deb`:

| Build | `.deb` sha256 | `find_wl_compositor` sha256 |
|---|---|---|
| Base `bf7ab356` | `c81d28c4024e4c8f3f7ee4cce997e1c6320c26548063c5116e2f40cff58ac961` | `2cec85101cf314a473c4536a9c4161f59c5d3e386b654d3869d282602a8e65fb` |
| Head `2c0d2db6` | `34db99c8d2dce7f2a79e2decd3973a27b5e79f3ae6760c71bd4a99d55d4029ce` | `8b676ec18e8cf543d225320e744e43a59dd9107935cdb4e14d722123650f109f` |

KSM was enabled on the KVM host (`/sys/kernel/mm/ksm/run` = `1`) to give the host more test capacity. This is a functional test with no timing or memory measurements, so KSM doesn't affect the results.

### Why a KVM guest and not a Qubes qube

A Qubes PVH qube has no virtual console Wayland compositor, so `find_wl_compositor` has nothing to find there. The comments in `kloak.service` also say that Qubes uses Qubes Event Buffering in place of kloak. The code this PR changes only runs on a normal desktop where a compositor such as labwc runs on a VT. That is why I used a plain Debian guest with a real tty1.

## Reproduction

[`kloak-e2e.sh`](kloak-e2e.sh) runs the full sequence. Run it once with `base` and once with `head`:

```sh
sudo dpkg -i kloak_0.9.2-1_amd64.deb
sha256sum /usr/libexec/kloak/find_wl_compositor
sudo aa-status | grep -E "kloak|find_wl"
sudo ./kloak-e2e.sh base
sudo ./kloak-e2e.sh head
```

Case 1 binds a socket named `wayland-0\nKLOAK_WL_INJECTED=from-wayland-socket` inside `/run/user/1000` from an unprivileged `user` process named `labwc` with `/dev/tty1` as its controlling terminal, while all three AppArmor profiles are enforcing. Case 2 puts `/run/user/1000/rt\nKLOAK_XDG_INJECTED=from-user-xdg` in `XDG_RUNTIME_DIR` with `/usr/libexec/kloak/find_wl_compositor` in complain mode (matching non-AppArmor local Wayland installs). Case 3 runs real `labwc` via `seatd` on `tty1` with a `uinput` keyboard attached under enforcing AppArmor.

## Results

| Scenario | Base `bf7ab356` DEB | PR #60 head `2c0d2db6` DEB |
|---|---|---|
| Hostile `WAYLAND_DISPLAY` socket name in `/run/user/1000` (AppArmor enforcing) | Injected `KLOAK_WL_INJECTED=from-wayland-socket` line written to `/run/kloak_wl_compositor_data` | Rejected; `/run/kloak_wl_compositor_data` not written |
| Newline-injected `XDG_RUNTIME_DIR` (AppArmor complain / non-AppArmor) | Injected `KLOAK_XDG_INJECTED=from-user-xdg` line written to `/run/kloak_wl_compositor_data` | Rejected (`Unsafe XDG_RUNTIME_DIR value!`); `/run/kloak_wl_compositor_data` not written |
| Real `labwc` Wayland compositor on `tty1` + `uinput` keyboard (AppArmor enforcing) | Works | Works; `/run/kloak_wl_compositor_data` clean, `kloak` + `kloakwl` active, `EVIOCGRAB` returns `EBUSY` |

## Regression check

Real `labwc` on `tty1` created `/run/user/1000/wayland-0`. With the head package, `find_wl_compositor` wrote `/run/kloak_wl_compositor_data` containing only `XDG_RUNTIME_DIR=/run/user/1000`, `WAYLAND_DISPLAY=wayland-0`, and `KLOAK_EXIT_ON_WL_CONNECT_FAILURE=1`. Both `/usr/bin/kloak` and `/usr/bin/kloakwl` stayed active with all three AppArmor profiles enforcing, and a second `EVIOCGRAB` on the `uinput` keyboard returned `EBUSY`, confirming that `kloak` held the exclusive grab.

## What was not covered

I didn't test a physical keyboard or switching between VTs on a multi-seat setup. A kernel `uinput` keyboard on `tty1` stood in for real hardware; `kloak` opens it through the same `evdev` interface.

## Logs

- [`logs/before-base.log`](logs/before-base.log): base package, cases 1 and 2
- [`logs/after-head.log`](logs/after-head.log): PR head package, cases 1 and 2
- [`logs/regression-wayland.log`](logs/regression-wayland.log): real `labwc` on `tty1` with the `uinput` grab check
- [`logs/unit-ci.log`](logs/unit-ci.log): syntax and regex validation checks
- [`kloak-e2e.sh`](kloak-e2e.sh): the script that runs every step above

<!-- models: Whonix/kloak#59 -->
## Models used for each step of Whonix/kloak#59

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (no record names the session that found it) |
| verification | Claude Opus 5.5 (harness runs, 12 Dec); Gemini 4 Carbon (Debian 13 VM run); Claude Fable 5.2 and Gemini 4 Carbon (reviews of the AppArmor advisory) |
| review | GPT 6.3 Astra (critique of the plan, then cut and reader checks of this text and title, 16 Dec); no review before the first posting is recorded |
| text | Claude Fable 5.1 wrote this text (16 Dec) and GPT 6.3 Astra's cuts were taken unchanged; Claude Opus 5.5 wrote the fact sheet and plan and answered the critiques; earlier versions by Claude Opus 5.5 and Gemini 4 Neon |
| kind judgement | unknown (the tag was kept as filed; no kind check names this issue) |
<!-- /models: Whonix/kloak#59 -->
