BLOCKING: none

NON-BLOCKING:
- Smallest fix | Zero the server structure and unshare only separately mapped rings whose buffers are set. The diff does that, with one incidental default change below.
- State ownership | `libxenvchan_server_init()` owns initialization at `tools/libs/vchan/init.c:338`. `libxenvchan_close()` checks the read and write mappings independently at `tools/libs/vchan/io.c:364,367`. These are distinct resources. `xen.spec.in:142` registers the patch once.
- Existing helpers | I searched the packaging patches, `tools/libs/vchan` and `tools/libs/gnttab`. `close_xs_srv()` already skips a null path at `init.c:309`. Patch 0602 supplies `xengntshr_unshare()`, which forwards the address unchecked at `gntshr_core.c:88–90` to Linux `munmap()` at `linux.c:508–512`. The existing `PAGE_SHIFT` checks exclude embedded rings.
- Deletions | None. Removing either pointer check permits an unshare of an unset buffer. Keep the order check first because client initialization sets both orders to zero at `init.c:428` before initializing the buffers. The repository has no unit test fixtures. No tests were added or changed.
- Behaviour beyond cleanup | `calloc()` also makes the server's previously uninitialized `blocking` bit zero (`tools/include/libxenvchan.h:85–86`). This gives callers that leave it unset deterministic nonblocking behaviour. No existing comparison, ring size, client default or public interface changes.
- Verification scope | The available `proof/README.md` identifies the earlier one-line tree `d10102e103bb`. Its results do not establish the two buffer checks on the reviewed tree `d2559619c6bf6a5df135fbdef484d079b324d393`. Keep that distinction in the submission record.

CHOICE: n/a

VERDICT: ship
