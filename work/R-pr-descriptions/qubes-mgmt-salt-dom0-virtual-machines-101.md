The `sys-gui-gpu` and `sys-gui-vnc` Salt formulas emit `dom0`'s user password hash unquoted into YAML (breaking pillar parsing on a locked `!!` account) and fall back to password `123456` when `dom0` `user` has no hash.

Quote the hash in YAML and lock the account (`!`) when unset.

Trade-off: when dom0 `user` has no password, `user` in the GUI qube gets a locked password until a dom0 password is set and the state is re-applied. Neither formula sets up autologin, so this blocks every password login there: the LightDM greeter on `sys-gui-gpu`'s own display, the VNC login on `sys-gui-vnc`, and screen unlock in both.

Tested with PyYAML rendering, and with Salt 3007.15 in a Qubes 4.3.2 dom0, across normal (`$y$`, `$6$`), locked (`!!`, `!<hash>`), `*` and empty hashes: `main` fails to render the locked and `*` cases, this branch renders all of them as strings. Not applied, and not run on a live `sys-gui` qube.

Fixes QubesOS/qubes-issues#11389

Written with AI assistance.
