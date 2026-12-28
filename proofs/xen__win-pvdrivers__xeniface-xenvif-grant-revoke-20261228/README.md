# Proof: xeniface and xenvif free or reuse memory that another domain still has mapped

The Xen Windows PV drivers xeniface and xenvif can free or reuse memory while another domain still has it mapped. In Qubes OS that domain is a qube, so a compromised qube can keep reading and writing memory of a Windows qube. Both problems were checked in a harness that runs the real driver functions on Linux. Nothing was built with the Windows Driver Kit or run on Windows or Xen.

In xeniface, a release build of the Qubes pin never revokes the grants of a shared region, because the only revoke call sits inside an `ASSERT` (part A). Upstream fixed that in October. Upstream xeniface still frees the memory when a revoke fails (part B). The patch for part B adds 12 lines and removes 4.

In xenvif, all 17 calls of `RevokeForeignAccess` cast the result to `VOID`. At 10 of them the driver then frees, reuses or completes the memory. An upstream series in review addresses this by deferring the release. The patch here is a smaller change that leaks the page instead. It adds 123 lines and removes 64.

## Reports

Each problem went to security@xenproject.org in its own mail on 2026-12-28, with no embargo. The xeniface problem is [QubesOS/qubes-issues#ISSUE_XENIFACE_NUM](https://github.com/QubesOS/qubes-issues/issues/ISSUE_XENIFACE_NUM) in the Qubes tracker. The xenvif problem is [QubesOS/qubes-issues#ISSUE_XENVIF_NUM](https://github.com/QubesOS/qubes-issues/issues/ISSUE_XENVIF_NUM).

The patches are in [patches/](patches/) and have no Signed-off-by. They come from an anonymous AI-assisted report, so nobody has certified the Developer's Certificate of Origin. No downstream `qubes-vmm-xen-windows-pvdrivers` PR is open.

## Security grounds

xeniface: the attacker is a compromised qube that a Windows qube sends a qrexec call to, for example a file copy. In part A the grants stay valid, so the attacker can map the pages at any time after the call. In part B the attacker keeps a mapping open so that the revoke fails. The boundary is the one between qubes. The precondition is a Windows qube with Qubes Windows drivers built in the Release configuration, which the builder uses by default. Shown: in the harness, memory that the driver freed is written through a mapping that is still open. Not shown: a run on a real system.

xenvif: the attacker is a compromised net qube, the network backend of a Windows qube, which Qubes OS treats as untrusted. It keeps a mapping of a ring, request or buffer page open, so the revoke fails. The boundary is the one between the net qube and the Windows qube. The precondition is a Windows qube with xenvif and a net qube, which every networked Windows qube has. Shown: in the harness, pages that the driver freed or put back in a cache are written through a mapping that is still open. Not shown: a run on a real system, or what those pages hold.

## Upstream status on 28 December

| Item | Status | Link |
| --- | --- | --- |
| xeniface part A | Fixed by `a8e3f731` on 13 October. The Qubes pin `7b8732cb` is older. | [list thread][ml-assert] |
| xeniface part B | Known upstream: a reviewer wrote on 22 November that xeniface ignores a failed revoke and has to handle it. No patch found. | [review message][ml-review] |
| xenvif revoke handling | Addressed by patches 11 and 15 to 24 of a v2 series of 11 December. The series is in review and is not in master `c042e3b5`. It needs the xenbus V5 interface, which the xenbus pinned by Qubes lacks. | [cover letter][ml-xenvif] |
| xenbus revoke loop | Fixed upstream in October. The xenbus pinned by Qubes still has the off-by-one that reports success after 100 failed tries. | [patch][ml-xenbus-loop], [issue 11361][qi-11361] |
| xenvif whole-page transmit grants | `TransmitterAlwaysCopy` defaults to 0 and the driver grants the whole page. I found no change for it in the series. | [transmitter.c][xenvif-default] |
| Xen support statement | [SUPPORT.md][xen-support] says that the Windows netfront and blkfront trust the backend and that bugs which let it cause mischief aren't security vulnerabilities. | |

[XSA-396](https://xenbits.xen.org/xsa/advisory-396.html) treated the same flaw in the Linux frontends and in the Linux gntalloc driver as a vulnerability. Qubes OS treats the net qube and the other qubes as untrusted.

## Revisions tested

| Item | Value |
| --- | --- |
| xeniface, Qubes pin | `7b8732cba3e06aec0e19498460a68e02ed04689f` of 25 June 2026 |
| xeniface, upstream | master `e2ae4b01e4079a612253576080d02bb62c097ba9` of 11 December 2026, tree `e1ba3b07d72f024a787563f36293808303759693` |
| xeniface, patched | upstream plus the patch, tree `d37788ecd53d6d4a299961f18ec174b180302647`, 12 added and 4 removed lines |
| xenvif, upstream | master `c042e3b5beb149ab176bfffe785321388632540f` of 26 October 2026, tree `dd3e162ed1650561623f801cb1e95fd37fc5fb3b` |
| xenvif, patched | upstream plus the patch, tree `eb582c9aa313d12522d6dbd6f186a6d9196c4e81`, 123 added and 64 removed lines, 91 and 32 ignoring whitespace |
| xenvif, Qubes pin | `94853a036fb318fb1eec481ac3fb9d01d0a90cdf` of 28 July 2026. The harness did not run on it. It has the same 17 calls by count: 6 in `controller.c`, 4 in `receiver.c` and 7 in `transmitter.c`. |
| Qubes drivers repository | `qubes-vmm-xen-windows-pvdrivers` `b3a10ee8e6597fa43a1ed826b449a9e92c675e68`, version 4.2.1 of 8 December 2026, head of `main` and `release4.3` |
| Tools | gcc 13.3.0, clang 18.1.3, GNU objdump 2.42 and Python 3.12.3 on Ubuntu 24.04, as in [logs/run.txt](logs/run.txt) |

SHA-256 of the patch files, as in [patches/SHA256SUMS](patches/SHA256SUMS):

```text
7725073e4c0205d9be8f858912c4bbd0f775484881a8994780a2f485e89256e7  xeniface/0001-xeniface-Don-t-release-granted-memory-if-a-revoke-fa.patch
df2dcdf367bec0882121af28018c29f112ebeaf4cc3080bd518eb877a791ec74  xenvif/0001-xenvif-Don-t-reuse-pages-that-the-backend-still-maps.patch
```

## Results

Each case runs every scenario on every revision under AddressSanitizer and UndefinedBehaviorSanitizer, 102 runs in all. UAF means that AddressSanitizer reported a heap-use-after-free. The full tables are in [logs/run.txt](logs/run.txt), and every scenario has its own log under [logs/](logs/).

| Case | Code under test | Scenarios | Result |
| --- | --- | ---: | --- |
| h1 | xeniface `GnttabStopSharing` | 4 | Qubes pin: 4 UAF. Upstream: 2 UAF, the two with a failed revoke, and 2 OK. Patched: 4 OK. |
| h4a | xenvif transmit poll, transmit ring disconnect and three controller functions | 31 | Upstream: 13 UAF, every scenario with a failed revoke, and 18 OK. Patched: 31 OK. |
| h4a2 | 4 of the h4a scenarios, built with clang and unsigned-overflow checks | 4 | Upstream: 2 UAF and 2 OK. Patched: 4 OK. |
| h4b | xenvif receive drain, receive poll and receive ring disconnect | 10 | Upstream: 7 UAF, every scenario with a failed revoke, and 3 OK. Patched: 10 OK. |

Part A, the pinned xeniface source preprocessed with `gcc -E` and `__analysis_assume` defined as empty:

| Build | Calls of `RevokeForeignAccess` | Calls of `UnmapForeignPages` |
| --- | ---: | ---: |
| free, `DBG=0` | 0 | 1 |
| free, `DBG` undefined | 0 | 1 |
| checked, `DBG=1` | 1 | 2 |

`GnttabStopSharing` compiled with `gcc -O2` from the extracted text has 0 indirect calls for the pin, 1 for upstream and 1 patched. The revoke is the only call through a function pointer in it. The outputs are in [logs/partA/](logs/partA/).

## Decisive output

The free-build loop of `GnttabStopSharing` in the pinned source, from [logs/run.txt](logs/run.txt):

```text
        for (ULONG Page = 0; Page < NumberPages; Page++) {
            do { ; } while (0);
        }
```

xeniface part B, unpatched upstream, scenario `kernel_revoke_fails`, excerpt of [the log](logs/h1_xeniface_stopsharing/upstream-e2ae4b0-kernel_revoke_fails.log):

```text
==1317282==ERROR: AddressSanitizer: heap-use-after-free on address 0x527000001100 at pc 0x620004976215 bp 0x7ffc4b383b60 sp 0x7ffc4b383b50
WRITE of size 1 at 0x527000001100 thread T0
    #0 0x620004976214 in run /tmp/winpv-harness/tests/h1_xeniface_stopsharing.c:158
0x527000001100 is located 4096 bytes inside of 12288-byte region [0x527000000100,0x527000003100)
freed by thread T0 here:
    #1 0x620004975ee0 in __FreePoolWithTag /tmp/winpv-harness/tests/h1_xeniface_stopsharing.c:79
    #2 0x620004975ee0 in GnttabStopSharing /tmp/winpv-harness/tests/build/h1_xeniface_stopsharing/upstream-e2ae4b0/stopsharing.inc:48
```

The same scenario with the patch, from [the log](logs/h1_xeniface_stopsharing/patched-kernel_revoke_fails.log):

```text
revoke_calls=3 memory_released=0 pages_still_locked=0 user_mapping_left=0 peer_writes=1
```

xenvif, unpatched, transmit poll, scenario `poll_buffer_revoke_fails`, excerpt of [the log](logs/h4a_tx_controller_revoke/before-revoke-poll_buffer_revoke_fails.log):

```text
==1317349==ERROR: AddressSanitizer: heap-use-after-free on address 0x521000001500 at pc 0x59ade398288c bp 0x7ffc9658b400 sp 0x7ffc9658b3f0
WRITE of size 1 at 0x521000001500 thread T0
    #0 0x59ade398288b in peer_write_mapped_pages /tmp/winpv-harness/tests/h4a_xenvif_tx_controller_revoke.c:257
0x521000001500 is located 0 bytes inside of 4096-byte region [0x521000001500,0x521000002500)
freed by thread T0 here:
    #1 0x59ade3983e7a in __FreePage /tmp/winpv-harness/tests/h4a_xenvif_tx_controller_revoke.c:227
    #2 0x59ade3984c3d in __TransmitterPutBuffer /tmp/winpv-harness/tests/h4a_xenvif_tx_controller_revoke.c:437
    #3 0x59ade3984c3d in TransmitterRingPoll /tmp/winpv-harness/tests/build/h4a_tx_controller_revoke/before-revoke/tx_poll.inc:87
```

The same scenario with the patch, from [the log](logs/h4a_tx_controller_revoke/after-revoke-poll_buffer_revoke_fails.log):

```text
polled=1 rsp_cons=1 revoke=1 buf_put=0 frag_put=1 pkt_done=1 free_pages=0 peer_writes=1
```

## How the harness works

The driver text under test is never edited. [tests/extract.py](tests/extract.py) prints one function, struct or macro exactly as it is in a git revision. [tests/shim/](tests/shim/) defines the few Windows types and macros that this text needs, and `ASSERT` expands to nothing, as in a free build. The real Xen ring and network headers are used. [tests/prepare_headers.sh](tests/prepare_headers.sh) copies them with only three include lines removed.

Each harness mocks what the function touches: page allocation, grant revocation, caches and the NDIS side. It models a peer domain with a record for each grant: active, mapped by the peer, and its page. A revoke fails while the peer maps the page. After the function returns, the peer writes through every page it still maps. A page that the driver freed or put back in a cache is freed in the mock, so AddressSanitizer reports that write as a use after free. [tests/runner.py](tests/runner.py) builds each case for each revision with `-Wall -Wextra -Werror -fsanitize=address,undefined`, runs every scenario and compares the outcome with the table that the case expects.

## How to run

This needs git, gcc, clang, objdump and python3, network access to xenbits.xen.org, and a few minutes.

```sh
git clone --filter=blob:none --sparse https://github.com/faycalbaklouti/qubes-os-security-lab
cd qubes-os-security-lab
git sparse-checkout set proofs/xen__win-pvdrivers__xeniface-xenvif-grant-revoke-20261228
git checkout PROOF_COMMIT_SHA
cd proofs/xen__win-pvdrivers__xeniface-xenvif-grant-revoke-20261228
sh tests/setup-repos.sh
sh tests/run.sh
sh tests/check-patches.sh
```

The scripts write to `tests/build/` and `tests/logs/`. The copies in [logs/](logs/) come from one such run in `/tmp/winpv-harness`, and the paths in them show that folder. The names in the tables are these:

| Name | Code |
| --- | --- |
| `pinned-7b8732c` | xeniface of the Qubes pin |
| `upstream-e2ae4b0` | xeniface master |
| `before-revoke` | xenvif master `c042e3b` |
| `patched`, `after-revoke` | upstream plus the patch |

## Files

| File | What it is |
| --- | --- |
| [xeniface patch][patch-xeniface] | The xeniface patch, under patches/xeniface/. |
| [xenvif patch][patch-xenvif] | The xenvif patch, under patches/xenvif/. |
| [tests/setup-repos.sh](tests/setup-repos.sh) | Clones the two drivers from xenbits at the upstream commits, applies the patches and tags the result `patched`. |
| [tests/run.sh](tests/run.sh) | Runs the four cases and part A. It exits non-zero if an outcome differs from its expected table. |
| [tests/partA.sh](tests/partA.sh) | Preprocesses the pinned `ioctl_gnttab.c` in three configurations and compiles `GnttabStopSharing` from three revisions to count its indirect calls. |
| [tests/check-patches.sh](tests/check-patches.sh) | Applies each patch with `git am`, with `git am -3` and with `git apply --check` to a tree made only from `git archive` of the upstream commit. |
| [tests/prepare_headers.sh](tests/prepare_headers.sh) | Copies the Xen ring and network headers without three include lines. |
| [tests/extract.py](tests/extract.py), [tests/runner.py](tests/runner.py) | Extract driver text from a revision, and build and run a case. |
| [h1 harness](tests/h1_xeniface_stopsharing.c) | Harness for the xeniface function. |
| [h4a harness](tests/h4a_xenvif_tx_controller_revoke.c) | Harness for the xenvif transmit and controller functions. |
| [h4b harness](tests/h4b_xenvif_rx_revoke.c) | Harness for the xenvif receive functions. |
| [tests/cases/](tests/cases/) | One file per case: which text to extract, the scenarios and the expected outcomes. |
| [tests/shim/](tests/shim/) | The thin Windows shim. |
| [logs/](logs/) | The output of one run, the setup output and the patch checks. |

## What the evidence shows and does not show

| Evidence | Shows | Does not show |
| --- | --- | --- |
| Harness runs, [logs/](logs/) | The real function text of each revision misbehaves as described in a model where a peer keeps pages mapped, and each patch changes exactly that. | A booted Xen host, a real peer or backend, Windows, MSVC. |
| Part A, [logs/partA/](logs/partA/) | With `ASSERT` reduced to the analysis hint, the pinned source has no revoke call in a free build. | The shipped xeniface.sys, or the definition of the analysis hint in the Windows Driver Kit. |
| Patch checks, [logs/patch-checks.txt](logs/patch-checks.txt) | Both patches apply to a tree made only from `git archive` of the upstream commit, and the resulting trees are the tested ones. `git diff --check` is clean. | Application to another base, such as the Qubes pins. |
| Source reading | The 33 pages of each qrexec call, the call chain, and that `GnttabFreeGrant` notifies the peer before it revokes. | A qrexec call on a running Windows qube. |

What is not shown:

- A run on Windows, Xen or Qubes OS, a build with the Windows Driver Kit, MSVC warnings or code analysis.
- Whether the released Qubes drivers use the Release configuration. The builder defaults to it, and I didn't check overrides.
- How often an ordinary close fails a revoke in xeniface. The patch leaks the pages each time, and locked user pages stop Windows when the process exits.
- What the freed pages or the whole-page transmit grants of xenvif hold in practice.
- The 7 xenvif calls that the patch leaves unchanged. They run before the backend has the grant reference, but a backend that already knows a recycled reference could still map the page.
- Teardown of the xenbus cache and range set with leaked objects. A checked xenbus asserts there.
- The xenvif Qubes pin `94853a03`, and application of the patches to the Qubes pins.

The harness uses one thread, Linux x86_64 and free-build semantics. It has no IRQL, SMP, NDIS or xenbus behavior beyond the mocks, and every page is a separate 4096-byte heap block, so a read or write past it is an AddressSanitizer error. A cache that keeps a page for reuse is modelled as freeing it.

## Earlier reports and duplicate search

I searched on 28 December. Queries on GitHub:

```text
repo:QubesOS/qubes-issues xeniface
repo:QubesOS/qubes-issues GnttabStopSharing
repo:QubesOS/qubes-issues RevokeForeignAccess
repo:QubesOS/qubes-issues xenvif
repo:QubesOS/qubes-issues TransmitterAlwaysCopy
repo:QubesOS/qubes-vmm-xen-windows-pvdrivers
org:QubesOS xeniface ASSERT
org:QubesOS xenvif revoke
```

The hits are older Windows tools reports and a Linux xen-netback issue. Only [QubesOS/qubes-issues#11361](https://github.com/QubesOS/qubes-issues/issues/11361) is on topic. It is about xenbus and xenvbd, is closed, and mentions in one line that xenvif casts the result of the revoke to `VOID`. [QubesOS/qubes-issues#11420](https://github.com/QubesOS/qubes-issues/issues/11420) is the open xenvbd sector size bug and does not overlap. Pull request [#9](https://github.com/QubesOS/qubes-vmm-xen-windows-pvdrivers/pull/9) of ours in the drivers repository backported the xenbus loop fix and touches neither xeniface nor xenvif. Pull request [#10](https://github.com/QubesOS/qubes-vmm-xen-windows-pvdrivers/pull/10) by another contributor is about xenvbd. A maintainer, omeg, answered there on 21 December that all Xen PV driver issues should go upstream, which is why no PR is open for these two.

On win-pv-devel I read the thread index of every month from February to December 2026, 868 messages. I fetched the 236 messages from October to December whose subject mentions xeniface, xencontrol, xenvif, xenbus, grants, revoke, gnttab or vchan, and searched them for `GnttabStopSharing`. Six mention it:

- the October patch that fixed part A,
- the October patch that changed the error path of `GnttabPermitForeignAccess`,
- a patch that holds a process reference, and its reply,
- the November RFC, and its review.

None fixes part B. I read the cover letter and four of the revoke patches of the XenVif v2 series. I also searched its 27 messages for `TransmitterAlwaysCopy` and found no hit.

I searched the titles of the advisories on xenbits.xen.org up to XSA-553 for Windows, win-pv, xeniface, xenvif, xenbus and PV drivers. The only hit is XSA-38, about oxenstored.

## What changed from the lab copies

The patch files are byte for byte the files that were reviewed. The logs are the unedited output of one run of the scripts in [tests/](tests/) on 28 December. Their transmit and receive outcome tables are identical to those of the lab run, and the xeniface table is the same without its first-draft column. The harness sources are copies of the lab files with these changes:

- The internal tag names in the case files are now `patched`.
- The case for xeniface no longer compares an unpublished first draft of the patch.
- One comment line in `h1_xeniface_stopsharing.c` no longer starts with an internal identifier.
- Three scripts are new: [setup-repos.sh](tests/setup-repos.sh), [run.sh](tests/run.sh) and [check-patches.sh](tests/check-patches.sh).
- [partA.sh](tests/partA.sh) is the lab script with other paths and file names.

These files are unchanged: the extract, runner and header scripts, the two xenvif harness files and the three shim headers.

## Models used

<details><summary>Per-step model table</summary>

| Step | Model |
| --- | --- |
| Finding | Gemini 4 Neon found both bugs in an audit of the Qubes Windows tools and drivers, in 30 replies. The brief of that session named Gemini 4 Carbon, but every reply in its transcript came from Gemini 4 Neon. |
| Triage | Gemini 4 Neon, 22 replies. It confirmed both findings against the source, the build chain and the upstream status, and checked them against earlier reports. |
| Patches and commit messages | Claude Sonnet 5.5 wrote both patches and their commit messages, in 231 replies in the first session and 64 recorded replies in the second. Claude Sonnet 5.6, the model set for both sessions, made one reply in each, then two provider errors (HTTP 503) ended its turns. |
| Test harness, first versions | Gemini 4 Carbon wrote the first version of the transmit and controller harness and its shim, in 22 replies. Gemini 4 Neon wrote the first version of the receive harness and its shim, in 27 replies. The Claude Sonnet 5.5 session started both as background jobs. |
| Test harness, the rest | Claude Sonnet 5.5 wrote the xeniface harness, the shim header they share, the scripts that extract driver text, build and run the cases and prepare the headers, and the first Part A script. |
| Test harness, later changes | Claude Sonnet 5.5 changed both Gemini harnesses afterwards: scenarios, expected outcomes and revision names. In the second patch session it changed the xeniface harness to check that an MDL is not freed while its pages are locked. |
| Attempts that produced nothing | In the first patch session, a Claude Opus 5.6 code reviewer failed with HTTP 503 after 11 minutes. GPT 6.3 Astra, then GPT 6.2 Astra, declined two harness briefs within 40 seconds as a possible cybersecurity risk. Two further attempts failed because the categories named in them did not exist. |
| First critique of the patches | Gemini 4 Neon, run from the patch session, took 860 seconds. It said that the first versions block submission. The patches were reworked afterwards. A second critique that the session started left no result. |
| Review of the reworked patches | Gemini 4 Neon, 25 replies in its own session. It asked for changes: two blockers for the xenvif patch, and none for xeniface. |
| Review of the final trees | Gemini 4 Neon, 10 replies in its own session. It re-ran the cases and the patch application on its own and said ship for both. |
| Live run | None. |
| This page, the mails and the issue texts | Claude Sonnet 5.5 checked the facts against the sources and the archives, re-ran the staged folder from a clean copy and wrote the new text files and scripts in this folder. After the review of the text below, Claude Sonnet 5.5 revised the texts in a second round. |
| Model set for the text session | Claude Sonnet 5.6 made the first reply, then two provider errors ended its turns: HTTP 403 for an account balance on one route, and HTTP 503 on the other. |
| Review of the text | Gemini 4 Neon reviewed both mails, both issue texts and this page against the repositories, the logs, the patches and the session transcripts. It asked for changes (`REVISE`), and the texts were revised in a second round. |

</details>

[xen-support]: https://github.com/xen-project/xen/blob/staging/SUPPORT.md
[ml-assert]: https://lists.xenproject.org/archives/html/win-pv-devel/2026-10/msg00099.html
[ml-review]: https://lists.xenproject.org/archives/html/win-pv-devel/2026-11/msg00046.html
[ml-xenvif]: https://lists.xenproject.org/archives/html/win-pv-devel/2026-12/msg00046.html
[ml-xenbus-loop]: https://lists.xenproject.org/archives/html/win-pv-devel/2026-10/msg00097.html
[qi-11361]: https://github.com/QubesOS/qubes-issues/issues/11361
[xenvif-default]: https://xenbits.xen.org/gitweb/?p=pvdrivers/win/xenvif.git;a=blob;f=src/xenvif/transmitter.c;hb=c042e3b5beb149ab176bfffe785321388632540f#l4496
[patch-xeniface]: patches/xeniface/0001-xeniface-Don-t-release-granted-memory-if-a-revoke-fa.patch
[patch-xenvif]: patches/xenvif/0001-xenvif-Don-t-reuse-pages-that-the-backend-still-maps.patch

Written with AI assistance: Gemini 4 Neon found the bugs and reviewed patches and text, Carbon and Neon wrote harness code, Claude Sonnet 5.5 wrote patches and text, no check by hand.
