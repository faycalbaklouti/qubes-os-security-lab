Title: services: unsanitized menu-items lets hub or lead overwrite dom0 PNGs via qvm-appmenus [sec:low]

`qmcp.SetFeatureAIManaged` lets the hub and any project lead write arbitrary strings (up to 4096 bytes) into `menu-items` and `default-menu-items`. On Qubes OS 4.3.2 (`qubes-desktop-linux-common` 4.3.1), setting `menu-items` triggers `qubes.UpdateAppMenusFor` -> `qvm-appmenus --update --force`, whose `appicons_create()` joins each space-separated token into icon source and destination paths without rejecting `/` or `..`. An AI principal can pass `/home/user/target.desktop` or `../../<other-vm>/apps.icons/<icon>.desktop` and cause dom0 to overwrite that PNG in place with a copy tinted in the AI qube's label color.

Security grounds: the attacker is a compromised hub (`mcp-control`) or any compromised project lead (`ai-<label>-lead`). The boundary crossed is untrusted AI principal -> dom0 user filesystem integrity (and other qubes' dom0 menu icons) on a default `qubes-mcp` 1.2.0 install running on shipped Qubes OS 4.3.2. On stock Qubes only dom0 writes `menu-items` (the upstream appmenus issue is `QubesOS/qubes-issues#11324`), whereas `qubes-mcp` exposes it directly to AI principals. Impact is bounded to overwriting existing dom0-user-writable PNGs with color-tinted versions (no arbitrary non-PNG bytes or code execution).

Reproduced live on Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1`, `qubes-desktop-linux-common-4.3.1-1`, Xen 4.19.6, KSM off) with `qubes-mcp` 1.2.0 (`9bf3b7d`):

```
# Before (dom0): green 16x16 PNG owned by user:user
/home/user/victim.png: sha256=02face63... px(0,0)=(0, 255, 0, 255)

# From the hub, targeting red-labeled managed qube ai-hub-w1:
qrexec-client-vm @adminvm qmcp.SetFeatureAIManaged \
  <<< '{"name":"ai-hub-w1","feature":"menu-items","value":"/home/user/victim.desktop"}'
# -> {"ok": true, "feature": "menu-items", "value": "/home/user/victim.desktop"}

# After qvm-appmenus --update --force runs in dom0:
/home/user/victim.png: sha256=0a4a9cfd... px(0,0)=(255, 0, 0, 255)  (overwritten in place)
```

Fix direction: validate `menu-items` and `default-menu-items` in `dom0/qmcp/services.py` (`svc_set_feature`) to accept only an empty string or ASCII-space-separated `.desktop` basenames (`\A[A-Za-z0-9_][A-Za-z0-9_.+@:-]{0,250}\.desktop\Z`) with no control characters and no `..`.

Tested live across all three arms on Qubes OS 4.3.2 (KSM off): before (`9bf3b7d`) the PNG is overwritten in place; after the patch the path value is refused and the PNG is unchanged while `org.xfce.terminal.desktop` still succeeds; reverted (`9bf3b7d`) the PNG is overwritten again. I have a minimal patch (including updating three `"1"`/`"7"` dummy fixture values in `tests/test_dom0.py`) ready if you'd like a PR.

Written with AI assistance.
