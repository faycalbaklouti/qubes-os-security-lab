BLOCKING: none

NON-BLOCKING:
- Smallest fix | Add `backup-restore-` to `PROTECTED_TAG_PREFIXES`. The production diff does only that; the remaining lines accommodate Black's 80-column limit.
- Ownership | `AdminExtension.on_tag_set_or_remove()` at `qubes/ext/admin.py:119-129` owns the permission decision. The tuple at lines 53-59 is the only changed input. The single prefix check at line 122 serves both operations. No duplicate filter or scheduling logic.
- Reuse | Searched for `PROTECTED_TAG_PREFIXES`, `on_tag_set_or_remove`, the tag API methods, restore tags and permission tests. Both API methods already check permission before mutation (`qubes/api/admin.py:837,853`). The new test uses `TC_50_Admin.setUp()` and follows the [merged precedent](https://github.com/QubesOS/qubes-core-admin/pull/904) at `qubes/tests/ext_admin.py:71-86`.
- Deletions | None. Keep `qubes/tests/ext_admin.py:88-97`. It checks refusal for a non-admin caller and continued access for dom0. The recorded test fails on the base, passes on the reviewed tree and fails after reverting the fix. It tests permission behavior, although direct calls do not verify event registration.
- Public behavior | Every non-dom0 caller loses Set and Remove for the entire prefix, including locally permitted calls. The recorded paranoid restore with a protected tag exits 1 and leaves a partially restored qube without that tag. An ordinary restore succeeds. Keep the commit's limitation and bare issue reference. No operators, defaults or existing tests change.
- Reviewed tree | `a9842ffcd18a276c3b8606cc6e85fb6a8835e157`. This verdict applies to that tree alone. The documented interaction with [#1010](https://github.com/QubesOS/qubes-core-admin/pull/1010) remains a merge constraint.

CHOICE: n/a

VERDICT: ship
