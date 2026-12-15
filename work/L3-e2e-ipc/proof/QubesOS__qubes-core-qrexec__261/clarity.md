# QubesOS/qubes-core-qrexec#261 (head 2e2737bf)

Verdict: needs changes

This is the most confusing of the set.
1. The first line claims both directions "fail" over 4 KiB. The live run shows dom0 -> qube command lines up to 60 KB already work on stock Xen. Only the qube -> dom0 trigger message fails, and when it does the caller's `qrexec-daemon` exits. The Tested paragraph says this, but the opener still contradicts it. The user-visible effect (a qube loses qrexec until restart) should lead.
2. In the before/after fold, the stock line prints `caller daemon alive (pid 796620)`, while the daemon log shows pid 796487 exiting. Read alone, that line contradicts the claim. The `alive()` helper's `pgrep -f` most likely matched a forked child with the daemon's command line. One visible sentence should say so, so nobody has to work it out.
3. The proof README lists untested cases the body doesn't mention: the libvchan-socket build, and a PR caller calling a stock target with a long argument.
4. "0 merge conflicts across all 13 active PRs" will go stale and says nothing a reviewer needs. "pre-fix FAIL -> post-fix PASS" is arrow soup.
5. Three folds won't get opened: the test script (which also carries the generic swap-start.sh), the package-swap log, and the CI checks. The regression fold already prints the daemon hashes that prove which binary ran.

## Edits

replace: ``qrexec-daemon` and `qrexec-agent` send and receive control-vchan payloads in a single `libvchan_send()`/`libvchan_recv()` call, which fails when payloads exceed the 4096-byte Xen control vchan ring.`
with: `A qube that calls a service whose name plus argument is longer than about 4 KiB makes its own dom0 `qrexec-daemon` exit, and the qube has no qrexec until it restarts. `qrexec-daemon` and `qrexec-agent` send and receive control-vchan payloads in a single `libvchan_send()`/`libvchan_recv()` call, which can't exceed the 4096-byte Xen control vchan ring.`

replace: `with `-Wall -Wextra -Werror`, ASan/UBSan 4096 B ring test (pre-fix FAIL -> post-fix PASS), 3x100k fuzz runs, `xvfb-run ./run-tests` (`406/406`), `black`, and `pylint`. Clean on `release4.3` and `0` merge conflicts across all 13 active PRs.`
with: `with `-Wall -Wextra -Werror`, an ASan/UBSan 4096 B ring test (fails before the fix, passes after), 3x100k fuzz runs, `xvfb-run ./run-tests` (`406/406`), `black`, and `pylint`. Applies cleanly to `release4.3`.`

replace: `Long dom0 -> qube command lines (5 to 60 KB) already worked on stock, and normal calls work with stock, PR and mixed (stock agent, PR daemon) qubes. Commands and raw log:`
with: `Long dom0 -> qube command lines (5 to 60 KB) already worked on stock, so on Xen the `MSG_EXEC_CMDLINE` part of the change isn't needed for them. Normal calls work with stock, PR and mixed (stock agent, PR daemon) qubes. Not tested live: the libvchan-socket build, and a PR caller calling a stock target with a long argument. Commands and raw log:`

add visible lines after `Commands and raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1b96483ac18989f83545404d617f3af9ecfe4633/proofs/QubesOS__qubes-core-qrexec__261/README.md`:
````
```text
# qube -> qube call with a 4500-byte service argument
stock: Request refused exit=126
       qrexec-daemon.c:184:handle_vchan_error: Error while vchan recv params4(service_name), exiting
       next dom0 call: connect /var/run/qubes/qrexec.e2e-l3-x261s: No such file or directory
PR:    arglen=4500 from=e2e-l3-x261p 8 exit=0
```

In the stock line of the trace below, `caller daemon alive (pid 796620)` is not the qube's daemon (pid 796487, which exited). The check matched a process other than the daemon.
````

remove fold: `Test script (dom0)`

remove fold: `dom0 package swap: PR qrexec-daemon for x261p, x261m, y261p; stock restored`

remove fold: `Unit tests / CI on the PR head (GitHub checks)`

Kept unchanged: the `[low priority]` title, `Fixes QubesOS/qubes-issues#11377`, the regression, before/after and extra-stock-run folds, and `Written with AI assistance.` as the last line. Before posting, the author should confirm what pid 796620 was (the run log or `ps` at that time). If it can't be confirmed, use "matched a process other than the daemon" without naming the cause.
