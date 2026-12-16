# Responses, round 1 (plan), author Claude Opus 5.5

## BLOCKING

1. "B silently drops previously usable compositor names" (`+` etc.). Rejected, with reason.
   systemd's EnvironmentFile parser gives meaning to more than newlines: single and double
   quotes, a trailing backslash (line continuation), backslash escapes and leading or
   trailing whitespace (systemd.exec, EnvironmentFile=). "Names systemd reads unchanged"
   is therefore a list of characters to refuse, which is easy to get wrong. The allow-list
   covers every value this setup produces in practice: the shipped AppArmor profile
   `etc/apparmor.d/usr.libexec.kloak.find_wl_compositor` lets the scanner read only
   `/run/user/*/` and `/run/user/*/wayland-*`; libwayland's `wl_display_add_socket_auto()`
   names sockets `wayland-N`; and named sockets such as `wayland-labwc` still pass. A
   runtime dir or socket name with `+`, a space or a quote is not a setup anyone has
   reported. The patch round and the facts will state this limit plainly, so a maintainer
   can widen the alphabet if they want.

2. "The verification plan does not distinguish B from A." Accepted. Added a mixed run:
   real labwc on tty1 plus, inside the same session, a second process named `labwc` that
   listens on a socket whose name holds a newline. The run checks which values end up in
   `/run/kloak_wl_compositor_data`, that `kloak` and `kloakwl` start, and the uinput grab.
   All runs use the installed scanner from the built `.deb`, not a copy of its regexes.
   I will not claim A fails this run: the real `wayland-0` sorts before a non-numeric name
   (`wlsortmorph` returns "z"), so on this layout both may pass. The facts say only what
   B was shown to do.

3. "The proposed proof layout omits the separate trace folds." Accepted. Text layout: a
   bold `Testing and verification` fold with the result, the AppArmor limits, the
   regression check and the proof link; below it one plain fold with the commands and
   the decisive lines of the before, after and revert runs. Full logs stay on the page.

## NON-BLOCKING

- Filters own validation: accepted. Both changes stay inside `scan()`'s two collection
  loops, reuse `re`, skip silently, keep the existing final message; sorting, PID checks
  and the writer are untouched; one `##` comment.
- Preference evidence too broad: accepted. Dropped the qubes-core-agent-windows#21
  reference; the evidence is the file's own skip idiom and commit 11544e5.
- Explicit limits: accepted. Base re-checked as current upstream (bf7ab35 = origin/master
  on 16 Dec); `python3 -m py_compile` and bandit (CI runs consumer-bandit) on the file;
  the socket case runs with all three profiles enforcing, the runtime-dir case with the
  scanner's profile in complain mode, and the text says so. Tag stays `[bug:low]`.
- One commit, tests outside the repository: accepted (kloak's AGENTS.md, "Tests").
  The pattern checks go on the proof page as a script that runs the installed scanner.
- Opening order and the availability claim: accepted for FACTS.md ("skips rejected
  entries and keeps looking for a matching socket").
- Writing workflow: accepted; D6 and style-check run on the finished text.
