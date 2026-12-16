# FACTS: Whonix/kloak#59 (kind bug:low, kept)

- Title now: "find_wl_compositor writes unvalidated XDG_RUNTIME_DIR and WAYLAND_DISPLAY into root systemd EnvironmentFile [bug:low]". Proposed symptom title: "A newline in the compositor's runtime dir or Wayland socket name adds lines to kloak's environment file [bug:low]".
- What happens: find_wl_compositor copies XDG_RUNTIME_DIR and the Wayland socket name of the compositor it finds into /run/kloak_wl_compositor_data, which the root kloak service reads as a systemd EnvironmentFile. A newline in either value ends up as an extra line, so the file can carry assignments the compositor's user chose.
- Who hits it and when: a desktop where kloak runs with a Wayland compositor on a VT (for example labwc). Not reachable on Qubes (no VT compositor; Qubes uses its own input event buffering), as the proof page explains.
- Limit: the shipped AppArmor profile for /usr/bin/kloak, in enforce mode, refused an LD_PRELOAD library outside system library directories (proof of #59: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b3fd7c9d4596cf400178c0a625cd2f7da5a9e2b4/proofs/Whonix__kloak__issue-59/README.md, kloak-apparmor-enforce.txt). The extra line is still written with AppArmor enforcing.
- Cause pointer: the two values are printed into the file as read, with no check: https://github.com/Whonix/kloak/blob/bf7ab35694247ae2b122b64f05b6edf88013e8cd/usr/libexec/kloak/find_wl_compositor#L348-L349 (master head on 16 Dec).
- Steps (from the proof page's kloak-e2e.sh): on Debian 13 with labwc and kloak installed, as an unprivileged user running a process named labwc with /dev/tty1 as its controlling terminal, bind a UNIX socket named "wayland-0<newline>KLOAK_WL_INJECTED=from-wayland-socket" in /run/user/1000, then run /usr/libexec/kloak/find_wl_compositor as root and look at /run/kloak_wl_compositor_data.
- Expected (observed with PR #60): the file is not written ("NOT_WRITTEN (/run/kloak_wl_compositor_data absent)"); for the XDG case the log says "Unsafe XDG_RUNTIME_DIR value!".
- Actual (observed with kloak 0.9.2-1 built from master bf7ab356, Debian 13.8 KVM guest, AppArmor enforcing): the file contains the line "KLOAK_WL_INJECTED=from-wayland-socket". A newline in XDG_RUNTIME_DIR gives "KLOAK_XDG_INJECTED=from-user-xdg" the same way.
- Regression: real labwc on tty1 still works with the fix (file holds only XDG_RUNTIME_DIR=/run/user/1000, WAYLAND_DISPLAY=wayland-0, KLOAK_EXIT_ON_WL_CONNECT_FAILURE=1; kloak and kloakwl active).
- Fix: our open PR #60 (Whonix/kloak#60, "Fixes #59") accepts only an absolute path of [A-Za-z0-9._/-] for XDG_RUNTIME_DIR and wayland-[A-Za-z0-9._-]+ for WAYLAND_DISPLAY, so named sockets such as wayland-labwc still work. The PR carries the explanation; the issue should be short.
- The old body frames it as injecting LD_PRELOAD by "an untrusted process" and carries three long trace folds with lab paths. The item is bug:low, so no attacker framing; one fold with the decisive lines is enough.
- Not tested: physical keyboard, multi-seat VT switching.
- Workaround: none needed on Qubes; elsewhere keep AppArmor enforcing for kloak.
- Proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b3fd7c9d4596cf400178c0a625cd2f7da5a9e2b4/proofs/Whonix__kloak__60/README.md
- No comments on the issue; nothing quoted.
- Disclosure: AI found the bug, ran the tests in a Debian 13 VM and wrote this text; no person re-ran the steps by hand.

## Decided after council round 1 (these override the lines above)
- Title: "kloak writes extra environment entries when Wayland paths contain newlines [bug:low]".
- Lead: find_wl_compositor writes an extra assignment into /run/kloak_wl_compositor_data, which the kloak service reads as root, when the compositor's XDG_RUNTIME_DIR or Wayland socket name contains a newline. Cause permalink in that paragraph.
- Affects desktops running a Wayland compositor on a virtual console. Qubes OS uses its own input buffering instead.
- AppArmor: the socket-name case wrote the extra line with all three kloak profiles enforcing. The runtime-dir case ran with find_wl_compositor in complain mode. In a separate check, the shipped /usr/bin/kloak profile in enforce mode refused a test library outside system library directories (link the #59 proof record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b3fd7c9d4596cf400178c0a625cd2f7da5a9e2b4/proofs/Whonix__kloak__issue-59/README.md). Don't claim code execution.
- One fold: compared revisions base bf7ab356 vs PR head 2c0d2db6, the before lines (KLOAK_WL_INJECTED=from-wayland-socket, KLOAK_XDG_INJECTED=from-user-xdg) and after lines (NOT_WRITTEN ..., Unsafe XDG_RUNTIME_DIR value!), and separately the real labwc regression result.
- "Proposed fix: #60". No internal patch paths.
- End: Written with AI assistance: the AI found the bug, ran the tests in a Debian 13 VM and wrote this text, and no person re-ran the tests by hand.
