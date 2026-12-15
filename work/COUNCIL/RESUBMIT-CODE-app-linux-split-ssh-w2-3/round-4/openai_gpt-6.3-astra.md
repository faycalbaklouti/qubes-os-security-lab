BLOCKING: none

NON-BLOCKING:
- Smallest fix | Replace the readability check in both directory scans with `-L` or `-e`, letting the existing `cat` assignment fail on read errors. The production diff does only that.
- State ownership | The service loop at `src/start-agent:43-46` and `load_from_dir()` at `src/split-ssh:86-89` own per-key options. These are the only two checks, both present on the base. No new reader or scheduling logic is introduced.
- Existing helpers | I searched both scripts for `.ssh-add-option`, `opts` and `load_from_dir`. There is no shared reader. The tests reuse `SplitSSHBase.setUp()` and `ssh_add()` at `tests/splitssh/tests.py:29-87,96-103`. The existing `wait_for_socket()` at lines 89-94 cannot establish that the restarted agent has loaded its key.
- Deletions | Keep both production hunks and both tests. The `-e` experiment missed linked options on Fedora and dangling links on both templates. `test_080` at lines 238-266 checks signing refusal after successful listing. `test_090` at lines 268-285 checks reload failure, the diagnostic and the empty agent. Neither test merely exercises a guard.
- Scope | An unreadable option file now stops the scan, as [DemiMarie requested](https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/3#issuecomment-7707738891). This also affects enrollment through `src/split-ssh:61`. Service failure invokes the existing restart policy. Missing-file defaults, explicit `add` arguments, SELinux labels and all eight existing tests remain unchanged.
- Verification | The shape check reports zero failures and warnings for `d63c4ac43b5819fc7edd206a95107795f7b1de2e`. The supplied lint record covers the preceding tree. The final package and reverted runs are still pending in the supplied evidence. Hold publication until those results include linked options and service recovery.

CHOICE: n/a

VERDICT: ship
