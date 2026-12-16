BLOCKING:
- `qubes/tests/ext_admin.py:88-97` | The new test repeats the `AdminVM` mock, both events and both permission checks in [the existing test at lines 71-82](https://github.com/QubesOS/qubes-core-admin/blob/54618967645f712a6cab3f412b29584d8a2a75d1/qubes/tests/ext_admin.py#L71-L82). Only the tag differs. | Keep `backup-restore-mgmt` as another entry in the existing tag tuple and delete the separate test. Both permission outcomes remain covered.

NON-BLOCKING:
- Adding `backup-restore-` to `PROTECTED_TAG_PREFIXES` is the smallest production fix. The production diff does only that. | Keep `qubes/ext/admin.py:53-59`.
- `AdminExtension.on_tag_set_or_remove()` owns the permission decision at `qubes/ext/admin.py:115-129`. I searched for `PROTECTED_TAG_PREFIXES`, `on_tag_set_or_remove`, and the restore tags. The prefix check at line 122 is the sole reader. | Keep the existing handler. No second filter or scheduling path was added.
- The regression case tests actual permission outcomes, but the handler ignores `event`. Calling it twice does not verify event registration. | Keep both events in the existing fixture. No guard-only test needs to remain separately.
- The restriction covers every `backup-restore-*` tag and both operations for every non-dom0 caller. The current client stops a paranoid restore when it encounters such a tag. No operators, defaults or existing assertions changed. | Retain the stated client limitation. The internal tag addition at `qubes/ext/admin.py:233-240` remains unchanged.

CHOICE: n/a
VERDICT: shrink
