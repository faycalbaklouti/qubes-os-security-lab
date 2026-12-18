# Council DOCS-PROOFS-12-A2, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 41 cuts applied, 0 not found | - | - | 103 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 65 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOFS-12-A2/round-3/cut-docs.patch` (41 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A1 applies `qubes-doc.install` and A2 `qubes-builder.install`. On `main` both fail at gh with `Signature verification failed`. With the PR both install gh 2.107.0 and import the key `7F38BBB5...62313325`." WITH "A1 applies `qubes-doc.install` and A2 `qubes-builder.install`. Both fail with `Signature verification failed` on `main` and import key `7F38BBB5...62313325` with the PR."
- REPLACE "That attempt is kept in `logs/state-patched-attempt1-qubesd-down.log`, and the run was repeated." WITH "The interrupted run is in `logs/state-patched-attempt1-qubesd-down.log`. It was repeated."
- REPLACE "The columns are Fedora 42 (rpm 4.20.1), 43 and 44 (rpm 6.0.2), and ok means that gh 2.107.0 installed." WITH "Fedora 42 used rpm 4.20.1, Fedora 43 and 44 rpm 6.0.2. An ok means gh 2.107.0 installed."
- REPLACE "The script `containers/gh-inner.sh` puts the two files in place, imports the key and installs gh." WITH "`containers/gh-inner.sh` copies both files, imports the key and installs gh."
- REPLACE "`git-qrexec` starts a logging pipeline in the background, and that pipeline runs its own `exec cat`." WITH "`git-qrexec` starts a background logging pipeline with its own `exec cat`."
- REPLACE "The fix drops the `cat` from the logging line, which then logs only the request line, as it already does under dash." WITH "Without the `cat`, the logging line records only the request, as it already does under dash."
- REPLACE "The reverted arm left no refs on the server either. Its 30-clone loop ran twice, because an unrelated policy failure spoiled three calls of the first loop." WITH "Reverting left no refs on the server either. The 30-clone loop ran twice because an unrelated policy failure spoiled three calls in the first run."
- REPLACE "The log still works: after 30 patched clones, `~/log` has exactly 30 lines, all `git-upload-pack 3 big` (`loop-fixed.log`)." WITH "After 30 patched clones, `~/log` still has exactly 30 lines, all `git-upload-pack 3 big` (`loop-fixed.log`)."
- REPLACE "The PR's first version of the fix, tested there, gave the logging line `</dev/null` as input instead of dropping its `cat`." WITH "The first PR version tested there fed the logging line `</dev/null` instead of dropping its `cat`."
- REPLACE "The rows in detail (stock: `logs/test-stock.log`, patched: `logs/test-patched.log`):" WITH "Details from `logs/test-stock.log` (stock) and `logs/test-patched.log` (patched):"
- REPLACE "In the commands, the policy and the logs, the server qube's name ends in `-git` and the client's in `-gitc`." WITH "In commands, policy and logs, the server name ends in `-git` and the client name in `-gitc`."
- DELETE "Stock is `main` at `1023148`."
- REPLACE "Boot F ran only the patched build (stock: n/a)." WITH "Boot F ran only the patched build."
- REPLACE "The two patches mailed to the Devuan template author on 12 Dec 2026 were tested afterwards. Both patches were built the way the project ships them, and the templates ran on bare-metal Qubes OS 4.3.2." WITH "After the two patches went to the Devuan template author on 12 Dec 2026, both were built as the project ships them and tested on bare-metal Qubes OS 4.3.2."
- REPLACE "The template build still finished only because `distribution.sh` falls back to the next mirror." WITH "The build finished only because `distribution.sh` falls back to the next mirror."
- REPLACE "Each cell gives blocked, then allowed, as packets that reached the upstream responder." WITH "Each cell counts packets reaching the upstream responder, blocked first, then allowed."
- DELETE "The sent-series run saw this once."
- REPLACE "Each of nine Xen patches was tested against the stock code without it: the stock code failed every test and the patched code passed." WITH "All nine tests failed on stock Xen and passed with their respective patches."
- REPLACE "Patch subjects, results and normal-use checks:" WITH "Results and normal-use checks by patch:"
- REPLACE "The vPIC report and a new run of it on a later `staging` are in [the record of 15 Dec](../xenproject__xen__kits-2026-12-15/README.md)." WITH "[The record of 15 Dec](../xenproject__xen__kits-2026-12-15/README.md) has the vPIC report and a rerun on a later `staging`."
- REPLACE "On a real Xen host, real libxl issued XS_SET_TARGET, XS_RELEASE and XS_INTRODUCE, with a real Linux stubdomain." WITH "On a live Xen host with a Linux stubdomain, libxl itself issued XS_SET_TARGET, XS_RELEASE and XS_INTRODUCE."
- REPLACE "The test confirms everything the sent mail says, and it found one more effect of bug 1 that the mail does not mention:" WITH "The test confirms the mail's claims and shows one additional effect of bug 1:"
- REPLACE "This is a live test: a real Xen hypervisor and the real xenstored daemon, under ASan, in a nested KVM VM. It did not run on Qubes OS or without ASan." WITH "The live test ran Xen and xenstored under ASan in a nested KVM VM. It did not run on Qubes OS or without ASan."
- REPLACE "Each patch alone was tested only with the stand-in stub. Each patch alone passed `write`." WITH "Tested separately with only the stand-in stub, both patches passed `write`."
- REPLACE "The XTF `hvm64` `selftest` regression gives `Test result: SUCCESS` on the patched build." WITH "The patched build passes the XTF `hvm64` `selftest` (`Test result: SUCCESS`)."
- REPLACE "The verbatim traces are in `stock-debugy-dom0.log` and `stock-debugy-serial.log` (the panic) and in `patched-debugy-dom0.log` and `patched-debugy-serial.log` (the patched run). [`traces.md`](traces.md) has them in folded blocks." WITH "[`traces.md`](traces.md) folds the verbatim panic and patched-run traces listed under Files."
- REPLACE "The last three checks ran live on the nested Xen builds `patched-all-debugn` and `patched-all-debugy` under nested KVM QEMU" WITH "The last three checks ran live on Xen builds `patched-all-debugn` and `patched-all-debugy` under nested KVM QEMU"
- REPLACE "The pre-fix debug-build `ASSERT` panics and the multi-vCPU race crashes were not triggered live against unpatched Xen, because they are debug-only or need a non-default setup, at low priority." WITH "The `ASSERT` panics and multi-vCPU race crashes were not triggered live on stock Xen. They require debug builds or a non-default setup and were low priority."
- REPLACE "Live results for stock `staging` (`fd1959f`) and `fix.patch` alone, each with `CONFIG_DEBUG=n` and `CONFIG_DEBUG=y`:" WITH "Live tests compared stock `staging` (`fd1959f`) with `fix.patch` alone, using `CONFIG_DEBUG=n` and `CONFIG_DEBUG=y`:"
- REPLACE "The standard XTF `hvm64` and `pv64` `selftest` give `Test result: SUCCESS` on both patched builds." WITH "Both patched builds pass the XTF `hvm64` and `pv64` `selftest` (`Test result: SUCCESS`)."
- REPLACE "## Must keep working, checked live on arm 2 (`31bbd66f...`)" WITH "## Live regression checks on arm 2 (`31bbd66f...`)"
- REPLACE "The check that default Qubes OS 4.3.2 can't reach the path used `nm -D /usr/lib64/libvirt/connection-driver/libvirt_driver_libxl.so` and a reading of the `qubesd` source." WITH "The default Qubes OS 4.3.2 reachability check used `nm -D /usr/lib64/libvirt/connection-driver/libvirt_driver_libxl.so` and the `qubesd` source."
- REPLACE "All of these patched calls returned `rc=1` too." WITH "All patched calls here also returned `rc=1`."
- REPLACE "The verbatim logs are `stock-debugn-dom0.log`, `patched-debugn-dom0.log`, `stock-debugy-dom0.log` and `patched-debugy-dom0.log`, with the matching Xen serial logs. [`traces.md`](traces.md) has them in folded blocks." WITH "[`traces.md`](traces.md) folds the verbatim dom0 and matching Xen serial logs listed under Files."
- REPLACE "The conversion, `stime2tsc()`, overflows a 64-bit shift." WITH "`stime2tsc()` overflows a 64-bit shift."
- REPLACE "The team acknowledged the report privately that day." WITH "The team acknowledged it privately that day."
- REPLACE "The Qubes R4.3 `4.19.6` `-Werror` build shows `shl %cl,%rdi` without an overflow check in stock `objdump`." WITH "Stock `objdump` shows no overflow check in the Qubes R4.3 `4.19.6` `-Werror` build."
- REPLACE "The stock panic is `Assertion 'expiration - now > 0' failed at arch/x86/hvm/viridian/time.c:215`, and the stock livelock is `watchdog: BUG: soft lockup - CPU#1 stuck for 26s!`." WITH "Stock Xen reported `Assertion 'expiration - now > 0' failed at arch/x86/hvm/viridian/time.c:215` for the panic and `watchdog: BUG: soft lockup - CPU#1 stuck for 26s!` for the livelock."
- REPLACE "That the queued segment goes on to NDIS comes from the code." WITH "The NDIS handoff is inferred from the code."
- REPLACE "Both builds pass all 6 cases identically: 0 unwritten bytes, 0 leaked." WITH "Both builds pass all 6: 0 unwritten bytes, 0 leaked."
- REPLACE "[`cases-before-after.log`](cases-before-after.log) has the verbatim per-case output before and after the patch." WITH "[`cases-before-after.log`](cases-before-after.log) gives each case's verbatim before-and-after output."

### Reader

1. This rewrites 15 proof READMEs covering shaker, v4l2loopback, the Devuan template, Xen and the Windows PV network driver. It brings the test results, limitations and upstream status together so readers can see what each proposed fix actually demonstrated.

2. Maintainers and users following the original reports can mistake an earlier test for verification of the current patch. The Devuan mail also overstated what the firewall patch fixes and recommended a mirror that failed certificate verification.

3. The revised pages lead with the affected behavior, compare stock and patched results in tables, identify the tested revisions and link later records where available. They distinguish live tests from source inspection and standalone tests, document corrections and add model disclosures.

4. The tables let readers compare outcomes quickly. Keeping the commands, logs and limitations alongside them lets someone check a result without confusing a successful test with an upstream fix or a deployed update.

5. I'd check that the links resolve, the tested revisions match the revisions described, and the dated upstream status agrees with the tracker. Three points need attention:

   - The Xen PoD page reports precise speedups with host KSM enabled. Were those measurements repeated with KSM off?
   - The xenstored page says the lifecycle test “passes with no ASan,” but the introduction says every run used ASan. Does that mean no ASan **report**?
   - The Xen hardening page says three bugs were confirmed independently. Was that confirmation entirely by code inspection? The page says none was triggered on stock Xen.

6. I would have skimmed these sentences, particularly where they repeat information already in a table or record internal publication history:

   - “The wrappers call the test host's scratch directory `/work`.”
   - “The three throwaway qube names in the logs end in `-git`, `-fc` and `-deb`.”
   - “It was on in the build host, which only ran builds, nothing timing- or memory-sensitive.”
   - “XSAs 533, 534, and 536-541 were opaque preleased embargoed placeholders releasing 2026-12-15 12:00 UTC, so upstream mailing was to wait until after 2026-12-15 13:00 UTC.”
   - “The patched build passes the XTF `hvm64` `selftest` (`Test result: SUCCESS`).”
   - “Models used: the table above gives the model of each step of the PR, and this page's text was rewritten on 18 Dec by Claude Opus 5.5 with text review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no collapsed “Testing and verification” section in the supplied text. The proof pages already show their results. I'd open the individual trace and command folds when checking a disputed result or reproducing a test.
