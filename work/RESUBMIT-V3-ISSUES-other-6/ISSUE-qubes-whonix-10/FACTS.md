# FACTS: Whonix/qubes-whonix#10 (bug:low)

- What the user sees: at boot, `qubes-whonix-postinit.service` runs `/usr/lib/qubes-whonix/replace-ips` as root to replace old IP addresses in config files, including `/home/user/.xchat2/xchat.conf` and `/home/user/.config/hexchat/hexchat.conf`. If `user` has made one of these a symlink, root follows it and replaces the IP in the target file, even a root-owned `0600` file. If one of them is a FIFO, `replace-ips` blocks on it and the service stays in `activating (start)`.
- Who hits it and when: Whonix-Workstation qubes, at boot when the qube's IP has changed, if one of those two paths is a symlink or a FIFO. Seen on a `whonix-workstation-18` clone (Debian 13.5) on Qubes OS 4.3.2 with `qubes-whonix` `1:25.9-1` built from `f4176a73`.
- Limit of what was shown: the live run changed only the IPv4 address in a root-owned file that already held the Whonix address; do not claim more. A separate container test of the same script (not a Whonix qube) also truncated a non-UTF-8 file reached through such a symlink to 0 bytes: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/Whonix__qubes-whonix__issue-10/qubes-whonix-edges-prefix.txt (line "FAIL: non-utf8-root-file-not-truncated-or-changed: len=0").
- Kind: bug:low; no security-grounds paragraph and no categorical "no security impact" sentence.
- Steps a maintainer can paste (as in the proof README, qube name generic):
  1. In the Whonix-Workstation qube: `sudo sh -c 'printf "root-header\ndefault_ws = 10.152.152.11\n" > /rw/root-test.conf && chmod 600 /rw/root-test.conf'`
  2. As `user` in the same qube: `mkdir -p ~/.xchat2 ~/.config/hexchat; ln -sf /rw/root-test.conf ~/.xchat2/xchat.conf; mkfifo ~/.config/hexchat/hexchat.conf`
  3. In dom0: `qvm-shutdown --wait <ws>; qvm-prefs <ws> ip 10.137.0.231; qvm-start <ws>`
  4. In the qube: `systemctl status qubes-whonix-postinit; sudo cat /rw/root-test.conf`
- Expected: `replace-ips` leaves the symlink and the FIFO alone, the root-owned file keeps `default_ws = 10.152.152.11`, and the service finishes.
- Actual (observed on base `f4176a73`): the root-owned file reads `default_ws = 10.137.0.231`; the service shows `ActiveState=activating`, `SubState=start`, and `replace-ips` is still running.
- Decisive lines of the observed trace (base run, verbatim from logs/before-base.log of the proof; the line naming the lab's file path is left out):
  ```
  ActiveState=activating
  SubState=start
      981       00:19 /usr/bin/python3 -Bsu /usr/lib/qubes-whonix/replace-ips
  INFO: Whonix-Workstation, replacing IPv4 address(es) shown to Gateway: 'IPv4': filename from filelist updated : '/home/user/.xchat2/xchat.conf' '10.137.0.231'
  default_ws = 10.137.0.231
  ```
- Cause pointer: `replace-ips` opens each listed path with plain `open()`: https://github.com/Whonix/qubes-whonix/blob/f4176a737239723554c20089e2cd3ddba7174264/usr/lib/qubes-whonix/replace-ips#L229-L256
- Workaround: none needed for normal use; make sure those two paths are regular files or absent.
- Affected releases: `qubes-whonix` master at `f4176a73` (`1:25.9-1`); earlier versions not checked.
- Proposed fix: our open PR Whonix/qubes-whonix#11 (say "proposed", it is not merged). It opens `/home` paths with `O_NOFOLLOW` and refuses non-regular or root-owned files; trade-off (in the PR): a config path under `/home/user` that goes through a symlink is skipped with an error instead of rewritten.
- Proof page (live before/after on Qubes OS 4.3.2, regression check): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6231894643f731e1e3cd2fb5de27dd07f67bfc32/proofs/Whonix__qubes-whonix__11/README.md
- Disclosure (last line, exactly): Written with AI assistance: AI models found the bug, ran the tests on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
- Form: plain paragraphs, one numbered list of steps, one plain <details> fold with the decisive base-run lines, no headings. Tested clients: XChat and HexChat config paths.
