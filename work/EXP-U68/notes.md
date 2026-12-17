# EXP-U68 lane notes

- 2026-12-17T01:55:48Z lane start on aws2 (qubes-lab-aws2), boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636. Model: anthropic/claude-opus-5-5 (PI_MODEL=claude-opus-5-5); family.note says Fable was unavailable at start, so Opus 5.5 is the writer.
- skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-17T02:00Z
- guide read: qubes-vmm-xen, xen (references/repos/) 2026-12-17T03:05Z. No edit in any audited repository; the XTF test in live/xtf/tests/gfn-bounds is a test harness in a scratch checkout, not a patch.
- Hosts at lane start: aws3, aws4 and e2e1 timed out on ssh (port 22). aws (ip-10-77-1-179, boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88, Intel Xeon 6975P-C, 32 vCPU, kvm_intel nested=Y, KSM run=0) used for the QEMU arms. perf2bm (boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da) and perf3bm (boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd) run xen-hypervisor-4.19.6-7, KSM run=0; both used read-only only (no lock taken, nothing changed).
- No lab-capacity.sh on aws (/srv/e2e/scripts is empty there); capacity checked by hand before each QEMU run (free -g, uptime). Each arm uses 2 vCPUs and 3 GiB.
- Source trees (aws2 scratch /srv/lanes/EXP-U68/src, rebuilt by src/mktrees.sh): q43-4.19.6-9 = RELEASE-4.19.6 a7652a8c0c9f + 84 patches of qubes-vmm-xen release4.3 60777e871b5a; q44-4.22.0-1 = RELEASE-4.22.0 96a1856b5997 + 64 patches of qubes-vmm-xen main 9b0525df4bcc; stable-4.22 59e7e3917930; staging bc0508cfb96d (xenbits, 16 Dec 16:20 -0800).
- XSA texts and patches from xenbits (src/xsa/): advisory-537.txt sha256 prefix 120280c7a94696cb, xsa537.patch be837176850a5c8e, xsa537-4.19.patch c2ed2d4db7257543, advisory-538.txt f0367a9cc26e4856, xsa538.patch 54ec7dfc0beaaa82 (the two patch sums match the advisories).

- 02:10-02:45Z source review of the flush and bounds classes on q43-4.19.6-9, q44-4.22.0-1, stable-4.22 and staging; upstream fixes since the 29 Jul tags checked by forward/reverse apply (logs/source/patchcheck.txt).
- 02:48-02:55Z Qubes RPMs downloaded and verified (R4.3 release key), dom0 initramfs built per tools version, XTF test written (xtf/gfn-bounds).
- 02:55-03:13Z QEMU/KVM EPT arms on aws (4.19.6-7, 4.19.6-9, 4.22.0-1.18): all reject. QEMU TCG with EPYC-Milan could not run the nested guest (three attempts, logs/qemu/tcg-attempt*).
- 03:06-03:18Z Bochs built on aws2 with SVM; NPT arms: 4.19.6-7 and 4.22.0-1.18 alias, 4.19.6-9 rejects, rebuilt 4.19.6-9 rejects, rebuilt with 0512 reversed aliases.
- 03:00Z read-only checks on perf3bm (stub domain 265 is PV; VT-d shared EPT enabled) and perf2bm (version only). No lock taken, nothing changed.
- 03:20-03:27Z lane bundle synced to aws; scratch removed on aws (/srv/e2e/EXP-U68) and aws2 (src, live, prior).
- Model: every assistant message is anthropic/claude-opus-5-5 (session file and out.jsonl), no refusal fallback.
