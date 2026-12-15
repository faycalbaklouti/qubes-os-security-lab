# K3: qubes-manager "OK after Apply restarts full access", live proof for an issue

Scope changed mid-run (judge J3): issue only, `[low priority]`, no PR. The proof is a re-run of the issue's steps on the stock package.

Result: reproduced on bare-metal Qubes OS 4.3.2 with the shipped qubes-manager 4.3.25-1.fc41 (unmodified, rpm -V clean). Window opened with `qubes-vm-settings --tab firewall work-test`, real xdotool pointer clicks on :0, qube running behind a throwaway net qube. After Apply (1 min), the rule expired at 75 s; OK then saved a new accept rule (EXPIRE +54s) and the net qube's nftables chain got a plain `accept` again. Reopened window: box ticked, "0 min".

Files:
- proof/QubesOS__qubes-manager__fw-apply-ok/ (README.md, raw/run2-*.log + run1, scripts, screen/: 6 whole-screen PNGs, MP4 + captions, key-moment GIF)
- issue-final.md (visible text 1,942 bytes; observed trace in <details>; 4,751 bytes total)
- superseded/i8-rpm-stock-vs-patched-runs/: earlier RPM-built stock vs kit-patch runs (patch dropped by the judge). Not for publication. They showed the kit patch stopped the restart in the OK-after-expiry case and the six normal-use checks were identical, but the judge found the patch breaks changing the duration after Apply, so it stays unused.
- out/: the two RPMs built in a Fedora 41 container from tag v4.3.25-1 (stock, 4.3.25-1.k3stock) and v4.3.25-1 + kit patch (4.3.25-1.k3fix); orig/: the official signed 4.3.25-1 RPM used to restore dom0.

Host state after the run: qubes-manager-4.3.25-1.fc41 (official, SIGMD5 d47a05c5..., rpm -V clean), work-test/test-netvm/e2e-k3-fw/e2e-k3-net removed, screensaver/DPMS/notification settings restored, lock released. Logs kept in perf2bm:/root/e2e/K3/.

Not covered: second Apply instead of OK; packets from the qube (net qube has no uplink, effect shown in nftables); main (4.4.0) live.
Nothing was posted.

Run 2 (11:06-11:10 UTC, 12 Dec): same steps, whole-screen captures and video (user rule). Same result (+55s after Apply, gone at 75 s, +53s after OK, plain accept back in the net qube). Raw frames: video/k3frames (164 PNG, 9 MB, not in proof). issue-final.md now uses run 2 output and embeds s4/s5 with <SHA> placeholders.

Video overlay (12 Dec ~11:35 UTC): MP4/GIF regenerated from the same frames with cursor, click rings/captions and key captions drawn from run2-full-run.log (raw/overlay.py); title card for the 10x wait. Published as tracker 59a0e09; issue #11395 MP4/GIF links updated in place (only those two URLs).
