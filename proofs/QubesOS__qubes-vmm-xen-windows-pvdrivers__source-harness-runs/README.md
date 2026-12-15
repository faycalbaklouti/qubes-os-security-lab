# Harness runs: Windows PV drivers, `libxenvchan` and the qrexec wrapper

These runs back the non-security findings of the Windows qubes audit of 14 December 2026, plus the code path of its one security finding. No Windows driver ran here. The C runs compiled code on Linux with AddressSanitizer and UndefinedBehaviorSanitizer, in one of two tiers. The QWT-NG relay model is a Python script.

A source-bound run uses the real functions, copied from the named commit, and mocks the Windows and Xen calls around them. It runs three times: on the original code, with a prototype fix, and with the fix reverted. A model is a short program that rebuilds the logic of the code path by hand. The last column of the table shows which runs were repeated with the fix reverted.

A source-bound result shows that the code misbehaves on the given input. A model result shows only that the logic as rebuilt does. Neither shows what happens in a running Windows qube. The [audit notes page](../../docs/audits/exp-u33-2026-12-14.md) says what each finding means for users.

## Results

| Finding and code | Tier | Original code | With the prototype fix | Fix reverted |
|---|---|---|---|---|
| U33-F01, live sector-size change (security, see [the live proof](../xenproject__xenvbd__live-sector-size-memory-leak/README.md)), `xenvbd` at `df4cd2c` | source-bound | heap-buffer-overflow, an 8-byte read past the scatter-gather list | sector size stays 512, one grant | overflow again |
| U33-F02, zero queue count, `xenvbd` at `df4cd2c` | model, see below | division by zero | one queue | division by zero again |
| U33-F03, response ring loop, `xenvbd` | model | 1,000,000 loop steps, the limit of the model | 0 steps | not run |
| U33-F04, receive-path leaks and shift, `xenvif` at `c042e3b` | source-bound | 4,144 bytes leaked for a zero-length response and for an unfinished batch, and shift exponent 33 | no leak, no shift error | leaks and shift error again |
| U33-F05, controller wait, `xenvif` | model | 10,000 loop steps, the limit of the model | stops after 501 steps, 5,010 ms of simulated time | not run |
| U33-F06, permission string buffer, `xenbus` | model | write past the buffer | stops at entry 1,365 | not run |
| U33-F07a, qrexec wrapper stderr logging, `qubes-core-agent-windows` at `02d51a15` | source-bound | a 4,097-byte read from a 4,096-byte buffer | the read stops at 4,096 bytes | overflow again |
| U33-F07b, Windows vchan write loop, `qubes-vmm-xen-windows-pvdrivers` at `b3a10ee` | source-bound | 1-byte read before the buffer | clean | overflow again |

The U33-F02 run is in the source-bound log, but the division by zero happens in the `main` function of that harness (line 620), not in a copied driver function. So this page counts it as a model. For U33-F04 no stack frame names a driver function, so its tier rests on the log header. The models for U33-F03 and U33-F05 cover one loop each: the response ring loop and the controller wait. The other waits named in those findings come from reading the code only.

The models print outcomes such as `DPC_WATCHDOG_VIOLATION` and "at DISPATCH_LEVEL holding spinlock". Those are labels written into the models, not observations from Windows.

U33-F09, the `xennet` 802.1Q information, has no run. The model for U33-F06 fills its 4,096-byte buffer with 1,365 entries and writes past it with the next one. But `xeniface` refuses more than 255 permissions, which is why that claim was refuted for userspace.

## Logs

- The [`xenvbd` log](logs/source-bound-xenvbd-3-arms.log) holds U33-F01 and U33-F02. Their runs are marked `mode=sector` and `mode=numqueues`.
- The [`xenvif` and `libxenvchan` log](logs/source-bound-xenvif-and-libxenvchan-3-arms.log) holds U33-F07b first, then the three U33-F04 cases.
- The [qrexec wrapper log](logs/source-bound-qrexec-wrapper-3-arms.log) holds U33-F07a.
- The [model log](logs/models.log) holds every model under its own heading. U33-F02 is the first H2 heading, U33-F03 the second, U33-F05 is the H3 controller spin, and U33-F06 is H4. The file also holds model versions of the source-bound cases: H1 for U33-F01, the first three H3 cases for U33-F04, and the two H5 cases for U33-F07a and U33-F07b. Last, it holds models for an already known `xenvif` issue and for the QWT-NG relay, which the [live relay proof](../arkenoi__qubes-win-idd-driver__updates-relay-and-staging/README.md) replaces.

## How to reproduce

[`run_all.sh`](run_all.sh) writes every model to `/work/harness`, compiles the C models with both sanitizers, and runs them all. Run it where `/work` can be created, or replace that path throughout the script. It gives the H5 wrapper model a 65,536-byte buffer, while the run in `models.log` used 4,096 bytes, so that case prints the larger size. The source-bound runner was never saved as a file, so the three source-bound logs can't be regenerated from this folder. Their headers name the commit that each run copied its functions from.

## Setup and limits

The runs used GCC with `-fsanitize=address,undefined` on an Ubuntu build host. KSM state there wasn't recorded, and it doesn't matter for these runs, which measure no timing or memory accounting. Paths in the logs are shortened to `/work`. This folder doesn't include the prototype patches to the real driver sources, because they need a rewrite and review before anyone should apply them. Each model carries its own fixed branch in `run_all.sh`.

Models used: finding, harness runs and prototype fixes by Gemini 4 Carbon and Gemini 4 Neon, verification by Claude Opus 5.5 and Gemini 4 Neon, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Carbon, Gemini 4 Neon and Claude Fable 5.2, text by Claude Opus 5.5.
