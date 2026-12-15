# libxenvchan never sets its "blocking" flag

Found while revising QubesOS/qubes-vmm-xen#224 (15 Dec 2026), by reading the code. Not reproduced, no user report, no security impact: it stays in the tracker and is not part of #224.

## What

`struct libxenvchan` has a one-bit `blocking` field that decides whether `libxenvchan_read()`, `libxenvchan_write()`, `libxenvchan_recv()` and `libxenvchan_send()` wait for data or space (tools/libs/vchan/io.c). Neither `libxenvchan_server_init()` nor `libxenvchan_client_init()` sets it (tools/libs/vchan/init.c in Xen 4.19.6 and 4.22.0, the same with the Qubes patches applied), and both allocate the structure with `malloc()`. So the mode is whatever that memory held before, unless the caller sets it.

## Who is affected

- Callers that set it are fine: Qubes' libvchan wrapper (qubes-core-vchan-xen) and `tools/vchan/node.c` set `blocking` after init.
- `tools/vchan/vchan-socket-proxy.c` and `tools/vchan/node-select.c` never set it. vchan-socket-proxy runs in dom0 for stubdomain consoles and QMP. In a fresh process the first allocation usually comes from zeroed memory, which gives non-blocking mode, so it works in practice; a reused heap chunk could flip it.

## How to see it

    grep -n 'blocking' tools/libs/vchan/init.c tools/vchan/vchan-socket-proxy.c tools/vchan/node-select.c

shows no assignment in any of them.

## What a fix would do

Zero the structure in both init functions (`calloc()`), or set `ctrl->blocking = 0` explicitly next to the other fields they initialize. #224's revision does the first only in `libxenvchan_server_init()`, because that's where the crash it fixes lives; the client side is left as it is.
