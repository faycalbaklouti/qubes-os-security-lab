The `sys-gui-gpu` and `sys-gui-vnc` Salt formulas emit `dom0`'s user password hash unquoted into YAML (breaking pillar parsing on a locked `!!` account) and fall back to password `123456` when `dom0` `user` has no hash.

Quote the hash in YAML and lock the account (`!`) when unset. Note: locking means VNC login and screen unlock need a password set first.

Tested with PyYAML rendering across normal, locked (`!!`), and empty-hash inputs. Not run on a live `sys-gui` VNC session.

Fixes QubesOS/qubes-issues#11389

Written with AI assistance.
