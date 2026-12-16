BLOCKING: none

NON-BLOCKING:
- Smallest fix | Adding `backup-restore-` to `PROTECTED_TAG_PREFIXES` is sufficient, and the diff does only that plus one regression case.
- State ownership | `AdminExtension.on_tag_set_or_remove` owns the permission decision at `qubes/ext/admin.py:115-129`. The new prefix at `qubes/ext/admin.py:58` feeds its existing check at line 122. No second filter or scheduling path exists.
- Reuse | I searched for `PROTECTED_TAG_PREFIXES`, both tag permission events and the existing tag permission tests. `TC_50_Admin.test_001_derived_tags_permission` already covers both callers and operations, following the [merged test pattern](https://github.com/QubesOS/qubes-core-admin/blob/54618967645f712a6cab3f412b29584d8a2a75d1/qubes/tests/ext_admin.py#L71-L86).
- Deletions | None. `qubes/tests/ext_admin.py:77` adds one input. Lines 79-87 check refusal for an ordinary qube and acceptance for dom0 for both operations. No new test merely exercises a guard.
- Scope | The restriction covers every `backup-restore-` tag, including custom tags, even when policy permits changes. A paranoid restore carrying such a tag stops at the refused request. The commit states this consequence. No operators, defaults or existing assertions change.

CHOICE: n/a

VERDICT: ship
