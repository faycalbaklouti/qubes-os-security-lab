# Bug-Class Checklist — X44-0200

Chunk: `X44-0200` (`r44`, `xen/common/vsprintf.c:1-826`, `xen/common/wait.c:1-293`).

- **a. Sizes, counts, and indices from a guest:**
  Checked `vsnprintf` (`vsprintf.c:489-497`, `520-546`, `672-677`), `number` (`vsprintf.c:44-137`), `string` (`vsprintf.c:139-163`), `print_bitmap_list` (`vsprintf.c:166-205`), `print_bitmap_string` (`vsprintf.c:208-247`), `pointer` `%*ph` (`vsprintf.c:347-350`), `xvasprintf` (`vsprintf.c:775-793`), and `__prepare_to_wait` stack length check (`wait.c:152-154`, bounded to `PAGE_SIZE`). All Xen callers pass trusted compile-time format strings and bounded buffer sizes; `%*ph` clamps `field_width` to `[1, 64]`, `%*pb` rejects negative widths, and every write guards `str < end`. `number` line 64 negates `LLONG_MIN` as signed before unsigned conversion, yielding `2^63` without OOB access. Leads: none.

- **b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`:**
  Checked all array indexing in `vsprintf.c` (`digits[]` indexed by `do_div(num, base)` at line 88 and constant `33` at line 110; `tmp[i]` at lines 86-88, 128; `bitmap[word]` at line 231; `hex_buffer[i]` at line 377) and `wait.c` (no array indexing). None use a guest-controlled array index into Xen secrets or tables. Leads: none.

- **c. Guest memory double fetch / guest copy helpers:**
  Checked both files for `copy_from_guest`, `copy_to_guest`, `__copy_*`, and `guest_handle_*`. Neither `vsprintf.c` nor `wait.c` accesses guest memory directly. Leads: none.

- **d. Locking, RCU, teardown races, and use-after-free:**
  Checked `vsprintf.c` (pure stack state; `vprintk_common` serializes its static `buf[1024]` under `console_lock`) and `wait.c` (`wq->lock` in `wake_up_nr` lines 97-107, `prepare_to_wait` lines 268-272, `finish_wait` lines 282-292; lock order `ved->lock -> wq->lock` from `vm_event_get_response -> vm_event_wake -> wake_up_nr`; lockless `list_empty(&wqv->list)` fast-path in `finish_wait` line 282 paired with locked recheck at line 286 and domain ref held across `wake_up_nr`). Checked `vcpu_reset` (`domain.c:1836-1837`) clearing `VCPU_AFFINITY_WAIT` and caught safely by `check_wakeup_from_wait` line 197. Checked `__prepare_to_wait` (`wait.c:148-167`) and `check_wakeup_from_wait` (`wait.c:243-249`) stack save/restore against `CONFIG_XEN_SHSTK=y` (`reset_stack_and_call_ind` unwinds the primary shadow stack via `SHADOW_STACK_WORK` in `arch/x86/include/asm/current.h:155-171`, while `wait.c` restores only `%rsp`). Leads: `X44-0200-01`.

- **e. Reference counts and leaks on error paths:**
  Checked `xvasprintf` (`vsprintf.c:785-792`, returns `-ENOMEM` without modifying `*bufp`; sole Xen caller `ioreq_server_alloc_rangesets` frees via `xfree` at `ioreq.c:522`). Checked `init_waitqueue_vcpu` (`wait.c:44-55`, frees `wqv` if `alloc_xenheap_page()` fails), `destroy_waitqueue_vcpu` (`wait.c:65-80`), and `get_knownalive_domain()`/`put_domain()` + `vcpu_pause_nosync()`/`vcpu_unpause()` pairing across `prepare_to_wait` (`wait.c:270-271`), `wake_up_nr` (`wait.c:103-104`), and `finish_wait` (`wait.c:289-290`). Leads: none.

- **f. Error paths leaving state half-updated:**
  Checked `init_waitqueue_vcpu` (`wait.c:50-54`), `__prepare_to_wait` (`wait.c:126-133` and `169-176`, both crash the domain before adding to `wq->list` or setting `wqv->esp`), and `check_wakeup_from_wait` (`wait.c:197-206`, crashes domain and raises `SCHEDULE_SOFTIRQ` without longjmping). Checked `xvasprintf` (`vsprintf.c:786-787`). Leads: none.

- **g. Hypercall continuations, preemption, and unbounded work:**
  Neither file implements hypercall continuations. Checked `vsnprintf`/`number`/`string`/`print_bitmap_*` loops (all bounded by trusted Xen buffer sizes/format strings/bitmaps, `%*ph` capped at 64 bytes) and `wake_up_nr` (bounded by waiting vCPUs <= `max_vcpus`). Leads: none.

- **h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths:**
  Checked `ASSERT(base >= 2 && base <= 36)` (`vsprintf.c:54`, callers pass 8/10/16), `BUG_ON(((int)size < 0) || ((unsigned int)size != size))` (`vsprintf.c:489`, all built Xen callers pass small constants or `0`/`size+1` for short `ioreq_server` names), `BUG_ON(!list_empty(&wqv->list))` (`wait.c:73`, protected by domain refcount while queued), `ASSERT(wqv->esp == NULL)` (`wait.c:123`), `ASSERT(list_empty(&wqv->list))` (`wait.c:191,267`), `ASSERT_NOT_IN_ATOMIC()` (`wait.c:264`), and `domain_crash()` paths (`wait.c:129,172,200`). Checked indirect supervisor `#CP` panic via `do_entry_CP()` (`arch/x86/traps.c:2234`) triggered by `check_wakeup_from_wait` (`wait.c:243-248`) returning with a mismatched CET shadow stack. Leads: `X44-0200-01`.

- **i. Uninitialized data copied to a guest:**
  Neither file copies structures or buffers to guest memory. Leads: none.

- **j. 32-bit compat translation, PV/HVM/PVH differences, and other-vCPU state:**
  Checked both `hvm_do_resume` (`arch/x86/hvm/hvm.c:523`) and `continue_pv_domain` (`arch/x86/x86_64/entry.S:699`) paths into `check_wakeup_from_wait`; both execute a `CALL` pushing a shadow-stack return address before `check_wakeup_from_wait` longjmps to `.L_wq_resume`, so both HVM/PVH and PV64 domains hit the CET-SS mismatch when `vm_event` waitqueues are active. `CONFIG_PV32` is disabled. Leads: `X44-0200-01`.

- **k. XSM checks:**
  Verified XSM gates on all callers reaching `vsprintf.c` and `wait.c`: `scnprintf` (`do_pm_op` behind `xsm_sysctl(XSM_PRIV)` at `sysctl.c:45`), `xasprintf`/`xvasprintf` (`ioreq_server_dm_op` for stub domains), and `wait.c` `vm_event` paths (`XEN_DOMCTL_vm_event_op` enable gated by `xsm_domctl(XSM_PRIV)` at `domctl.c:550`). No missing XSM check found in this chunk. Leads: none.

- **l. Chunk XSA history (`XSA-254` on `xen/common/wait.c`):**
  Checked `XSA-254` (`f9eb74789af7` removed `TRAP_regs_partial` handling in `__prepare_to_wait`, followed by `7a105f7c76` dropping `entry_vector` save/restore and `f03567bd7e`/`da74c951e4` removing the indirect jump and documenting RSB safety). Those fixes are complete for GPR frames and RSB/indirect jumps, but subsequent CET Supervisor Shadow Stack activation (`b60ab42db2`, `CONFIG_XEN_SHSTK=y`) left `__prepare_to_wait`/`check_wakeup_from_wait` without shadow-stack save/restore. Leads: `X44-0200-01`.
