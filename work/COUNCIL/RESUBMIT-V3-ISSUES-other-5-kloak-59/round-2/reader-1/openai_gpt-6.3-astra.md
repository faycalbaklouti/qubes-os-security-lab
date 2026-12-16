1. An unprivileged Wayland user can insert an extra environment assignment into a file that kloak reads as root. The report demonstrates the extra assignment, but doesn't establish what a user can achieve with it under the shipped AppArmor policy.

2. On desktops running a Wayland compositor on a virtual console, kloak writes the compositor's runtime directory and socket name without checking for embedded newlines. A user who controls either value can add another line to the file. Qubes OS is unaffected.

3. PR #60 restricts the runtime directory to an absolute path with an allowed set of characters and the socket name to `wayland-` followed by an allowed set of characters.

4. The restrictions prevent newlines from creating additional assignments while accepting names such as `wayland-labwc`. Why those particular character sets are necessary isn't stated.

5. I'd check whether the restrictions reject legitimate compositor configurations, whether invalid input leaves stale data behind, and whether both cases were tested after the fix with all three AppArmor profiles enforcing. I'd also want to know which injected assignments can affect the running service.

6. I would have skimmed these sentences:
   - “The helper writes both values unchecked: https://github.com/Whonix/kloak/blob/bf7ab35694247ae2b122b64f05b6edf88013e8cd/usr/libexec/kloak/find_wl_compositor#L347-L348.”
   - “Qubes OS is unaffected because it uses its own input buffering.”
   - “`kloak-e2e.sh` on the proof page below runs these steps.”
   - “Written with AI assistance: the AI found the bug, tested it in a Debian 13 VM and wrote this text, with no manual rerun.”

7. Yes. The two cases ran under different AppArmor settings, and the library test was blocked. I'd open it to see exactly what was demonstrated with enforcement enabled and whether the fix preserved normal Wayland operation.
