### Description

find_wl_compositor writes an extra assignment into /run/kloak_wl_compositor_data, which the kloak service reads as root, when the compositor's XDG_RUNTIME_DIR or Wayland socket name contains a newline. The helper writes both values unchecked: https://github.com/Whonix/kloak/blob/bf7ab35694247ae2b122b64f05b6edf88013e8cd/usr/libexec/kloak/find_wl_compositor#L347-L348. The compositor's user can choose the extra assignment.

The socket name added a line even with all three kloak AppArmor profiles enforcing. The runtime-dir case ran with find_wl_compositor in complain mode. In a separate check, the shipped /usr/bin/kloak profile in enforce mode refused an `LD_PRELOAD` test library outside system library directories (https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b3fd7c9d4596cf400178c0a625cd2f7da5a9e2b4/proofs/Whonix__kloak__issue-59/README.md). I didn't test other assignments under enforcement.

### Affected

Desktops running a Wayland compositor on a virtual console. Qubes OS is unaffected because it uses its own input buffering.

### Steps to reproduce

On Debian 13 with labwc and kloak installed:

1. As an unprivileged user, start a process named labwc that has tty1 as its controlling terminal. From it, bind a UNIX socket named `wayland-0<newline>KLOAK_WL_INJECTED=from-wayland-socket` in /run/user/1000.
2. As root, run /usr/libexec/kloak/find_wl_compositor.
3. Read /run/kloak_wl_compositor_data.

`kloak-e2e.sh` on the proof page below runs these steps.

### Expected

The file is absent or both values occupy one line each.

### Actual

The file contains the line `KLOAK_WL_INJECTED=from-wayland-socket`. A newline in XDG_RUNTIME_DIR adds `KLOAK_XDG_INJECTED=from-user-xdg` the same way.

### Proposed fix

#60 requires an absolute XDG_RUNTIME_DIR using only `[A-Za-z0-9._/-]` and a WAYLAND_DISPLAY matching `wayland-[A-Za-z0-9._-]+`, including wayland-labwc.

<details><summary><strong>Testing and verification</strong></summary>

I tested kloak 0.9.2-1 from master bf7ab356 and PR head 2c0d2db6 in a Debian 13.8 KVM guest. Before, the file held `KLOAK_WL_INJECTED=from-wayland-socket` for the socket case and `KLOAK_XDG_INJECTED=from-user-xdg` for the runtime-dir case. After, both cases ended with `NOT_WRITTEN (/run/kloak_wl_compositor_data absent)`, and the runtime-dir case logged `Unsafe XDG_RUNTIME_DIR value!`. With the fix, real labwc on tty1 still works: the file holds only XDG_RUNTIME_DIR=/run/user/1000, WAYLAND_DISPLAY=wayland-0 and KLOAK_EXIT_ON_WL_CONNECT_FAILURE=1, and kloak and kloakwl are active. I did not test a physical keyboard or multi-seat VT switching. Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b3fd7c9d4596cf400178c0a625cd2f7da5a9e2b4/proofs/Whonix__kloak__60/README.md

</details>

Written with AI assistance: the AI found the bug, tested it in a Debian 13 VM and wrote this text, with no manual rerun.
