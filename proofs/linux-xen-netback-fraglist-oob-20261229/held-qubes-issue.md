# A malicious qube makes its net qube kernel read past a stack array in xen-netback [sec:mid]

### Qubes OS release

Qubes OS 4.3.2 with `kernel-qubes-vm-6.18.51-1.qubes.fc41`. The same line is in v6.18.68 and v7.3.9.

### Brief summary

Security grounds: a malicious qube controls the TX ring of its network frontend. A crafted packet makes the kernel of its net qube read past a stack array in the Xen network backend and act on stack bytes as if they were a request. This works against any net qube on the default 4.3.2 kernel. I showed it in a userspace harness and in the disassembly of the shipped module, not with a hostile frontend on a live net qube.

The cause is an incomplete XSA-448 fix (CVE-2023-46838). The second slot loop in [`xenvif_get_requests()`](https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git/tree/drivers/net/xen-netback/netback.c?id=ec4bfec84a86f7dc056c3d44d7bf27e394e2c2d7#n489) skips empty slots with `continue`, but it still stops on `nr_frags`, which an empty slot never advances:

```c
		for (shinfo->nr_frags = 0; shinfo->nr_frags < nr_slots; ++txp) {
			if (unlikely(!txp->size)) {
				make_tx_response(queue, txp, 0,
						 XEN_NETIF_RSP_OKAY);
				continue;
			}
```

### Steps to reproduce

The overlay can be checked without running anything hostile.

1. Install `kernel-qubes-vm-6.18.51-1.qubes.fc41` and take `xen-netback.ko` from it (SHA-256 `17132c21838e4924ffd632dc11f6a06b91ac0126e9f8640be2aac104fc658a6b`).
2. Run `objdump -d --disassemble=xenvif_tx_build_gops.constprop.0` on it.
3. Look for `sub rsp,0x148` and `lea rbp,[rsp+0x68]`. Then look for `mov ecx,0x1b` followed by `rep stos`, which zeroes `rsp+0x68` to `rsp+0x13f`. The canary sits at `rsp+0x140`.

The trigger is 18 continuation slots on a kernel with `CONFIG_MAX_SKB_FRAGS=17`. Slots 0 to 16 are non-empty and slot 17 has size 0. The 128 byte head copy (`XEN_NETBACK_TX_COPY_LEN`) must not consume a whole continuation slot. A first slot of 128 bytes or more, such as 200, stops the copy after it.

### Expected behavior

The kernel handles the 17 non-empty slots and the empty one, and reads nothing beyond the 18-entry array.

### Actual behavior

After the empty slot the loop steps to the element behind the array, because `nr_frags` is still 0. On the shipped module that element overlays the stack protector canary and the low half of the saved `rbx`, which holds the `struct xenvif_queue` pointer. The next element covers the saved `rbp`, and then `r12` to `r15` and the return address.

<details><summary>Decisive lines</summary>

Userspace harness, unchanged `netback.c` functions under AddressSanitizer:

```
before: ERROR: AddressSanitizer: stack-buffer-overflow
        READ of size 2 at offset 402 in frame [176, 392) 'txfrags'
after:  map_ops=17 frag_list=NULL nskb_nr_frags=0 oob_reads=0 exit=0
```

</details>

### Additional information

What the loop does with those bytes comes from the source and the disassembly. When bytes 2..3 (bits 16..31) of the pointer are not 0, which is the usual case, the loop builds a grant map operation with the low 32 bits of the canary as the grant reference. That map should fail. The error path of `xenvif_tx_check_gop()` then sends the guest a `XEN_NETIF_RSP_ERROR` response with `id` set to the low 16 bits of the `xenvif_queue` pointer. I think 16 bits of a heap pointer reveal little, so I tagged this `[sec:mid]`. I did not trace the `pending_ring` accounting after that, and I did not capture the response from a live net qube.

The one-line fix counts the loop by `nr_slots`, as the loop above it does:

```diff
-		for (shinfo->nr_frags = 0; shinfo->nr_frags < nr_slots; ++txp) {
+		for (shinfo->nr_frags = 0; nr_slots > 0; nr_slots--, ++txp) {
```

I built the patched `v6.18.51` module and ran it in a throwaway net qube on Qubes OS 4.3.2. A 16 MiB TCP transfer from the app qube to the net qube kept its SHA-256 and ping lost no packets. That shows normal traffic still works and does not reach the changed loop. The patch, the stack frame table and the logs are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/abd8832cf867faac92ede54749eeca694c86fc49/proofs/linux-xen-netback-fraglist-oob-20261229).

Xen status: I mailed `security@xenproject.org` with no embargo, as an incomplete fix of XSA-448. The Xen Security Team coordinates `xen-netback` XSAs such as XSA-423 and XSA-448. I found no earlier fix or report in mainline, `linux-6.18.y`, the netdev patchwork or the Xen advisories. `lore.kernel.org` blocked my search.

I opened no `qubes-linux-kernel` PR. Once an upstream commit exists, it can go in as a `PatchN:` line in `kernel.spec.in`.

Written with AI assistance: Gemini 4 Neon and Carbon found and reviewed the bug. Gemini 4 Carbon reviewed this text and Claude Opus 5.5 reviewed the claims. Claude Sonnet 5.5 wrote the patch, harness, build, live regression and text. Nobody checked any of it by hand.
