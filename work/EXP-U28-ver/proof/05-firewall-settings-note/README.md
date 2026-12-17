# qubes-doc: the Firewall tab note reads as if DNS and ICMP were blocked

`user/security-in-qubes/firewall.rst` says under the Settings screenshot: "ICMP and DNS are not accessible with this method". The tab itself says the opposite of how that can be read: "All DNS requests and ICMP (pings) will be allowed". A qube limited to one address in the tab can still send DNS queries for any name and ICMP to any address. This is the confusion reported in QubesOS/qubes-issues#8892. Checked on Qubes OS 4.3.2 against qubes-doc `main` at `43dfee9c` (9 Dec 2026).

## Kind

A wording fix for an existing user report, not a security item. The behaviour is intended (see the maintainer's answer on #8892) and the tab discloses it. The screenshot on the documentation page, right above the note, already shows the tab's sentence. Only the note's text is ambiguous.

## Environment

- Qubes OS 4.3.2 in a nested lab (KSM on at the host), `qubes-manager-4.3.25-1.fc41`, `qubes-core-dom0-4.3.53-1.fc41`, dom0 kernel 6.18.66-2. The lab is shared; one throwaway app qube behind `sys-firewall` was used (`qubes-core-agent-4.3.48-1.fc44`).
- The rules were written by the Settings dialog's own model code, `QubesFirewallRulesModel.apply_rules(allow=False)`, which is what the dialog calls when the user picks "Limit outgoing connections to ...", adds one address and presses OK (`scripts/fw_tab_apply.py`). The dialog was not clicked through.
- Packets were captured with tcpdump on `sys-net`'s uplink, so they are what actually leaves the system.

## Result (`logs/f05.log`)

Rules after limiting the qube to `example.com`, as in the issue:

```
NO  ACTION  HOST         PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  example.com  -         -        -               -          -       -
1   accept  -            -         -        dns             -          -       -
2   accept  -            icmp      -        -               -          -       -
3   drop    -            -         -        -               -          -       -
```

| Rules | `https://example.com/` | `https://www.fsf.org/` | lookup of a fresh name through the qube's resolver | the same lookup sent to <public-ip> | `ping 192.0.2.77` |
|---|---|---|---|---|---|
| default (allow all) | 200 | 200 | leaves sys-net | leaves, answered | 2 echo requests leave |
| limited in the tab | 200 | blocked | leaves sys-net | blocked | 2 echo requests leave |
| the two extra rules removed with `qvm-firewall` | 200 | blocked | nothing leaves | blocked | nothing leaves |
| limited in the tab again | 200 | blocked | leaves sys-net | blocked | 2 echo requests leave |

So "DNS" means queries to the Qubes DNS servers (`specialtarget=dns`), not to any resolver, and "ICMP" means all of it.

After the two rules are removed, the tab's model refuses the rule set (`FirewallModifiedOutsideError: ICMP must be allowed.`), which is the "Firewall has been modified manually" case the page describes next.

The tab's own note, from the installed `ui_settingsdlg.py`:

```
NOTE:  To block all network access, set the net qube to '(none)' on the Basic settings tab. This tab provides a very simplified firewall configuration. All DNS requests and ICMP (pings) will be allowed. For more granular control, use the command line tool 'qvm-firewall'.
```

## The patch

`patch/v2-firewall-settings-note.patch` rewords the note with the tab's meaning, says the two rules are not in the list of addresses, and points to `qvm-firewall` for seeing, changing or removing them. One line changed. It builds with Sphinx 8.1.3 in the strict mode Read the Docs uses, with no warning.

`patch/first-version.patch` is the first version. It said the tab keeps two rules "that the tab doesn't show", which overlooks the tab's note.

The issue also asks for controls in the tab. This change does not do that, so it is "Related to" the issue, not a fix for it.

## Not tested

- Clicking through the dialog on a real screen.
- IPv6.

## Files

- `logs/f05.log`: the run. `logs/f05-first-run.log`: the same run a few minutes earlier, with the same results and a stray shell error line after each probe.
- `logs/50-inspect-fwmodel.txt`: the installed model and dialog code that the script relies on.
- `scripts/52-f05-mainlab.sh`, `scripts/fw_tab_apply.py`, `scripts/dnsq.py`.
- `patch/`: both versions of the change (unsigned).
