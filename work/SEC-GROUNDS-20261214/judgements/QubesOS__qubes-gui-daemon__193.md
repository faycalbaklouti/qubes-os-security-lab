# QubesOS/qubes-gui-daemon#193

gui-daemon: keep WM-managed windows non-override-redirect [sec:high]

Decision: changed (security grounds added to the first lines).

Inserted text:

The title bar and colored borders are drawn in dom0 so the user can tell which qube a window belongs to, and a qube shouldn't be able to draw over them; with them covered, a compromised qube could paint a title bar naming another qube in their place. In the test below on a bare-metal 4.3.2 dom0, the framed window turned override-redirect in 5 of 5 tries with `main` and in none with this branch.
