import sys

path = sys.argv[1] + "/proofs/QubesOS__qubes-issues__11352/README.md"
title, rest = open(path).read().split("\n", 1)
note = (
    "\n> **Corrected 14 December 2026:** no attacker is involved, since stopping or restarting the service takes root in "
    "the firewall qube. The issue is that the "
    "[firewall documentation](https://doc.qubes-os.org/en/latest/user/security-in-qubes/firewall.html#where-are-the-rules) "
    "says a stopped service fails closed and the service doesn't; whether the code or the documentation should change is "
    "the maintainers' call ([our reply on the issue](https://github.com/QubesOS/qubes-issues/issues/11352#issuecomment-7687829732), "
    "[advisory 05](../../advisories/02-outside-threat-model-worth-fixing/05-LOW-qubes-firewall-stop-and-restart-ip-leak.md)). "
    "The measurements below are unchanged.\n"
)
open(path, "w").write(f"{title}\n{note}{rest}")
