# Planned retitle and security grounds: Whonix/Whonix-Installer#5

- **Target URL:** https://github.com/Whonix/Whonix-Installer/pull/5
- **Target ref:** `Whonix/Whonix-Installer#5`
- **Old title:** `Run VBoxManage.exe, cmd.exe and msiexec.exe only from fixed paths [bug:low]`
- **New title:** `Run VBoxManage.exe, cmd.exe and msiexec.exe only from fixed paths [sec:low]`
- **Tag change:** `[bug:low]` -> `[sec:low]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9ba29f701c28bb17036287cf097173d31aa28f1f/proofs/Whonix__Whonix-Installer__5/README.md
- **Root cause category:** `R4-stale-pre-e2e`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** Paragraph 1 ("The installer runs as Administrator, and it can run a VBoxManage.exe or cmd.exe...")

```markdown
Security grounds: an unprivileged process or download placing VBoxManage.exe or cmd.exe in Downloads gets it executed as Administrator when the user runs the signed Whonix installer from there (same-user UAC boundary only). Priority is low because planting in the installer's folder is required. Shown: on Windows 11 with official <public-ip> payloads, Downloads\VBoxManage.exe and cmd.exe ran elevated on master and were ignored here.
```

## Judge notes

Fixes Whonix/Whonix-Installer#4. 0 comments. Insert paragraph after paragraph 1.
