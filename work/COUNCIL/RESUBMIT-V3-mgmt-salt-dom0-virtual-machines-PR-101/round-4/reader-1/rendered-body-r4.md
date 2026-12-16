The sys-gui-vnc and sys-gui-gpu pillars copy the first qubes group member's /etc/shadow password field into YAML unquoted. If that password is locked ("!!" or "!$6$...") or the field is "*", YAML reads it as a tag or an alias and the pillar fails to render. With either pillar enabled, even unrelated Salt states in dom0 fail to apply.

Use single quotes in both files because neither crypt hashes nor lock markers contain them.

[collapsed: Testing and verification]

[collapsed: Before: stock 4.3.19, password field !!]

[collapsed: After: this branch, password field !!]

Fixes QubesOS/qubes-issues#11389

Written with AI assistance: AI models found the bug, wrote the patch and this text, and tested the packages in dom0 of a Qubes OS 4.3.2 test install, with nothing checked by hand.
