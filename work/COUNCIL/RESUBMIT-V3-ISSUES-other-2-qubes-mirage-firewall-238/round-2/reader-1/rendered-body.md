1. A compromised client qube can send UDP to any address and port when its user limited it to DNS with `accept specialtarget=dns proto=udp` followed by `drop`. With `proto=tcp`, it can send TCP the same way. Both bypass the policy set in dom0 with `qvm-firewall`. #243 checks `specialtarget` and `proto` separately and requires both to match before checking the destination. I tested this on bare-metal Qubes OS 4.3.2. On current main (`80bdb884`), the firewall forwarded UDP to 198.51.100.7:9999 and 198.51.100.7:53, past the drop rule. It also forwarded TCP SYNs to 198.51.100.7:80. Only users who add a DNS rule with `proto=` are affected. The defaults have none.

   ```
   # dom0
   qvm-firewall <client> reset
   qvm-firewall <client> del --rule-no 0
   qvm-firewall <client> add accept specialtarget=dns proto=udp
   qvm-firewall <client> add drop
   # net qube
   sudo tcpdump -nn -i <vif of the mirage firewall> udp port 9999
   # client qube
   echo test > /dev/udp/198.51.100.7/9999
   ```

   I sent the same UDP packet with Python instead of bash.

   Expected: only DNS to the Qubes DNS addresses on port 53 leaves the firewall.
   Actual: the packet to 198.51.100.7:9999 leaves the firewall.

   With `proto=`, `matches_proto` checks only the protocol and ports, ignoring `specialtarget`: https://github.com/mirage/qubes-mirage-firewall/blob/80bdb88499771ed74fbeae001f24b58643a2acbb/rules.ml#L36-L41

   Workaround: use `accept specialtarget=dns` without `proto=`.

   I tested #243 on the same machine and posted the result there: both `proto=udp` and `proto=tcp` allowed only DNS to the Qubes DNS addresses on port 53.

2. For traffic between client qubes behind the same Mirage firewall, only the sender's rules apply. The default `accept` rule forwards it. The Linux sys-firewall behaves differently. The Qubes docs say "Normally any networking traffic between qubes is prohibited for security reasons" (https://doc.qubes-os.org/en/latest/user/security-in-qubes/firewall.html#enabling-networking-between-two-qubes). In #243, palainp wrote that this traffic should probably be denied unless explicitly allowed. That needs a separate PR because it changes behaviour for users. I didn't test it.

Results table and all raw logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/538c83c044c5158cf0adcac72f94a49eb42a9aa5/proofs/mirage__qubes-mirage-firewall__243-244/243.md

[collapsed: Decisive lines (net qube capture on the firewall's vif, client probe results)]

Written with AI assistance: AI models found the bug, ran the tests on Qubes OS 4.3.2 and wrote this text, without a manual re-run.
