BLOCKING: none

NON-BLOCKING:
- Smallest fix | Make only the `qubes_var_run_t` requirement and its five dependent transitions optional. The diff does exactly that.
- State owner | `selinux/qubes-gui-daemon.te:4` drops the unconditional requirement. Lines 13–16 require the type once inside the optional block. Lines 17–21 retain five distinct filename transitions, one each for `shm.id.0` through `shm.id.4`. No duplicated condition.
- Existing helpers | Searched for `qubes_var_run_t`, `filetrans_pattern`, `optional_policy`, `optional`, `qubes_gui_shmid_t` and SELinux tests. The existing `filetrans_pattern` macro handles each transition. No repository helper or test fixture covers the optional dependency.
- Deletions | None. The comment at line 12 explains why the dependency is optional. Neither hunk can go. No tests were added or changed, and no test exercises a guard alone.
- Scope | No operators, defaults, packaging dependencies or existing permissions change. Without the type, the module can install without those five transitions. With it, all five calls retain their original arguments. I reconstructed tree `6b441e872bebee568b240fe0330a9d90d1b922a2` from the supplied patch and base. Build and live results come from the decision record; I did not rerun them.

CHOICE: n/a
VERDICT: ship
