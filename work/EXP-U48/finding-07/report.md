# finding-07 (functional, minor): after "Investigate -> Update checksums now" succeeds, the old mismatch dialog comes back

Status: tracker note, low, non-security.

`verify_global_hashes()` (`initrd/etc/gui_functions.sh`) loops on its "Boot Hash Mismatch" menu. For `i)` it calls
`investigate_integrity_discrepancies` and ignores the result. When the user picks "Update checksums now" inside the
investigation and signing succeeds, `investigate_integrity_discrepancies` returns 0, but the loop shows the same
menu again with the stale list (`menu_text` is never rebuilt). Live: serial shows `kexec.sig` written and verified at
322.6 s, and the dialog with the old seven files is drawn at 322.74 s (screenshot `resign-after-pin`). The user has
to pick "Return to main menu" although `/boot` is already signed. Fix: in the `i)` branch,
`investigate_integrity_discrepancies && return 0`, mirroring the `u)` branch.
