# Defensive fixes for SecureDrop Workstation, SecureDrop Client, Qubes-tunnel and Qubes-VM-hardening

This directory has 12 patches for four repositories. They fix problems that a code audit found in 14 reports. Each patch is one commit and none of it has been sent upstream. Nine of the 14 reports led to a patch, five did not, and the table below says why. The standalone repositories securedrop-export, securedrop-log and securedrop-proxy are obsolete and now live in securedrop-client, so their fixes are in the securedrop-client patches.

The worst problem is in Qubes-tunnel. A VPN server can push a `dhcp-option DNS` value that `qtunnel-connect` splits without quoting. A glob in the value expands to file names, and any other text goes into iptables and sed commands as it is. The fix keeps only a dotted quad.

## What each patch fixes

| Repository | What breaks | Fix |
|---|---|---|
| securedrop-workstation | A vault that lists `../../.bashrc` makes `copy_admin_config()` write a file outside the staging directory of sd-admin | Refuse a name with a slash, and `.` and `..` |
| securedrop-workstation | A key with a user ID that has six spaces and the configured fingerprint passes the fingerprint check | Read `gpg2 --with-colons` output and compare with the fingerprint after the `sec` record |
| securedrop-client | A file named `x.pdf` with other content skips the conversion and reaches CUPS as it is, because `mimetype` runs without `-M` | Pass `-M` |
| securedrop-client | A volume label with " at " cuts the mount point at the last one | Match the device name up to the first space |
| securedrop-client | `_close_volume()` returns a volume named `/dev//dev/sda1` | Return the device name as it is |
| securedrop-client | The start-vm command writes `ERROR_GENERIC` because it has no status | Write a status only when there is one |
| securedrop-client | The cleanup of the log saver raises while it unpacks dict keys, so it closes no file and hides the real error | Loop over the values |
| securedrop-client | `X-Request-ID` in another case counts as missing and goes to the server unchecked | Compare names without case and reject two spellings |
| securedrop-client | The proxy logs the method of a request before it parses it, so a newline adds a log line | Parse first and log the parsed method |
| Qubes-tunnel | Pushed DNS options are split without quoting and reach iptables and sed unchecked | Split with `read` and keep only a dotted quad |
| Qubes-tunnel | The provider config filter misses `--up` and the options `route-up`, `route-pre-down`, `ipchange`, `iproute`, `tls-verify` and `plugin` | Match an optional `--` and add the names |
| Qubes-VM-hardening | With `vm-boot-protect-root` the `chattr -R -i` call on `/rw/config` and the other private paths runs before `/rw` exists, so an immutable directory stays and `mv` fails silently | Clear the flag below the temporary mount point and divert the start when a directory is still in place |

## What each report led to

| Report | Result |
|---|---|
| 01 tails_import names | Patched. The temporary copies of the keys in `/tmp` of dom0 are left alone, because dom0 has one user |
| 02 submission key export to USB | Not patched. The root user in vault is the same trust domain as the user there on a default qube, so I saw no boundary to protect. A check for `..` would be cheap, so a maintainer may still want it |
| 03 fingerprint check | Patched |
| 04 mimetype | Patched |
| 05 export | Three of four parts patched. The `shlex.quote` claim needs the real udisksctl messages, which I could not check. The FIFO claim did not hold, since `cp -r` copies a FIFO as a FIFO and I found no path that hangs |
| 06 log saver | The cleanup is patched. Rate limits, rotation and the `Restart=on-abort` setting are design choices for the maintainers |
| 07 proxy | Two of four parts patched. The unbounded buffering of a JSON response and the repeated append to the torrc are left out |
| 08 outer decryption check | Not patched. It needs the app toolchain, which I could not run here |
| 09 resumed download with a JSON error | Not patched, for the same reason. The fix is probably in `queue.ts`, where the file should be cut back to the saved progress |
| 10 DNS parsing | Patched |
| 11 provider config filter | The filter is patched. A list of allowed options and a replacement for `eval` need a decision from the maintainer |
| 12 firewall on R4.2 and R4.3 | Not patched. It is a port to nftables and not a small fix |
| 13 immutable home | Not patched. The attack renames `~/.config` aside, and the fix changes how the tool protects the home folder |
| 14 root quarantine | The `chattr` paths and the silent `mv` failure are patched. The symlink case of `cp -af` and `debian/control` are left out |

## Checks

Run `REPOS_ROOT=/path/to/repos bash verify.sh` as root. It clones each repository at its base commit, runs the harnesses, applies the patches with `git am`, runs them again and compares the tree hash with `trees.json`. It also checks the author and that no commit has a trailer. `verification.log` has the output of one run. The harnesses are in `harnesses/` and run the real code.

| Harness | Checks | Failed before | Failed after |
|---|---|---|---|
| securedrop-workstation.py | 4 | 3 | 0 |
| securedrop-client-export.py | 4 | 4 | 0 |
| securedrop-client-log.py | 1 | 1 | 0 |
| securedrop-client-proxy.sh | 2 | 2 | 0 |
| Qubes-tunnel.sh | 3 | 2 | 0 |
| Qubes-VM-hardening.sh | 2 | 2 | 0 |

These lines show the worst case.

```
before:
info: DNS servers written for the firewall: '192.0.2.1,$(false) 198.51.100.1/e glob-victim-1 203.0.113.53  '
after:
info: DNS servers written for the firewall: '203.0.113.53  '
```

The test suites of the repositories pass with the patches. The securedrop-workstation tests that ran gave 147 passed and 15 skipped, the export tests 110 passed and 14 skipped, and the proxy tests 6 passed. No test file was added to a repository.

## Earlier work and overlap

I searched the trackers of the four repositories for the same problems and found no open issue or pull request about them. The merged pull request 2071 of securedrop-workstation fixed spaces in the USB folder path of the key export. None of these patches touches that code. The disclosure about the USB keyboard interface that sd-devices attaches is a separate problem.

## What changes for users

- A vault that lists a file name with a slash makes `securedrop-manage import` stop with an error.
- A configured fingerprint of a subkey no longer passes. Only the fingerprint of the primary key does.
- A VPN server that pushes a DNS address that is not an IPv4 address gets no DNS rule. A link with no valid address shows the "no DNS" notice.
- A provider config line that starts with `--up` or with one of the new names is dropped, as the plain `up` line was before.

## Not checked

The checks ran on one Linux host, not on Qubes. The `mimetype` check uses a stand-in that follows the documented `-M` behavior, because File::MimeInfo is not installed. The mount check uses a canned udisksctl line, and the format of the real line is not confirmed. The Qubes-tunnel checks run the scripts with stand-ins for iptables and su, and no OpenVPN ran. The Qubes-VM-hardening check runs the script on a local ext4 directory with stand-ins for mount and losetup, and no Qubes VM was booted. The proxy check builds without the `qubesdb` feature.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Finding the problems | Gemini 4 Carbon |
| Patches, harnesses and this page | Claude Sonnet 5.5 |
| Cross-family review of the patches, harnesses and this page | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Carbon found the problems, Claude Sonnet 5.5 wrote fixes and page, Gemini 4 Neon reviewed, nothing by hand.
