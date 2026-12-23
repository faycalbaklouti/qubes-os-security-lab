No leads

All 6 entries across `qubes-gui-daemon/include/{double-buffer.h,error.h,list.h,shm-args.h,txrx.h,util.h}` (`r44`, identical in `r43`) passed the per-function review and bug-class sweep:

- **C memory & integer safety:** `double-buffer.h` and `error.h` contain only matching C prototypes; `shm-args.h` page/size math (`SHM_ARGS_SIZE = 397312`) bounds both MFN and grant-ref arrays with proper 8-byte alignment; `list_for_each` (`list.h:34-35`) is never called with in-loop deletion; `txrx.h` macros are only passed value structs/fixed arrays and `txrx-vchan.c` exits rather than returning partial I/O; `QUBES_ARRAY_SIZE` (`util.h:4-7`) rejects pointers at compile time.
- **Shared memory & double-fetch:** `shm_args` (`shm-args.h`) is shared solely between trusted dom0/GuiVM `qubes-guid` and `Xorg`/`shmoverride.so` under `flock`, never mapped by untrusted guests.
- **Path & filesystem safety:** `SHMID_FILENAME_LEN` (43) fits `SHMID_FILENAME_PREFIX` plus any 32-bit display number, and both callers check `snprintf` bounds on trusted dom0/GuiVM display identifiers.
- **Protocol framing, command injection, policy & network:** No parsing, escaping, command execution, policy logic, or firewall/network rules exist in these headers.
- **Error paths & resource exhaustion:** `check_xcb_void` (`util.h:10-18`) exits only the offending guest's per-VM `qubes-guid` on failed XCB sequence, automatically releasing `flock` without cross-qube or dom0 impact.
- **Historical QSB & duplicate check:** All prior `qubes-gui-daemon` advisories and PRs in `history.tsv` and `ref/tracker/` target `.c` implementations rather than these header definitions.
