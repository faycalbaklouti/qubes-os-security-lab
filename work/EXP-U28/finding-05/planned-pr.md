TITLE: firewall: say which rules the Settings tab keeps when it limits a qube [<kind>:<priority> set by the priority judge]

When the Settings tab limits a qube to a list of hosts, qubes-manager also keeps two rules that the tab doesn't show: DNS to the Qubes DNS servers, and all ICMP. The note on this page says ICMP and DNS are "not accessible with this method", which #8892 read as "blocked".

This rewords the note to say both stay allowed and how to remove them with `qvm-firewall`. It doesn't change the GUI.

On Qubes OS 4.3.2, a qube limited in the Settings tab to `www.qubes-os.org` could not open `https://example.com`, but these left sys-net:

```
IP 10.0.2.15.60965 > 10.0.2.3.domain: 14443+ [1au] A? u28-leak-check-4598.example.org. (60)
IP 10.0.2.15 > 192.0.2.77: ICMP echo request, id 26090, seq 1, length 64
```

After removing the two rules with `qvm-firewall <qube> del accept specialtarget=dns` and `... del accept proto=icmp`, neither left.

Related to QubesOS/qubes-issues#8892

<details><summary>Rules and capture on sys-net (Qubes OS 4.3.2)</summary>

PROOF_TRACE_PLACEHOLDER: finding-05/poc/L4b-guifw.txt

</details>

Written with AI assistance.
