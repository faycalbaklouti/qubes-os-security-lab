# Tracker notes from the #11 rework (not for a PR)

Two small bugs in arkenoi/qubes-win-idd-driver, seen while reworking PR #11. Neither is a security issue, and both
are outside the lines #11 needs, so they stay here (user, 14 Dec: non-security findings go to the tracker).

## 1. dom0/12 runs words from its own comments when it is installed

`dom0/12-install-policy-tagged.sh` writes the policy with an unquoted heredoc (`cat > "$POLICY" <<EOF`), so `$DEV`
expands. Some comments in it quote commands in backticks: `` `qvm-sync-appmenus` ``, `` `qrexec-client-vm <vm>
qubes.GetAppmenus` `` and `` `qvm-run -q -a ...` ``. Bash runs each backtick span as a command substitution in dom0,
as root, when the script runs.

How to see it: `sudo ./dom0/12-install-policy-tagged.sh <dev-qube>` prints, on `main` 8f8725a5 and with #11 alike:

```
12-install-policy-tagged.sh: line 20: -q: command not found
qvm-sync-appmenus: error: refusing to run as root; add --force-root to override
12-install-policy-tagged.sh: line 20: vm: No such file or directory
12-install-policy-tagged.sh: line 20: anaconda-ks.cfg: command not found
```

The policy file is still written correctly, because each substitution's output is empty. `vm: No such file or
directory` comes from `<vm>` being read as an input redirection, and the glob `*` in one comment expands in the
current directory (`anaconda-ks.cfg` in root's home). Seen in every arm of the #11 runs (proof folder
`arkenoi__qubes-win-idd-driver__11-r2`, `run.log`). The other comments in the same heredoc already escape their
backticks (`` \`qvm-console <vm>\` ``), so the fix is the same escape on these three lines. It was not changed in #11.

## 2. dom0/15's no-match message can blame the wrong cause

In `local.WinWindowShot`, `i` counts successful captures, and `capture()` skips a window whose rectangle can't be
read or moved during the grab. When every matching window is skipped, the service still says "none had
_QUBES_VMNAME=<vm>". The same claim is on `main` ("none had _QUBES_VMNAME=$VM and none untitled-owner window
mentioned ..."). #11 only removes the second half, about the title fallback. Not reproduced live; found in the shape
review of #11 (GPT 6.3 Astra, round 3).
