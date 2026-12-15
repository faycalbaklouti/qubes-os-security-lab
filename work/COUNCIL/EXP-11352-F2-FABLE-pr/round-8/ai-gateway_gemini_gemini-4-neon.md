BLOCKING: none

NON-BLOCKING:
- T7, W8: the visible prose reports leaks "for 2.2 to 5.8 seconds" (matching IPv6 case V1 at 5.78 s in `counts-ipv6-stock-before.txt`), but the bold Testing and verification spoiler caps its three-row table at 4.0 s and omits any mention of the IPv6 or Debian 13 runs, so a reader opening that spoiler cannot see where 5.8 seconds comes from without expanding the `Fast lookups, IPv6 and a Debian 13 net qube, on both packages` trace fold | Add a brief note inside the Testing and verification spoiler stating that the IPv6 runs (up to 5.8 s on stock, zero with the fix) and the Debian 13 net-qube run also stopped leaking, so the spoiler backs the full visible range.
- T7, W8: "When a lookup took about 0.1 seconds" in the Testing and verification spoiler and "FAST-1 to FAST-5 use a 0.1 s lookup." in the `Fast lookups, IPv6 and a Debian 13 net qube, on both packages` fold do not match `dnsd.py`, which configures `fast.example.com` with a 0.05 s delay (`12-fast.sh` runs on IPv4-only net qubes where F2-2 confirms a single DNS wait per reload, and every other case in the PR cites the delay configured in `dnsd.py`) | State the 0.05 s lookup delay from `dnsd.py` in both places instead of 0.1 s (and align `proof-README.md` if it is updated alongside).
- W7: in the `Stock qubes-core-dom0 4.3.53-1: cases F2-1 to F2-5 and L1` trace fold, "(its whole output is `job.log`)" follows two semicolon-separated commands (`00-setup.sh` and `52-all-fix.sh`), making "its" ambiguous even though `job.log` contains only the `52-all-fix.sh` run | Identify `52-all-fix.sh` by name in that parenthetical rather than using a pronoun.

CHOICE: n/a

VERDICT: ready after the non-blocking changes
