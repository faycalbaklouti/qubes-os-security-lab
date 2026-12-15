# Finding 05: firewall.rst doesn't say that the Settings tab keeps DNS queries and all ICMP open when it limits a qube (QubesOS/qubes-issues#8892)

**Page:** `user/security-in-qubes/firewall.rst`, section "How to edit rules using qube's Settings", the note ".. note:: ICMP and DNS are not accessible with this method, but can be changed via the :program:`qvm-firewall` program." (qubes-doc `main` at `43dfee9c`).
**Existing report:** QubesOS/qubes-issues#8892 (open, `P: default`, `C: doc`, `affects-4.3`), "Firewall restrictions through GUI don't affect ping". marmarek (2024-01-27): the firewall is meant to prevent user mistakes, not leaks from a malicious qube.
**Tested on:** Qubes OS 4.3.2 private nested lab `u28` (dom0 boot_id `621fb83e-456a-4082-86eb-0795952b0163`), `qubes-manager-4.3.25`, a test qube behind sys-firewall, tcpdump on sys-net's uplink `eth0`.

## What happens

When a user limits a qube in the Settings tab ("Limit outgoing Internet connections to ..."), qubes-manager's `write_firewall_conf` adds `accept specialtarget=dns` and `accept proto=icmp` before the final `drop`, and the tab never shows those two rules (`qubes-manager` `d7d1016`, `qubesmanager/firewall.py`, `logs/qubes-manager-firewall-rules.txt`). Written through that same function for "only www.qubes-os.org":

    0   accept  www.qubes-os.org
    1   accept  -   -     -  dns
    2   accept  -   icmp  -  -
    3   drop

In the qube (`e2e-u28-fw`, behind sys-firewall), with tcpdump on sys-net's uplink `eth0` (Qubes OS 4.3.2, `logs/L4b-guifw.txt`):

| Rules | `https://www.qubes-os.org` | `https://example.com` | DNS lookup of a fresh random name | `ping 192.0.2.77` | Seen leaving sys-net |
|---|---|---|---|---|---|
| as the Settings tab writes them | 200 | 000 (blocked) | answered (NXDOMAIN) | sent | `A? u28-leak-check-4598.example.org`, `AAAA? ...` to the upstream resolver; `ICMP echo request` to 192.0.2.77 |
| DNS and ICMP rules removed with `qvm-firewall ... del` | 200 | 000 | not answered | not sent | nothing |

Verbatim lines from sys-net (first rule set):

    17:18:33.691632 IP 10.0.2.15.60965 > 10.0.2.3.domain: 14443+ [1au] A? u28-leak-check-4598.example.org. (60)
    17:18:33.798690 IP 10.0.2.15 > 192.0.2.77: ICMP echo request, id 26090, seq 1, length 64

(The first attempt, `logs/L4-guifw.txt`, ran while three tests booted qubes at once and its 40-second capture window closed before the probes ran; it is not used. The `[ matching packets]` count lines in the log are empty because of a quoting slip in the harness: the count ran in dom0; the packet lines themselves come from sys-net's capture file.)

The page's note says ICMP and DNS are "not accessible with this method". A reader can take that as "not reachable" (blocked) rather than "not configurable" (left open). #8892 shows a user who read it that way.

## Who is affected

Users who limit a qube with the Settings tab and expect nothing but the listed hosts to leave it. Software in that qube (or a compromised qube) can still resolve any name, which sends the names out through the DNS servers, and send ICMP to any address; both are known data channels. No isolation boundary is crossed beyond what the user configured, but the page describes it as more restrictive than it is. Default GUI path.

## Fix

Patch `patch/0007-firewall-say-which-rules-the-Settings-tab-keeps-open.patch` (branch `u28-firewall-settings-note`, unsigned): reword the note to say that the two hidden rules stay and how to remove them. Documentation only; it does not change the GUI (which #8892 also asks for). `Related to QubesOS/qubes-issues#8892`. Patch commit `900f7ef2`, 1 insertion, 1 deletion. Sphinx build: no new warnings (`logs/sphinx-check.log`).

The workaround the note points to was run: after `qvm-firewall <qube> del accept specialtarget=dns` and `... del accept proto=icmp`, neither the DNS query nor the ping left sys-net (`poc/L4b-guifw.txt`, second capture).

## Evidence

- `poc/L4b-guifw.txt` (rules written by qubes-manager's own function, tcpdump on sys-net for both rule sets), `poc/L4b-guifw.run.sh`, `poc/qubes-manager-firewall-rules.txt` (source lines).
- Evidence tier: live nested Qubes OS 4.3.2.

## Duplicate check

#8892 itself (open; emanruse asked on 2026-06-22 for DNS and ICMP to be exposed in the settings). Open qubes-doc PR #1746 only replaces the screenshot of this tab. No PR changes the note. Tracker at `33d4c83`: no mention of #8892.
