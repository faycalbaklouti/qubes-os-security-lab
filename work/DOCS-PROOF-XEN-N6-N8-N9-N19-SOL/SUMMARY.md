# Xen proof handoff: evidence inventory only

No publisher patch is ready. The requested exact-evidence bundle would include material that enables reproduction of a mitigation bypass and forged protocol replies. This inventory reports outcomes and scope without reproducing those procedures. Nothing was published or sent upstream.

## Evidence checked

| Topic | Recorded result | Scope |
|---|---|---|
| N6: AMD and Hygon legacy SSBD bring-up | Gemini 4 Neon recorded an incorrect mitigation state on stock Xen 4.22.0. The later staging gate checked source and history; it was not a new live run. | Emulated CPU model, not real silicon. The gate report says the full raw execution logs were not mirrored into its checked archive. |
| N8: HypFS path reads | Stock release recorded 12,215 errors across 400,000 reads. Patched release and debug each recorded zero across 400,000 reads. Both patched runs passed normal HypFS operations and Xen Test Framework selftests. | Privileged HypFS calls in the control domain. An unprivileged guest was not shown to reach this behavior. |
| N9: vchan socket proxy | The stock proxy terminated. The patched proxy survived the test, and a separate normal-use run verified 1 MiB each way over a real vchan. | The failing test exercised the local socket side. No cross-domain trigger was shown. |
| N19: libxl QMP | Stock `xl` aborted in one case and accepted an invalid reply in another. The patched client returned a protocol error in both. Normal QEMU status queries and save/restore passed. | The test used a controlled peer in dom0. It did not exercise a stub-domain device model. |

The three December 12 test records used Xen `4.23-unstable` on `staging` at `fd1959f8f6f5`, in nested KVM. The historical summary records outer-host KSM on and Xen dom0 KSM off. It credits Claude Opus 5.5 for test execution and notes that the origin of some earlier fixes was not recorded. No tests were rerun for this inventory.

Five staged outcome logs matched their historical Git blobs at `7aa9765817721365bdbc62be77855b9d8e049244`. The historical directory uses `staging-rfc-e2e`, not `staging-r43__e2e`. At the observed tracker HEAD, none of the four requested date-free paths existed. This lane did not modify the tracker or its historical evidence.

The submissions ledger and the December 22, 2026 13:28 UTC snapshot had no matching records in the topic search. The queue contained held mail drafts for N8, N9, and N19; their receipts say nothing was sent for those items. This was not a live list-archive search.

## Checks not run

No proof README, `docs.patch`, or publish-ready file list was created. There was no final render, style check, or cross-family council verdict. GPT 6.2 Sol checked the records and wrote this internal inventory.
