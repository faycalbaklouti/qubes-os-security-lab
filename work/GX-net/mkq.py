import json
Q = "/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/"
L = "/srv/qubes-lab/runs/completion-20261212/GX-net/final/"
base = "https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4fe0a3bc3df3856fb6c3dc7231a92c7d4e8aef1a/proofs/linux__xen-net__e2e-2026-12-12/"
common = ("Anonymous [RFC PATCH net], NO Signed-off-by (note below --- asks a maintainer to take it over), AI disclosure below ---, "
          "From: faycalbaklouti <uugzozefng@proton.me>. Tested end to end on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, KSM off), "
          "stock torvalds/linux c7e6e95444f8 vs patched (same tree + the 7 GX patches), throwaway PVH guest pair, plus normal-use "
          "regression on both kernels; throwaway qubes and the 7.4.0-rc6-gx* vm-kernels were removed afterwards. Fresh on 12 Dec: "
          "applies to torvalds master 368c8aaaef5e, net 035e85510185, net-next 82560a7ce5dd, xen/tip linux-next 1c440400250c; no "
          "pending patchwork item; no overlap with XSA-544/546 or the mailed xen-netback 1/2+2/2, blkfront/blkback, gntalloc, x86/xen "
          "RFCs (FRESHNESS.md). Not mailed before (F-mail-ledger checked). Fixes: SHAs checked via the GitHub API (checkpatch only "
          "warns because the local tree is shallow). get_maintainer.pl re-run; bounced Oracle/Citrix addresses excluded. send.sh in "
          "the kit dir sends both as two separate threads (copy GX-net/final to /tmp/opencode/gxns/final on the local qube; it holds "
          "the mail lock and does the hydroxide swap); hsend.py --dry-run parsed both. The Proton SMTP limit was active at "
          "preparation time: send only after not_before. ")
items = [
    dict(id="GX-net3-xen-netfront-rx-double-read", lane="GX-net3", kind="mail",
         target="new thread: netdev@vger.kernel.org + xen-devel@lists.xenproject.org (recipients.txt; Cc security@xenproject.org: yes, see notes)",
         planned=[L + "xen-netfront/0001-xen-netfront-do-not-read-RX-responses-twice.patch", L + "xen-netfront/recipients.txt", L + "send.sh"],
         proof=base + "xen-netfront-1/README.md", not_before="2026-12-12T21:00:00Z",
         notes=common + "Result: the stock frontend accepted 27 skb fragments with off=4000 size=3000 (past the 4096-byte granted page) "
               "out of 21319 checked while a test module in the backend rewrote 11790 continuation slots; patched 0 of 19994 (9084 "
               "rewritten). security@ Cc verdict: YES, but marginal. A backend domain (Qubes sys-net) makes the frontend kernel build "
               "an out-of-page fragment, shown live, and Xen treats PV frontends as needing protection from backends. No leak back to "
               "the backend and no write past the page was shown; the text says so. A judge may drop the Cc if the bar is read as "
               "requiring a demonstrated leak or corruption. To send only this patch, use the first hsend.py call in send.sh."),
    dict(id="GX-net3-xen-netback-ctrl-ring-prod", lane="GX-net3", kind="mail",
         target="new thread: netdev@vger.kernel.org + xen-devel@lists.xenproject.org (recipients.txt; Cc security@xenproject.org: yes, see notes)",
         planned=[L + "xen-netback/0001-xen-netback-check-the-control-ring-producer-index.patch", L + "xen-netback/recipients.txt", L + "send.sh"],
         proof=base + "xen-netback-1/README.md", not_before="2026-12-12T21:00:00Z",
         notes=common + "Result: one event with req_prod = req_cons + 4294000000 made the stock backend's control IRQ thread "
               "(SCHED_FIFO 50, 2-vCPU backend guest) handle all 4.29e9 bogus requests: 26.3 s CPU, 29 s wall; patched rejects at "
               "once (Impossible number of control requests), 0 ticks. Pings through the backend kept working during the loop (max "
               "1.3 ms), so this is CPU burn in the backend, not an outage; the text says so. Frontend side simulated with a test "
               "module (Linux netfront has no control ring). security@ Cc verdict: YES. An unprivileged guest makes the backend "
               "(NetVM) burn real-time-priority CPU with one event, repeatably; Xen has treated guest-triggered backend DoS as XSAs "
               "(e.g. XSA-332, XSA-392). Priority low: availability only, control ring is a Windows-PV feature but any frontend can "
               "set one up. To send only this patch, use the second hsend.py call in send.sh."),
]
for it in items:
    with open(Q + it["id"] + ".json", "w") as f:
        json.dump(it, f, indent=1)
    print(Q + it["id"] + ".json")
