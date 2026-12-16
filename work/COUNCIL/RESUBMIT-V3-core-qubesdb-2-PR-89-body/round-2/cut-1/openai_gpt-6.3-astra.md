REPLACE "This affects any write in either the qube's dom0 daemon or its own daemon." WITH "This affects any write in the qube's daemon or its counterpart in dom0." because the shorter wording distinguishes the two daemons more clearly.
DELETE ", too late to prevent the crash" because the preceding clause already places the check after the copy.
REPLACE "Moving the copy after the check lets the daemon report the failure and exit as intended." WITH "Copying after the check lets the daemon report the failure and exit as intended." because the title already describes the move.
REPLACE "I know of no such failure in practice, so this only changes how the daemon fails." WITH "I know of no such failure in practice. Only the failure mode changes." because the two claims are independent.
REPLACE "Normal use behaved the same on all three builds:" WITH "All three builds behaved alike in normal use:" because the shorter introduction preserves the scope of the regression checks.
