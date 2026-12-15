# QubesOS/qubes-issues#11351

qubes-guid: a qube can cover its own title bar and frame borders (override-redirect window inside a WM frame) [sec:high]

Decision: changed (security grounds added to the first lines).

Inserted text:

The title bar and coloured frame are drawn in dom0 so that the user can tell which qube a window belongs to, and a qube shouldn't be able to draw over them. With them covered, a compromised qube could paint a title bar naming another qube in their place. The runs below show the covering itself, not a painted fake, in 5 of 5 tries on a 4.3.2 dom0; `qubes-guid` was started by hand, not through a full attack.
