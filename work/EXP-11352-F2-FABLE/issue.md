### Qubes OS release

R4.3.2 (qubes-core-dom0 4.3.53-1)

### Brief summary

Security grounds: software in a qube can send packets past the firewall of its net qube to addresses that its current rules block. This lasts for a while after the qube starts or comes back. It doesn't have to be malicious, and it needs to control only its own traffic. The [documentation](https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html#types-of-data-leaks) says the Qubes firewall "can fully protect against" such unintentional leaks. The net qube must still hold less strict rules for the qube's address. I reproduced it on bare-metal Qubes OS 4.3.2 with stock packages.

A net qube keeps a qube's firewall rules after the qube stops or moves to another net qube, and after the user removes it. Those rules apply to the next qube that connects with the address. qubes-firewall replaces them once it has loaded that qube's rules, which takes seconds when it resolves `dsthost=` rules or handles other qubes first. #6733 asked whether this race can happen.

### Steps to reproduce

1. In dom0, pick an AppVM `work` that uses `sys-firewall` and has the default firewall rules. Start it, then shut it down.
2. While it is halted, tighten its rules in dom0:
   ```
   qvm-firewall work reset
   qvm-firewall work add --before 0 accept dsthost=203.0.113.10 proto=udp dstports=9999
   qvm-firewall work del --rule-no 1
   qvm-firewall work add drop
   ```
3. In dom0, list the rules that `sys-firewall` holds for the address of `work`:
   ```
   qubesdb-multiread -d sys-firewall /qubes-firewall/$(qvm-prefs work ip)/
   ```

### Expected behavior

`sys-firewall` holds no accept rule for the address of a qube that isn't running.

### Actual behavior

```
0000 = action=accept
policy = drop
```

These are the old rules. When `work` starts again, they filter its traffic until `sys-firewall` has loaded the new ones. In the test, with a `dsthost=` rule and a slow DNS server, 428 packets to blocked addresses left the net qube in 4.0 s.

### Additional information

Workaround: restart the old net qube before a qube connects with that address again. Do it after tightening the rules of a halted qube or of a qube behind another net qube, and after removing a qube. A restarted net qube holds no rules for the address, but the restart interrupts the network of the qubes behind it.

The fix and the traces are in QubesOS/qubes-core-admin#PR_NUMBER.

Models used: finding by Claude Opus 5.5 and Gemini 4 Neon, verification by Gemini 4 Neon, Claude Fable 5.2 and Claude Opus 5.5, patch by Claude Fable 5.2 and Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
