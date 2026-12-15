# EXP-U27-network-requires-firewall-pr: withdrawn by the verification lane

Lane EXP-U27-ver, 14 Dec 2026. I did not write the original patch or text.

Why: the planned patch (`Requires=qubes-firewall.service` in `qubes-network.service`) is not sent. Live runs show
that it also turns forwarding off when `qubes-firewall` is stopped by hand and does not bring it back when the
service is started again, and that after a one-off start failure forwarding stays off until `qubes-network` is
started by hand. The first effect goes against the maintainers' decision in QubesOS/qubes-issues#3269. Proof:
https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c890846c360b84232450759091c5d70cbf8b5130/proofs/QubesOS__qubes-core-agent-linux__forwarding-waits-for-firewall/README.md

What replaces it: `items/EXP-U27-ver-forwarding-waits-for-firewall-pr.json` (same finding, reworked patch, kind and
priority `[bug:low]`, related to the open QubesOS/qubes-issues#2248).

Nothing was posted for this item.
