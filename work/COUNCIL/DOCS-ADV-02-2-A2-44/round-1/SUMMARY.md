# Council DOCS-ADV-02-2-A2-44, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 44-LOW-whonix-workstation-ipv6-firewall-tirdad-syncookies-replace-ips-and-key-perms.md: openai/gpt-6.3-astra | 16 cuts applied, 0 not found | - | - | 37 s |
| reader 44-LOW-whonix-workstation-ipv6-firewall-tirdad-syncookies-replace-ips-and-key-perms.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 44-LOW-whonix-workstation-ipv6-firewall-tirdad-syncookies-replace-ips-and-key-perms.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-44/round-1/cut-44-LOW-whonix-workstation-ipv6-firewall-tirdad-syncookies-replace-ips-and-key-perms.md` (16 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "In its default full mode, the Whonix-Workstation firewall rejects IPv4 traffic other than TCP but lets IPv6 UDP and ICMPv6 out." WITH "In default full mode, the workstation firewall rejects non-TCP IPv4 traffic but allows IPv6 UDP and ICMPv6."
- REPLACE "These packets reach the internal interface of `sys-whonix`, which still drops them before the clearnet, so nothing leaks out of Qubes OS." WITH "The packets reach the internal interface of `sys-whonix`, which drops them before they reach the clearnet."
- DELETE "`tirdad` also breaks TCP connections that rely on SYN cookies, and `replace-ips` follows a user's symlinks as root at boot."
- DELETE "The firewall and `replace-ips` fixes are open pull requests, and no workaround is needed for the IPv6 packets."
- REPLACE "The gateway's `forward` chain in `sys-whonix` already drops clearnet packets by default, so no finding leaks clearnet traffic out of Qubes OS, as the hostile review found." WITH "The `sys-whonix` `forward` chain drops clearnet packets by default, so none of the findings leaks clearnet traffic out of Qubes OS."
- DELETE "They are still worth fixing: the workstation firewall should reject what it means to reject, a FIFO can stop a workstation from booting, and `tirdad` stalled 19 of 40 SYN-cookie connections."
- REPLACE "The per-packet random `ts_off` of `tirdad` broke TCP connections that use SYN cookies: in a booted `6.18.65` test, `19/40` stalled before the fix and `0/40` after it." WITH "With `tirdad` randomising `ts_off` per packet, `19/40` SYN-cookie connections stalled on a booted `6.18.65` kernel. After the fix, `0/40` stalled."
- REPLACE "So an unprivileged workstation user could make root rewrite matching IP addresses in a root-owned file at boot, and a FIFO in place of a config file hung the service and kept boot from finishing." WITH "An unprivileged workstation user could make root rewrite matching IP addresses in a root-owned file at boot. A FIFO in place of a config file hung the service and blocked boot."
- REPLACE "The patches are the `7` files in" WITH "The seven patches are in"
- REPLACE "The audit covered all 19 Whonix 18 and Kicksecure repositories (`1,545` files), found 12 of them clean or covered by the baseline, and patched 7" WITH "Of the 19 Whonix 18 and Kicksecure repositories audited (`1,545` files), 12 were clean or covered by the baseline and 7 needed patches"
- DELETE "The submitted fixes for the firewall and `replace-ips` were also run live on Qubes OS 4.3.2, as their pull requests report."
- REPLACE "A separate check asked whether the Whonix and Kicksecure issues could let a workstation take over an instruction pointer or run shell commands on its gateway. None did, before or after the fixes (`PC_CONTROLLED = 0`)." WITH "None of the issues let a workstation control the gateway's instruction pointer or run shell commands there, before or after the fixes (`PC_CONTROLLED = 0`)."
- REPLACE "What the check found, the proof files and the command to re-run it" WITH "Results, proof files and rerun command"
- REPLACE "The proof files its result as Class A1 for" WITH "The proof assigns Class A1 to"
- REPLACE "To re-run it from a clone of this repository:" WITH "To rerun from a local clone:"
- REPLACE "An earlier HIGH claim (`S8-TIR-01`) that `tirdad` panicked under `cfi=kcfi` was **refuted live** on a booted Clang kCFI `6.18.65` kernel, where `124` TCP connections succeeded, because `livepatch` redirects through `ftrace`, not an indirect call." WITH "A live Clang kCFI `6.18.65` test **refuted** the HIGH claim (`S8-TIR-01`) that `tirdad` panicked under `cfi=kcfi`. All `124` TCP connections succeeded because `livepatch` redirects through `ftrace`, not an indirect call."

### Reader

1. This advisory covers seven Whonix and Kicksecure fixes, mainly for IPv6 firewall filtering, stalled TCP connections and unsafe configuration file handling. The gateway still blocks clearnet traffic, and none of the findings demonstrates a breach of Qubes isolation.

2. Whonix-Workstation users can send non-TCP IPv6 traffic as far as the gateway. Systems running `tirdad` can stall TCP connections when SYN cookies are active. An unprivileged workstation user can also cause `replace-ips` to modify a root-owned file or block boot. The remaining findings concern socket handling, private key permissions and Kicksecure tag synchronization.

3. The patches filter both IP versions, make TCP timestamp offsets deterministic, and restrict how `replace-ips` opens user files. They also replace a socket symlink with an unprivileged relay, restrict private key access and fix tag synchronization.

4. The firewall should enforce the same policy for both IP versions without breaking IPv6 neighbor discovery. SYN cookies need consistent timestamp offsets. Dropping privileges and rejecting symlinks prevents a user from directing root's file edits elsewhere.

5. I'd check that the linked patches apply in the stated order and that the evidence covers normal traffic, ordinary configuration updates and private key creation. I'd also ask why the advisory describes everything as confined to one qube when one fix concerns dom0, and what the retracted `S8-SG-02` claim was.

6. I would have skimmed these sentences:

   > It also detects the `<net/secure_seq.h>` API from the header, covering Linux `6.1.191+`, `6.6.160+`, `6.12.94+`, `6.18.17+`, `6.19.0–6.19.6` and `6.19.7+`, and aligns the prototype of `union tcp_seq_and_ts_off`.

   > Of the 19 Whonix 18 and Kicksecure repositories audited (`1,545` files), 12 were clean or covered by the baseline and 7 needed patches ([coverage ledger](../../verification/verified-patches/saturation/coverage-ledgers/s8-whonix-kicksecure-coverage.md)).

   > None of the issues let a workstation control the gateway's instruction pointer or run shell commands there, before or after the fixes (`PC_CONTROLLED = 0`).

   > Models used: finding and patches by models the records don't name, review by Claude Opus 5.5, text by Claude Opus 5.5.

7. There is no collapsed “Testing and verification” section. I would read the visible “Fix and how it was tested” section and open the proof files to distinguish the live Qubes results from the kernel and container tests.
