BLOCKING: none

NON-BLOCKING:
- Smallest fix | Validate the USB parent before lookup and let the existing format check reject non-ASCII entries. The diff does only that and removes the unused sanitizer.
- State ownership | `core3ext/qvc/__init__.py:22,84-100` validates and resolves the parent once per lookup. `parent_device` caches the result at lines 109-115. `formats` filters and caches the advertised formats at lines 148-163 using `format_re` at line 21. No duplicate filtering or scheduling was added.
- Existing helpers | I checked `_sanitize`, `attachment`, `connected_to_re`, `format_re`, and USB proxy's `usb_device_re`. The sanitizer had one caller. The USB regex accepts underscore-separated QubesDB identifiers without length bounds, whereas [the udev handler](https://github.com/QubesOS/qubes-video-companion/blob/b9a06e94a758964304aa1cdee7e821c888cecc3b/scripts/udev-handler#L29-L38) publishes dotted USB port names.
- Deletions | None. `tests/qvctests/integ.py:299-317` reuses the existing source qube fixture and checks actual descriptions and retained formats. No assertion merely exercises a guard. The integration results were pending in the supplied record.
- Behavior beyond the bug | Parent lookup now accepts only bounded USB paths, excluding previously accepted arbitrary device classes and sanitized identifiers. The supplied live results confirm that a valid USB parent retains its description. Format syntax, attachment and assignment checks, defaults, and existing tests are unchanged.
- Reviewed tree | `7d9f2b5ade4b8a0585ba6b6c333d21d9b583f9be`. The shape checker reported zero failures and zero warnings. `git diff --check` passed.

CHOICE: n/a

VERDICT: ship
