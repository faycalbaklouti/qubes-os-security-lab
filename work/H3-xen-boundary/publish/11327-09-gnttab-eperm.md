# Xen grant table: unhandled -EPERM stops a debug build; the "read-only guard" part is not a security issue

Status: ordinary bug, debug builds only. RFC patch prepared, not sent.

## What breaks

`check_get_page_from_gfn()` returns `-EPERM` for direct-MMIO pages since
XSA-378 (2021). `get_paged_frame()` in the grant table code does not know that
value and runs into `ASSERT_UNREACHABLE()`. An HVM guest can cause this with
`GNTTABOP_copy` on its own APIC access page (GFN 0xfee00 on Intel).

A debug build of Xen stops. A release build, which is what Qubes OS and other
distributions ship, returns `GNTST_bad_page` and is not affected.

## Why it is not a security issue

Xen does not give security support to debug builds (SUPPORT.md; AGENTS.md 5.1:
"a guest-reachable ASSERT() that only fires in a debug build" is handled as an
ordinary bug in public).

## The other half of the old patch

The published patch also refused writable grant access to `p2m_ram_ro` and
`p2m_ioreq_server` pages. With that access a guest can write to its own
read-only-typed page. Nothing outside the guest is affected, so this is not a
security issue either, and whether to refuse it is a design decision. It is
left out of the kit. The claim in advisory 00c that this breaks isolation is
not supported.

## Evidence tier: source reading and build only. Not run.

Recipe for a host with a debug build of Xen on Intel: from an HVM guest kernel,
issue `GNTTABOP_copy` with `source.domid = dest.domid = DOMID_SELF`,
`source.u.gmfn = 0xfee00`, no `GNTCOPY_*_gref` flags. Expected before the
patch: "Assertion 'unreachable' failed at common/grant_table.c". After:
status `GNTST_bad_page`.

## Fix

`kits/03-gnttab-eperm/`: one line, treat `-EPERM` like `-EINVAL`. Goes to
xen-devel only.

Staging commit `1c07278d9083` (special pages in `guest_remove_page()`) does not
touch this path.
