1. The smallest fix is to delete the port-53 conntrack entries for the Qubes DNS addresses once the new DNAT chain is loaded. Running code after loading means `os.execvp` has to become an ordinary call. The diff does only this: one `execvp` changed to `check_call` (network/qubes-setup-dnat-to-ns:151) and one deletion loop (lines 153-161).

2. `install_firewall_rules()` in network/qubes-setup-dnat-to-ns (lines 84-161) owns the state. It builds `qubesdb_dns` (lines 86-94), filters it into rules (lines 112-129), compares them with the loaded chain (lines 132-141) and loads the chain (line 151). The new loop (lines 156-161) reads that same `qubesdb_dns` list and computes nothing of its own. It also adds no second address list, filter or scheduling path. The `sys.exit(100)` early return (line 141) already makes sure the deletion runs only after a real change. Nothing else in the diff repeats this work.

3. I searched the tree for `conntrack` and `setup-dnat-to-ns` (469 files) and found these:
   - `Firewall.conntrack_drop()` in qubesagent/firewall.py:200-204 is a method of the firewall worker class. This script doesn't import `qubesagent`, and pulling in that module just for one subprocess call would be worse than the inline call. The diff copies its exact shape: `-D --dst --proto --dport`, both streams to DEVNULL, exit status ignored. That shape was merged in d8fb3534 ("conntrack generally prints a status message to stderr").
   - `conntrack_purge()` in network/vif-route-qubes:51-57 is shell, and it only checks the deleted count for its own error path.
   - No test fixture covers this script: qubesagent/test_*.py doesn't import it.
   - `conntrack-tools` is already a hard dependency in rpm_spec/core-agent.spec.in:342, debian/control:166 and archlinux/PKGBUILD.in:172, so no packaging change is needed.

4. I'd delete no hunk, branch or test. Changing `execvp` to `check_call` is required, because otherwise the loop never runs. Looping over both protocols and both addresses matches the rules the script writes (udp and tcp per address, lines 119-129). Narrowing it to only the changed addresses would mean adding code. No test is added, so no test exercises a guard. The only removable part is in the comment: "Delete them." repeats what the code says.

5. Exit status for the callers stays the same. It is 0 after a change, 100 when nothing changed, and non-zero when nft fails. network/setup-ip:182-184 (`ret`), network/qubes-nmhook:8-12 (`$? -ne 100`) and vm-systemd/network-proxy-setup.sh:18 behave as before. On an nft failure the script now exits 1 with a Python traceback instead of nft's own status, and the callers only test for 0 and 100. The second visible change is that open DNS flows to a Qubes DNS address are dropped after every DNS change. That includes a TCP connection to an address whose server didn't change, which survives only through `nf_conntrack_tcp_loose=1` (measured as 1 in the tested Fedora and Debian qubes). Both changes are part of the fix. No defaults, operators or existing tests change.

BLOCKING: none

NON-BLOCKING:
- The network/qubes-setup-dnat-to-ns:153-155 comment repeats itself: "Delete them." restates the loop. | Delete those two words if the commit is ever touched again. Keep the reason for ignoring the exit status and for the DEVNULL.
- The deletion also cuts open DNS flows to unchanged addresses, and a TCP flow survives only with `nf_conntrack_tcp_loose=1` (network/qubes-setup-dnat-to-ns:156-161). | No code change. Keep this limit in the PR text, as round 3 already planned (FACTS.md).

CHOICE: n/a

VERDICT: ship
