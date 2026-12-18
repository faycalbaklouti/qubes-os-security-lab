# Whonix/kloak#60, first head: newlines in Wayland paths add lines to the environment of kloak, tested in a Debian guest

When kloak starts, a newline in the Wayland socket name or in the runtime directory adds an extra line to the environment that kloak runs with. That environment is the file `/run/kloak_wl_compositor_data`. I built Debian packages from the base and from the first head of the PR, and ran the same tests with each one installed in a Debian 13.8 KVM guest. The base package wrote the extra lines. The PR package rejected both entries and didn't write the file, and a real labwc session on tty1 still worked with it. The logs are in [logs/](logs/).

The pull request is [Whonix/kloak#60](https://github.com/Whonix/kloak/pull/60), for [Whonix/kloak#59](https://github.com/Whonix/kloak/issues/59). This record tested its first head, `2c0d2db6`. On 16 December 2026 the PR's commit was replaced by `3f5c1511`, with the tree `63321de2`: the revised fix skips such entries while `find_wl_compositor` collects its candidates. [The record of the revised fix](../Whonix__kloak__60-r2/README.md) tests it. On 18 December the PR and the issue were open.

## What was tested

- base: `bf7ab35694247ae2b122b64f05b6edf88013e8cd`
- PR head: `2c0d2db6b334e113492f7ebdc0fc529ad5d04fa4`

## Results

| Case | base | PR head |
|---|---|---|
| 1. a hostile socket name, AppArmor enforcing | extra line written | rejected, file not written |
| 2. a newline in the runtime directory, scanner profile in complain mode | extra line written | rejected, file not written |
| 3. real `labwc` on `tty1` with a `uinput` keyboard, AppArmor enforcing | works | works |

The extra lines were `KLOAK_WL_INJECTED=from-wayland-socket` in case 1 and `KLOAK_XDG_INJECTED=from-user-xdg` in case 2. In case 2 the PR head printed `Unsafe XDG_RUNTIME_DIR value!`.

Case 1 binds a socket named `wayland-0\nKLOAK_WL_INJECTED=from-wayland-socket` inside `/run/user/1000`. It does that from an unprivileged `user` process named `labwc`, with `/dev/tty1` as its controlling terminal, while all three AppArmor profiles are enforcing. Case 2 puts `/run/user/1000/rt\nKLOAK_XDG_INJECTED=from-user-xdg` in `XDG_RUNTIME_DIR`, with `/usr/libexec/kloak/find_wl_compositor` in complain mode, as on a local Wayland install without AppArmor. Case 3 runs the real `labwc` through `seatd` on `tty1`, with a `uinput` keyboard attached, under enforcing AppArmor.

### Normal use

The real `labwc` on `tty1` created `/run/user/1000/wayland-0`. With the PR head package, `find_wl_compositor` wrote `/run/kloak_wl_compositor_data` with only `XDG_RUNTIME_DIR=/run/user/1000`, `WAYLAND_DISPLAY=wayland-0` and `KLOAK_EXIT_ON_WL_CONNECT_FAILURE=1`. Both `/usr/bin/kloak` and `/usr/bin/kloakwl` stayed active, with all three AppArmor profiles enforcing. A second `EVIOCGRAB` on the `uinput` keyboard returned `EBUSY`, which confirms that `kloak` held the exclusive grab.

## Reproduction

[`kloak-e2e.sh`](kloak-e2e.sh) runs the full sequence. Run it once with `base` and once with `head`:

```sh
sudo dpkg -i kloak_0.9.2-1_amd64.deb
sha256sum /usr/libexec/kloak/find_wl_compositor
sudo aa-status | grep -E "kloak|find_wl"
sudo ./kloak-e2e.sh base
sudo ./kloak-e2e.sh head
```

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

Both builds are `kloak_0.9.2-1_amd64.deb`. Their sha256:

- base `bf7ab356`: the `.deb` is `c81d28c4024e4c8f3f7ee4cce997e1c6320c26548063c5116e2f40cff58ac961`, and `find_wl_compositor` is `2cec85101cf314a473c4536a9c4161f59c5d3e386b654d3869d282602a8e65fb`
- PR head `2c0d2db6`: the `.deb` is `34db99c8d2dce7f2a79e2decd3973a27b5e79f3ae6760c71bd4a99d55d4029ce`, and `find_wl_compositor` is `8b676ec18e8cf543d225320e744e43a59dd9107935cdb4e14d722123650f109f`

KSM was on in the KVM host (`/sys/kernel/mm/ksm/run` = `1`), to give the host more test capacity. This is a functional test with no timing or memory measurements, so KSM doesn't affect the results.

### Why a KVM guest and not a Qubes qube

A Qubes PVH qube has no Wayland compositor on a virtual console, so `find_wl_compositor` has nothing to find there. The comments in `kloak.service` also say that Qubes uses Qubes Event Buffering in place of kloak. The code this PR changes runs only on a normal desktop, where a compositor such as labwc runs on a VT.

## Not covered

A physical keyboard, and switching between VTs on a multi-seat setup. A kernel `uinput` keyboard on `tty1` stood in for real hardware. `kloak` opens it through the same `evdev` interface.

## Files

| File | What it holds |
|---|---|
| [logs/before-base.log](logs/before-base.log) | the base package, cases 1 and 2 |
| [logs/after-head.log](logs/after-head.log) | the PR head package, cases 1 and 2 |
| [logs/regression-wayland.log](logs/regression-wayland.log) | the real `labwc` on `tty1`, with the `uinput` grab check |
| [logs/unit-ci.log](logs/unit-ci.log) | the syntax and regex checks |
| [kloak-e2e.sh](kloak-e2e.sh) | the script that runs every step above |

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

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra, other steps as in the table above.

Written with AI assistance.
