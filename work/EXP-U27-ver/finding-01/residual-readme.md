With the fix, @P_UDP@ UDP packets and @P_SYN@ TCP SYNs that rule A no longer allowed still reached the upstream qube,
the last one @P_LAST@ s after the wake-up. dom0 had removed the rule from the firewall qube's QubesDB after @P_QDB@ s;
the firewall qube's nftables followed after @P_NFT@ s (`nftwatch.log`). The fix cannot shorten that part: it acts in
dom0, before the qubes are resumed, and the firewall qube applies the change once it runs again.

Lab B made that part long. From the moment dom0 asked the qubes to suspend, each qube there spent about half of its
CPU time in hardware interrupts and most of the rest waiting for a CPU (`top-e2e-u27v-fw.log` and
`top-e2e-u27v-c1.log` in `runs/final-patched-labB/`: 46 to 52 % `hi`, 37 % `st`), and it stayed that way after the
wake-up (`vcpu-snap.log`: every qube vCPU used about 13 s of CPU per 20 s, against 1 to 2 s before the request). qubesd
logged `qubes.SuspendPost timed out after 60 seconds` for all three qubes
(`runs/patched-long-rule-list-labB/journal-qubesd-tail.txt`), and the client sent @RATE_P@ probe rounds per second
instead of 10 (`logs/send-rate.txt`; lab A after its wake-up: @RATE_A@). dom0 itself was idle. Why the qubes of this
lab instance react to the suspend request like that was not investigated; lab A did not show it. The earlier patched
runs in lab B needed 30.6 s, 39.3 s and 24.5 s for this step. Without any suspend the same firewall qube applies an
update within 0.1 s (`runs/plain-patched-labB/`).

How long this window is on real hardware was not measured.

On 4.3.53 the old timer still fires later and saves the same rules once more. That is what every expiry already
does.
