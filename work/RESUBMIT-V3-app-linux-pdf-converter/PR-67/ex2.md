tests: cancel conversion later

If it gets cancelled before conversion actually starts (while DispVM is
still starting), it will not be cleaned up immediately, but after qrexec
connection timeout (120s). Extending the cleanup timeout to cover this
case too might be possible, but it risks not catching an actual missing
cleanup (if conversion simply finishes within 120s). Theoretically, it
should still work fine (some random test says conversion of 500 pages
takes over 3 minutes), but I'd rather have false failures than false
sucesses.
Cancel conversion after 40s, at which point DispVM is hopefully started
already, yet it's still far from normal conversion time.

QubesOS/qubes-issues#10274
