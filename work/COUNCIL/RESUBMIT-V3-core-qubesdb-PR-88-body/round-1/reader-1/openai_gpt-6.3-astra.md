1. This bounds how much memory a qube can consume in dom0 through QubesDB writes. Once the database reaches the limit, dom0 rejects further growth, but the qube keeps its own copy and still sees successful writes.

2. Root in a qube can make its QubesDB daemon in dom0 consume unbounded memory by continually adding keys. This puts dom0's memory at risk.

3. The daemon caps the database copy in dom0 at 16 MiB for writes from the qube. It counts entries and values, credits replaced values, and rejects writes exceeding the limit without disconnecting. Writes from dom0 remain unrestricted but count toward the limit.

4. Counting entries prevents empty values from escaping the limit. The reported usage of normal qubes leaves ample headroom. Why 16 MiB specifically, and why silent divergence between the two copies is acceptable, are not stated.

5. I'd check that every insertion, replacement and removal updates the counter correctly, including failed writes and bulk removals. Can a qube resume writing after freeing space? What happens when the two copies reconnect or resynchronize after diverging?

6. “The counter depends on it.”

   “Written with AI assistance: AI models found the problem, wrote the patch and this text, and ran the builds and the bare-metal tests.”

   “No step was checked by hand.”

7. Yes. I'd want to see whether dom0's actual memory use levels off, whether writes resume after removals, and how the normal usage figures were measured.
