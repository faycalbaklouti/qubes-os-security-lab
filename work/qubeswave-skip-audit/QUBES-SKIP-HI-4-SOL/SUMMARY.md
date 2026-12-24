# Partial review of rows 55–72

Two standalone correctness findings were confirmed in both source trees and checked with synthetic values. The other 16 rows were not assessed. Neither finding was assigned a live-test priority.

| Scope | Needs live | Confirmed source | Code note | Duplicate | Refuted | Not assessed |
|---|---:|---:|---:|---:|---:|---:|
| Rows 55–72 | 0 | 2 | 0 | 0 | 0 | 16 |

No exact match for either finding was identified in `live-qubes-queue.tsv`, `docs/submissions.md`, or `history.tsv`. The qmemman PR `QubesOS/qubes-core-admin#1006` concerns when to rebalance, not how the low-memory branch accounts for donor memory.

## Row 61: Low-memory balancing subtracts memory made available by donors

`Q43-D-0062-02` · `confirmed-source` · `qubes-core-admin/qubes/qmemman/algo.py:202` (r43), `:204` (r44)

The low-memory branch computes donor availability as actual memory minus preferred memory. It subtracts that positive amount from the budget it later distributes. A negative budget makes the function return donor requests without any acceptor requests. Both trees returned only the donor request for the same synthetic two-domain state.

This confirms an accounting defect in host-side memory balancing. The check did not assess stuck-donor detection or exercise VM behavior.

## Row 72: Property validation accepts text that XML cannot store

`Q44-S-0018-01` · `confirmed-source` · `qubes-core-admin/qubes/__init__.py:409–414` (r44), `:438–443` (r43)

The string validator uses `string.printable`, which includes whitespace that XML 1.0 cannot represent. The property serializer assigns the saved string directly to the XML element. In both trees, ordinary text with a tab and newline round-tripped, while two invalid whitespace cases passed validation but raised `ValueError` on XML text assignment.

This confirms a validation mismatch at the configuration serialization boundary. The check did not exercise a full `qubes.xml` save or establish persistence or cross-VM reachability.
