# Shape round context, QubesOS/qubes-video-companion#49

Final tree: 7d9f2b5ade4b8a0585ba6b6c333d21d9b583f9be (head a281b9ff on main b9a06e94). Commits: 49535aa0 fix (core3ext/qvc/__init__.py, +8 -20), a281b9ff test (tests/qvctests/integ.py, +20).
Written by Claude Opus 5.5 in this lane. Round 1 (plan) and round 2 (patch, clean) by GPT 6.3 Astra.

Live run on Qubes OS 4.3.2 (dom0 package built from main+test commit, then from this branch; each case written alone in a throwaway backend qube; qvm-device webcam list and admin.vm.device.webcam.Available read after each):
- stock: no parent and a present usb:2-1 parent list (the parent shows "Logitech, Inc. Webcam C270"); webcam:dev-video0 fails with 46 RecursionError tracebacks, "nocolon" with ValueError, usb:<60 digits> with qubesdb.Error, mixed formats (640x480x30, \377\376640x480x30, 320x240x15) with UnicodeDecodeError; each "Failed to list 'webcam' devices".
- branch: all six cases list with 0 tracebacks; the usb:2-1 control still shows the parent's details; the three bad parents give plain "Camera"; the formats answer is exactly '640x480x30 320x240x15', with one "Invalid format" warning per listing call.
- Integration tests test_021/test_022/test_023 are running on the branch; results come with the record.

Five questions (removal only): (1) smallest change for the symptom; (2) owner of the state and every place that computes the same thing; (3) existing helpers searched (attachment/connected_to_re, format_re, _sanitize, usb-proxy usb_device_re); (4) hunks, branches, tests to delete; (5) changes beyond the bug.
