BLOCKING: none

NON-BLOCKING: none

CHOICE: Keep option B2 (restricting cross-queue reuse in `igb_mac_entry_can_be_used()` to steering filters), the two-patch split (reset cleanup first, pool-ownership check second), and the two-mail split (public `[RFC PATCH iwl-net 0/2]` series plus private `REPORT.txt` to the two `igb` maintainers with `security@kernel.org` in Cc). B2 fixes the bug in the function that already decides entry reuse, matches `igb_del_mac_filter_flags()` keying on both address and queue, leaves `i210` steering and non-SR-IOV paths untouched, and avoids breaking bonded VFs sharing a unicast list while asking the `igb` maintainers directly about cross-pool rejection and hardware behavior on real 82576/I350 parts. The two-patch split gives each fix its own `Fixes:` tag (`v4.12` and `v4.18`) and satisfies the Linux security-fixes-only scope, while the public-patch / private-reproducer split follows `Documentation/process/security-bugs.rst`, `Documentation/process/threat-model.rst`, `Documentation/process/maintainer-netdev.rst`, and `Documentation/process/coding-assistants.rst` as quoted in `ctx-kernel-process.txt`.

VERDICT: ready
