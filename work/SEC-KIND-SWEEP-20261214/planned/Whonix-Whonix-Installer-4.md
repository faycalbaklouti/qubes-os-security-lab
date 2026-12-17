# Planned retitle and security grounds: Whonix/Whonix-Installer#4

- **Target URL:** https://github.com/Whonix/Whonix-Installer/issues/4
- **Target ref:** `Whonix/Whonix-Installer#4`
- **Old title:** `Elevated installer runs VBoxManage.exe or cmd.exe from the folder it is started in [bug:low]`
- **New title:** `Elevated installer runs VBoxManage.exe or cmd.exe from the folder it is started in [sec:low]`
- **Tag change:** `[bug:low]` -> `[sec:low]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9ba29f701c28bb17036287cf097173d31aa28f1f/proofs/Whonix__Whonix-Installer__5/README.md
- **Root cause category:** `R4-stale-pre-e2e`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** Paragraph 1 ("The Windows installer runs as Administrator and can run a VBoxManage.exe or cmd.exe...")

```markdown
Security grounds: an unprivileged process or download that places VBoxManage.exe or cmd.exe in Downloads gets it executed as Administrator when the user runs the elevated Whonix installer from there (same-user UAC boundary only, not cross-user). Priority is low because planting in the installer's folder is required. Shown: on Windows 11 with official <public-ip> payloads, Downloads\VBoxManage.exe and Downloads\cmd.exe ran elevated.
```

## Judge notes

0 comments. Retracted cross-user `where /r C:\` note stays untouched; insert paragraph right after paragraph 1.
