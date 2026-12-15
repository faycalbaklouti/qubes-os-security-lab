Stops `meminfo-writer` from rewriting `"0"` to XenStore `memory/swapinfo` every 100 ms in qubes that use no swap (`main` only; `release4.3` has no swapinfo code).

In `4575219` (#140), `prev_used_swap == 0` was used as the "not yet reported" sentinel, which collides with `0` bytes of swap used. Commit `dbf2372` (#147) stopped repeated writes only when swap was non-zero.

### Change

- Initialize `prev_used_swap` to `-1` so the first sample is always written and subsequent samples are written only when they change by more than the threshold (matching `memory/meminfo`).

### Verification

- Nested Qubes R4.3 lab (with a qube-writable `memory/swapinfo` key matching `qubes-core-admin` `main`, idle Fedora 44 qube with no swap, 30 s): **291** `memory/swapinfo` writes on `main` vs **0** with this PR ([raw output](https://github.com/faycalbaklouti/qubes-os-performance-review/blob/a0c915acec54d549a9c3bb9e3cd347be5a510c3e/bench/vm-idle/evidence-realhw-and-lab.txt#L124-L130)). Not measured on bare metal. A unit harness for the writer loop (ASan/UBSan) can be added if wanted.
- Quick check in an R4.4/`main` `dom0` (running qube with `maxmem > 0` and no swap; prints ~300 before, 0 after):

```sh
timeout 30 xenstore-watch /local/domain/$(qvm-prefs QUBE xid)/memory | grep -c swapinfo
```

Written with AI assistance.
