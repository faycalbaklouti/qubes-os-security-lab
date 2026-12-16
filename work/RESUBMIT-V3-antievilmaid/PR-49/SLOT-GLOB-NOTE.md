# qubes-antievilmaid: every new AEM media gets freshness slot 0 (tracker note, not submitted)

What breaks: a user who sets up a second AEM device gets the same freshness token slot (0) as the first. Sealing for one
device then replaces the freshness hash the other one needs, so the other device fails with "Freshness token invalid!"
on its next AEM boot.

How to see it: on stock anti-evil-maid-4.2.1, `anti-evil-maid-install -F /dev/sdX1` and then
`anti-evil-maid-install -F -s .b /dev/sdY1` both log "Assigned slot 0 to this AEM media"; both
/var/lib/anti-evil-maid/aem*/tpm-freshness-slot files contain 0. Observed on 12 Dec in the Fedora 41 / swtpm test VM
(tracker proofs/QubesOS__qubes-antievilmaid__49/stock/install.log, "Assigned slot 0" twice).

Cause: assignslottosuffix() in sbin/anti-evil-maid-lib builds the glob into a variable and then runs
`cat "$_slotfilesglob"`; the quotes stop the glob from expanding, cat fails, `|| true` hides it, and every slot looks free.

Fix (was part of PR #49 head bb057f9 until 16 Dec; removed there because it is a separate problem):

    -    _slotfilesglob=$(suffixtoslotfile '*')
    ...
    -            cat "$_slotfilesglob" 2>/dev/null || true
    +            cat "$AEM_DIR/$LABEL_PREFIX"*/tpm-freshness-slot 2>/dev/null || true

Test result with that fix (12 Dec, same VM): the second device got slot 1 (proofs/QubesOS__qubes-antievilmaid__49/pr/install.log).
Status: non-security, found by code analysis; non-security submissions are on hold (14 Dec), so this stays in the tracker.
