# xen-netback: an empty last slot in the frag_list loop reads past a stack array

A malicious qube can make the Linux kernel of its net qube read past a stack array in the Xen network backend. The net qube is `sys-firewall` or `sys-net` on a default install. The bug is an incomplete fix of XSA-448 (CVE-2023-46838, commit `c7ec4f2d684e`). That fix moved `++shinfo->nr_frags` out of the `for` header and added a `continue` that skips empty slots, in both fragment loops of `xenvif_get_requests()`. In the first loop this still ends, because that loop already counts down `nr_slots`. The second loop, over the `frag_list`, still checks `shinfo->nr_frags < nr_slots` and never decrements `nr_slots`. There, an empty slot moves the request pointer forward but not the fragment counter, so the loop does not stop after the last slot.

The impact I could show is narrow. The loop reads one array element too far, and on the shipped Qubes OS 4.3.2 kernel that element holds the stack protector canary and half of a saved register. The backend then treats those bytes as a real request. It attempts a grant map with a canary-derived grant reference. When the map fails, it returns an error response that carries 16 bits of a kernel pointer. I did not capture that response from a live net qube. The tag is `[sec:mid]`, not `[sec:high]`, because nothing here shows controlled disclosure or memory corruption.

There is no embargo. The Xen Security Team gets the same facts by mail at `security@xenproject.org`, since it coordinates Linux `xen-netback` XSAs such as XSA-423 and XSA-448.

## What ran, and what did not

| Tier | What it shows | Where it ran |
|---|---|---|
| Source reading | The loop in `netback.c` at `v6.18.51`, line 489, and the later stages that consume its output | `drivers/net/xen-netback/netback.c` of `v6.18.51` |
| Userspace harness | The unchanged functions of `netback.c` under AddressSanitizer: `stack-buffer-overflow` READ at `txfrags[18]` before the fix, 0 errors after | Userspace, `gcc` with AddressSanitizer |
| Disassembly | The stack frame of the module that Qubes OS 4.3.2 ships, and what `txfrags[18]` overlays | `shipped-xen-netback-6.18.51.ko`, SHA-256 `17132c21838e4924ffd632dc11f6a06b91ac0126e9f8640be2aac104fc658a6b`, from `kernel-qubes-vm-6.18.51-1.qubes.fc41.x86_64` |
| Live regression | The one-line patched module still passes normal traffic | Qubes OS 4.3.2, throwaway net qube and app qube |

No hostile frontend ran against a live net qube. The live run shows that normal traffic still works with the patch. It does not reach the changed loop, because that needs 18 continuation slots.

The harness sources and their logs are not in this folder yet. The harness numbers below come from those runs.

## The fix

One line in `drivers/net/xen-netback/netback.c`. The `frag_list` loop counts `nr_slots`, as the loop above it does:

```diff
-		for (shinfo->nr_frags = 0; shinfo->nr_frags < nr_slots; ++txp) {
+		for (shinfo->nr_frags = 0; nr_slots > 0; nr_slots--, ++txp) {
```

`nr_slots` is at most `frag_overflow` there, and `xenvif_tx_build_gops()` limits `frag_overflow` to `MAX_SKB_FRAGS`. So `nr_frags` cannot exceed `MAX_SKB_FRAGS` either. If all remaining slots are empty, `nr_frags` stays 0 and the existing code frees the unused `nskb`.

The patch has no `Signed-off-by:` line and carries `Fixes: c7ec4f2d684e ("xen-netback: don't produce zero-size SKB frags")` and `Cc: stable@vger.kernel.org`. It applies to mainline `ec4bfec84a86`, `linux-6.18.y` `68322516d397`, `v6.18.51`, `v6.18.68` and `v7.3.9`. The line is the same in all of them. I found no later fix in mainline or stable.

Qubes OS pulls kernel patches through `PatchN:` lines in `kernel.spec.in` of `qubes-linux-kernel`. I opened no PR there. Once an upstream commit exists, it goes in as one more `PatchN:` line.

## Trigger

The frontend queues 18 continuation slots, the `XEN_NETBK_LEGACY_SLOTS_MAX` limit. Slots 0 to 16 are non-empty and `txfrags[17].size` is 0. With `CONFIG_MAX_SKB_FRAGS=17`, the first loop takes 17 slots and leaves `nr_slots` at 1 and `txp` at `txfrags[17]`. The `frag_list` loop answers the empty slot, steps `txp` to `txfrags[18]` and goes on, because `nr_frags` is still 0.

The 128 byte head copy (`XEN_NETBACK_TX_COPY_LEN`) must not consume a whole continuation slot. A first slot of 128 bytes or more, such as 200, stops the copy after the first slot. With 64 byte continuation slots, a first slot of 100 or 127 bytes spills into `txfrags[0]` without consuming it. All of these reach the loop in the harness sweep. A 14 byte first slot does not, because 14 + 64 <= 128, so the copy consumes whole continuation slots first.

Both Qubes OS kernel branches build `CONFIG_XEN_NETDEV_BACKEND=m` with `CONFIG_MAX_SKB_FRAGS=17`, `CONFIG_STACKPROTECTOR_STRONG=y` and `CONFIG_INIT_STACK_ALL_ZERO=y`.

## What `txfrags[18]` overlays in the shipped module

`struct xen_netif_tx_request` is 12 bytes: `gref` (4), `offset` (2), `flags` (2), `id` (2), `size` (2). In the shipped module, `xenvif_tx_build_gops.constprop.0` has a frame of `0x148` bytes after the six register pushes. All offsets below are from `rsp`.

| Frame offset | Content |
|---|---|
| `+0x034..+0x03f` | `txreq` |
| `+0x040..+0x067` | `extras[5]` |
| `+0x068..+0x13f` | `txfrags[0..17]`, zeroed at the loop head by a `rep stosq` of 27 qwords |
| `+0x140..+0x147` | stack protector canary |
| `+0x148..+0x177` | saved `rbx`, `rbp`, `r12`, `r13`, `r14`, `r15` |
| `+0x178..+0x17f` | return address into `xenvif_tx_action` |

The zeroing stops at `+0x13f`, so nothing after the array is zeroed. `txreq` and `extras[]` sit below the array, and the walk goes upward, so it never reaches memory that the guest controls. `xenvif_tx_action` loaded `rbx` with the `struct xenvif_queue *` just before the call, so that is what the saved `rbx` holds.

| Element | `gref` | `offset`, `flags` | `id` | `size` |
|---|---|---|---|---|
| `txfrags[18]` at `+0x140` | canary bytes 0..3 | canary bytes 4..7 | `rbx` bytes 0..1 | `rbx` bytes 2..3 |
| `txfrags[19]` at `+0x14c` | `rbx` bytes 4..7 | `rbp` bytes 0..3 | `rbp` bytes 4..5 | `rbp` bytes 6..7 |

The full table down to the return address is in [`defensive-build-summary.md`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/abd8832cf867faac92ede54749eeca694c86fc49/proofs/linux-xen-netback-fraglist-oob-20261229/defensive-build-summary.md).

## What the loop does with it

The statements below come from the source and the disassembly. No live run captured them.

When `rbx` bytes 2..3 are not 0, which is the usual case for a kernel pointer, the loop treats `txfrags[18]` as a real request:

1. `xenvif_tx_create_map_op()` copies the 12 bytes into `pending_tx_info` and builds a grant map operation with `gref` set to the low 32 bits of the canary.
2. That grant reference is not one the guest granted, so the map should fail. The error path of `xenvif_tx_check_gop()` (`netback.c:646` in `v6.18.51`) then calls `xenvif_idx_release()` with `XEN_NETIF_RSP_ERROR`. That sends a response whose `id` is `rbx` bytes 0..1, the low 16 bits of the `xenvif_queue` pointer, into the guest's TX ring.
3. When `rbx` bytes 2..3 are 0, the loop treats the element as empty and answers it. It then reads the next 12 bytes, which cover the saved `rbp`. The walk can go on through `r12` to `r15` and the return address in the same way.

I think 16 bits of a heap pointer say little about the kernel layout. The effect I can stand behind is an out-of-bounds read of the canary and saved registers, a bogus map operation and an extra error response. I did not trace what the consumed `pending_ring` slot does afterwards.

## Harness results

The harness compiles `xenvif_get_requests()` and the helpers it needs, cut unchanged out of `netback.c`, with stubs for the kernel types. The glue of `xenvif_tx_build_gops()` is written by hand. Case 1 is the 18-slot trigger with a 200 byte first slot.

Before the fix:

```
ERROR: AddressSanitizer: stack-buffer-overflow
READ of size 2 at ... in xenvif_get_requests
Address ... is located in stack of thread T0 at offset 402 in frame
    [176, 392) 'txfrags' (line 88) <== Memory access at offset 402 overflows this variable
```

After the fix:

```
RESULT case=1 ret=18 copy_ops=1 map_ops=17 skb_nr_frags=17 frag_list=NULL nskb_nr_frags=0 responses=1 oob_reads=0
exit=0
```

| Case | Before | After |
|---|---|---|
| 18 continuation slots, last one empty, first slot 200 or 100 bytes | ASan `stack-buffer-overflow`, exit 1 | `oob_reads=0`, exit 0 |
| Empty slots elsewhere, 17 slots, 18 non-empty slots, small and large first slots | same result | same result |
| All `2^18` empty and non-empty patterns, 8 first slot sizes, 2,097,152 runs | 7 out-of-bounds patterns | 0 |

## Live regression on Qubes OS 4.3.2

I built `xen-netback.ko` from `v6.18.51` with the one-line patch against the `kernel-devel-6.18.51-1.qubes.fc41` headers and the same compiler as the kernel. An unpatched rebuild has an instruction stream identical to the shipped module. I loaded the patched module in a throwaway net qube. It is unsigned, so loading taints the kernel.

```
6ef8dcc6e6bc3bd0f2a9898aa7dc6fc125def12071391bb289f02b93d4bfac31  /tmp/xen-netback-patched.ko
3 packets transmitted, 3 received, 0% packet loss
TX_BYTES=16777216 TX_SHA256=2bebf3347a51b4bfa37dc764f8541b3b34f99143b7ccdafc3ce81ec890ffe8a2
RX_BYTES=16777216 RX_SHA256=2bebf3347a51b4bfa37dc764f8541b3b34f99143b7ccdafc3ce81ec890ffe8a2
RX:  bytes packets errors dropped  missed   mcast
  16793848     407      0       0       0       0
```

The 407 packets average about 41 KB each, so the transfer used large GSO packets. The full log is [`live-netvm-regression-4.3.2.log`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/abd8832cf867faac92ede54749eeca694c86fc49/proofs/linux-xen-netback-fraglist-oob-20261229/live-netvm-regression-4.3.2.log).

## Not done

- No hostile frontend ran against a live net qube, so the response contents above are not a captured trace.
- No KASAN build of the backend ran.
- The patched module ran only on the 6.18.51 kernel of Qubes OS 4.3.2.
- I searched mainline, `linux-6.18.y`, the netdev patchwork, the Xen advisories and `QubesOS/qubes-issues` for an earlier report and found none. `lore.kernel.org` blocked the search, so that archive is not covered.

## Files in this folder

| What | File |
|---|---|
| Patch | [`0001-xen-netback-decrement-nr_slots-in-frag_list-loop.patch`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/abd8832cf867faac92ede54749eeca694c86fc49/proofs/linux-xen-netback-fraglist-oob-20261229/0001-xen-netback-decrement-nr_slots-in-frag_list-loop.patch) |
| Build, frame layout and duplicate search | [`defensive-build-summary.md`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/abd8832cf867faac92ede54749eeca694c86fc49/proofs/linux-xen-netback-fraglist-oob-20261229/defensive-build-summary.md) |
| Disassembly of the shipped frame | [`shipped-xenvif_tx_build_gops-disasm.txt`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/abd8832cf867faac92ede54749eeca694c86fc49/proofs/linux-xen-netback-fraglist-oob-20261229/shipped-xenvif_tx_build_gops-disasm.txt) |
| Live regression log | [`live-netvm-regression-4.3.2.log`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/abd8832cf867faac92ede54749eeca694c86fc49/proofs/linux-xen-netback-fraglist-oob-20261229/live-netvm-regression-4.3.2.log) |
| Review of the patch and harness | [`code-review.md`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/abd8832cf867faac92ede54749eeca694c86fc49/proofs/linux-xen-netback-fraglist-oob-20261229/code-review.md) |

To check the frame yourself, install `kernel-qubes-vm-6.18.51-1.qubes.fc41` and run `objdump -d --disassemble=xenvif_tx_build_gops.constprop.0` on its `xen-netback.ko`. Look for `sub rsp,0x148`, `lea rbp,[rsp+0x68]` and `mov ecx,0x1b` followed by `rep stos`.

<details><summary>Models used</summary>

| Step | Model | Turns |
|---|---|---|
| Discovery | `ai-gateway/gemini/gemini-4-neon` | 29 |
| Hostile triage | `ai-gateway/gemini/gemini-4-neon` | 7 |
| Hostile triage | `ai-gateway/gemini/gemini-4-carbon` | 26 |
| Hostile triage | `openai/gpt-6.3-astra` | 4 turns errored or refused |
| Fix and harness | `ai-gateway-anthropic/claude-sonnet-5-5` | 50 |
| Code and tree review | `ai-gateway/gemini/gemini-4-neon` | 15 |
| Review of the claims and the evidence | `anthropic/claude-opus-5-5` | 1 read-only pass |
| Defensive build, frame analysis and live regression | `ai-gateway-anthropic/claude-sonnet-5-5` | 1 pass |
| Text | `ai-gateway-anthropic/claude-sonnet-5-5` | 3 passes |
| Review of the text | `ai-gateway/gemini/gemini-4-carbon` | 1 read-only pass |

</details>

Written with AI assistance: Gemini 4 Neon and Carbon found and reviewed the bug. Gemini 4 Carbon reviewed this text and Claude Opus 5.5 reviewed the claims. Claude Sonnet 5.5 wrote the patch, harness, build, live regression and text. Nobody checked any of it by hand.
