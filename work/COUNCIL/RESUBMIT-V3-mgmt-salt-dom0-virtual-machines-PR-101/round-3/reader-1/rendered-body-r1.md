The sys-gui-vnc and sys-gui-gpu pillars copy the password field of the first user in the qubes group from /etc/shadow into YAML without quotes. If that password is locked ("!!" or "!$6$...") or the field is "*", YAML reads it as a tag or an alias and the pillar fails to render. With either pillar enabled, even unrelated Salt states in dom0 fail to apply.

Single-quote the value in both files.  Neither crypt hashes nor lock markers contain single quotes.

[collapsed: Testing and verification]

[collapsed: Before: stock 4.3.19, password field !!]

[collapsed: After: this branch, password field !!]

Fixes QubesOS/qubes-issues#11389

Written with AI assistance: AI models found the bug, wrote the patch and this text, and built and tested the packages in dom0 of a Qubes OS 4.3.2 test install, with nothing checked by hand.
