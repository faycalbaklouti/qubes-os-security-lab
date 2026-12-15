Context for the critics: this is a writing review, not a code or security review.

The artifact is one short comment for a public desktop bug report, QubesOS/qubes-issues#11050
(https://github.com/QubesOS/qubes-issues/issues/11050): after locking the screen, suspending or using Switch User,
the reporter sometimes has to type the passphrase twice, and the desktop flashes between the lightdm and
xfce4-screensaver lock screens. Our earlier comment there tested something else (whether the screen locks on
sleep), and a maintainer pointed that out. This comment answers him with the result of an unlock test. Nothing in
it is a security claim.

The plan for it went through round 1 (PLAN.md and its RESPONSES.md are given as context). The proof page the
comment links is the README given as context; every claim in the comment must be visible there. PROOF_URL is
a placeholder that the publisher replaces with the permalink of that page.

Please judge the comment exactly as it would be posted, in the sections the prompt asks for.
