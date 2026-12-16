BLOCKING: none

NON-BLOCKING:
- Smallest fix | Extend the existing `fbCreatePixmap()` fallback to non-backing pixmaps. The diff does only that.
- State ownership | `qubes_create_pixmap()` owns the allocation decision at `xf86-video-dummy/src/dummy_driver.c:911-913`. This is the only changed decision point. No duplicate filtering or scheduling.
- Existing helpers | Searched for `CREATE_PIXMAP_USAGE_`, `fbCreatePixmap`, `GetWindowPixmap`, pixmap private storage and test fixtures. The patch reuses the existing framebuffer allocator and Xorg backing-pixmap constant. `xf86-input-mfndev/src/qubes.c:621-626` consumes the window pixmap's grant references.
- Deletions and tests | Delete nothing. The comment explains why the allocation hint matters. No tests or fixtures are added. The supplied live repaint and window checks exercise observable behaviour; the separate stub harness is outside the shipping tree.
- Scope | The additional `||` condition changes allocation for non-backing pixmaps only. Empty pixmaps retain their existing fallback. Grant lifetime, window export, defaults, public interfaces and existing tests are unchanged. Reviewed tree `b69eff53fb9752158ed0819590fcd364be78fa32`.

CHOICE: n/a

VERDICT: ship
