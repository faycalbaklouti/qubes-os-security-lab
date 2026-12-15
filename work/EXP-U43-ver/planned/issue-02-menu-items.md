Title: services: unsanitized menu-items overwrites dom0 PNG files [sec:low]

Setting a managed qube's menu list to a path from the hub or a project lead causes dom0 to overwrite existing user-writable PNG files in place. The overwritten image is replaced by a version tinted in the AI qube's label color, including other qubes' menu icons.

Security grounds: a compromised hub (`mcp-control`) or project lead (`ai-<label>-lead`) controlling `qmcp.SetFeatureAIManaged` can overwrite existing dom0-user-writable PNGs under `/home/user/` and `~/.local/share/qubes-appmenus/` across the untrusted-AI to dom0 user filesystem boundary on any default `qubes-mcp` 1.2.0 install on shipped Qubes OS 4.3.2 (`qubes-desktop-linux-common-4.3.1-1`). Shown: on Qubes OS 4.3.2 (`qubes-mcp` 1.2.0, `9bf3b7d`), the hub overwrote `/home/user/victim.png` via an absolute path and a project lead overwrote an outside qube's `apps.icons` PNG via `../../` traversal. Impact is limited to overwriting existing PNGs with label-tinted copies (no arbitrary non-PNG bytes or code execution).

`dom0/qmcp/services.py` (`svc_set_feature`) accepts arbitrary strings up to 4096 bytes for `menu-items` and `default-menu-items`. In shipped `qubes-desktop-linux-common` 4.3.1, `qvm-appmenus --update --force` passes each space-separated token straight to `os.path.join()` without rejecting `/` or `..` (`QubesOS/qubes-issues#11324`, open PR `QubesOS/qubes-desktop-linux-common#84`).

```
# Hub -> red ai-hub-w1:   menu-items="/home/user/victim.desktop"
# /home/user/victim.png:  px(0,0) (0, 255, 0, 255) -> (255, 0, 0, 255)
# Lead -> red ai-alpha-w1: menu-items="../../vault-test/apps.icons/vault-icon.desktop"
# .../vault-test/apps.icons/vault-icon.png: (0, 255, 0, 255) -> (255, 0, 0, 255)
```

Restricting `menu-items` and `default-menu-items` in `svc_set_feature()` to `""` or ASCII-space-separated `.desktop` basenames matching `\A[A-Za-z0-9_][A-Za-z0-9_.+@:-]{0,250}\.desktop\Z` with no control characters and no `..` stops both paths while keeping valid entries working.

Verified live on Qubes OS 4.3.2 before, with that check (both paths refused `rc=1`, PNGs unchanged, `org.xfce.terminal.desktop` succeeds `rc=0`), and after reverting ([full proof](PROOF_URL)).

<details>
<summary>Observed trace on unmodified qubes-mcp 1.2.0 (Qubes OS 4.3.2)</summary>

```text
--- F2a: Hub menu-items absolute path dom0 PNG overwrite ---
BEFORE /home/user/victim.png: sha256=7a2e58c73f3834ab24270d403bfe62d65c0b82a60236cb0e9a6b1869a28a805d size=79 px00=(0, 255, 0, 255)
SetFeatureAIManaged (hub): rc=0 out={"ok": true, "feature": "menu-items", "value": "/home/user/victim.desktop"}
AFTER  /home/user/victim.png: sha256=0a4a9cfde0c5dfe2b53e16aede061fc8e441d88f1b80575aa1a112d737b88d19 size=86 px00=(255, 0, 0, 255) changed=True

--- F2b: Project lead menu-items relative traversal overwrites outside qube icon ---
BEFORE /home/user/.local/share/qubes-appmenus/vault-test/apps.icons/vault-icon.png: sha256=7a2e58c73f3834ab24270d403bfe62d65c0b82a60236cb0e9a6b1869a28a805d size=79 px00=(0, 255, 0, 255)
SetFeatureAIManaged (lead): rc=0 out={"ok": true, "feature": "menu-items", "value": "../../vault-test/apps.icons/vault-icon.desktop"}
AFTER  /home/user/.local/share/qubes-appmenus/vault-test/apps.icons/vault-icon.png: sha256=0a4a9cfde0c5dfe2b53e16aede061fc8e441d88f1b80575aa1a112d737b88d19 size=86 px00=(255, 0, 0, 255) changed=True
```

</details>

Written with AI assistance.
