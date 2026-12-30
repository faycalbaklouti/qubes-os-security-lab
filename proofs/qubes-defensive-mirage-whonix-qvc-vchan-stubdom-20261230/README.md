# Defensive fixes for eleven Qubes OS and Whonix components

This directory has fixes for small bugs in eleven repositories: 33 fixes and 6 test commits, one patch file per commit. Where a repository has its own test suite, the new tests are separate commits. The other repositories have no test suite, so the directory `harnesses/` has programs that run the real code with stand-ins for Xen, QubesDB and the other services. For every repository the checks fail on the base commit and pass with the fixes. Nothing here has been sent upstream.

## What each patch fixes

| Repository | What breaks | Fix |
|---|---|---|
| mirage/qubes-mirage-firewall | The resolver for `dsthost=` rules matches a response to its query by the 16-bit DNS id alone, so the random source port of each query protects nothing, queries with the same id replace each other, and a cancelled query keeps its port | Key pending queries by port and id, ignore responses that do not come from the nameserver port, release the port in `Lwt.finalize` |
| Whonix/whonix-firewall | The workstation firewall fails to load when a Qubes DNS entry is empty | Add the DNS rules only for a non-empty address |
| Whonix/whonix-firewall | The workstation firewall accepts UDP port 53 to any address when only one Qubes DNS server exists | Fall back only when none was found |
| Whonix/whonix-firewall | `EXTERNAL_UDP_OPEN_PORTS` and `EXTERNAL_OPEN_ALL` omit `iifname` in the gateway firewall, so they also open the internal interfaces | Match the external interface like `EXTERNAL_OPEN_PORTS` does |
| Whonix/whonix-firewall | `firewall-restarter` can miss the first `/run/sdwdate/first_success` and a file renamed into place, so the firewall stays in `timesync-fail-closed` mode | Check once `inotifywait` reports its watches, and watch `moved_to` too |
| QubesOS/qubes-video-companion | Persistent webcams with auto-attach fail with `AttributeError` when the backend qube starts | Call the existing `on_device_pre_attach_webcam` |
| QubesOS/qubes-video-companion | `on_device_get_webcam` returns devices for a prefix such as `d` or `dev-video0/formats` | Check the id with `name_re` and list the port's own directory |
| QubesOS/qubes-video-companion | The receiver fails when the 6-byte header arrives in two reads, and with an empty `NOTIFY_SOCKET` | Read until the header is complete, ignore an empty variable |
| QubesOS/qubes-video-companion | `webcam-formats` crashes on Stepwise intervals and on cameras without MJPG, and shares the parsed formats between instances | Parse Discrete intervals only, take the first format, keep the formats per instance |
| QubesOS/qubes-app-linux-img-converter | `qvm-set-wallpaper` gives GNOME a wrong file for paths with a space, `#` or `%` | Build the URI with `Path.as_uri()` |
| QubesOS/qubes-app-linux-img-converter | The Nautilus extension stops converting at the first selected file that is gone | Skip only that file |
| QubesOS/qubes-app-yubikey | The command in `login-pass-hashed.hex` creates a hash that `yk-auth` never accepts | Document the `-r` and `cut` form that `yk-auth` uses |
| QubesOS/qubes-app-yubikey | A corrupted `nk-hotp-secret` becomes a short HMAC key that still authenticates | Exit when `base32 -d` fails |
| QubesOS/qubes-app-thunderbird | "Open in DispVM" on a message with several attachments fails, because `qvm-open-in-dvm` takes one file | Start it once for each file and wait for all |
| QubesOS/qubes-core-vchan-socket | A connection that only writes breaks after about 64 KiB of wake-ups, when the non-blocking event pipe fills | Treat a full pipe as already signalled |
| QubesOS/qubes-core-vchan-socket | `libvchan_close()` leaks both ends of the user event pipe when stdin was closed, returns early when that pipe is full, and may destroy an uninitialised mutex | Start descriptors at -1, initialise the mutex first, use the same wake-up helper |
| QubesOS/qubes-core-vchan-socket | `libvchan_recv()` and `libvchan_send()` block forever for a size above the ring size | Move the data in parts, as libxenvchan does |
| QubesOS/qubes-core-vchan-xen | `libvchan_client_init_async_finish()` loses the `@releaseDomain` event of a dead peer when the event channel entry is empty, and waits | Check that the domain is alive for an empty entry as for a missing one |
| QubesOS/qubes-vmm-xen-stubdom-linux | `qubes.SetAudioVM` stops under `set -e` when `module-vchan-sink` is not loaded, so an audio qube cannot be attached later | Ignore the failed unload |
| QubesOS/qubes-vmm-xen-stubdom-linux | Only `hda-duplex` gets `audiodev=qemupa`, the other audio devices start without a backend | Add it for `ac97`, `adlib`, `es1370`, `cs4231a`, `gus` and `sb16` |
| QubesOS/qubes-vmm-xen-stubdom-linux | `vchan-socket-proxy` waits forever after the last buffered data was written at socket EOF, and passes data of the old session to the new peer after a reconnect marker. `-r` is documented but rejected | Wait only while data is left, clear the buffer on the marker, accept `-r` |
| QubesOS/qubes-vmm-xen-stubdom-linux | The SeaBIOS patch numbers the 2048x1080 VBE modes like 1280x1080, so they cannot be selected | Use the unused numbers 0x1ba to 0x1bc |
| QubesOS/qubes-core-libvirt | `VIR_DOMAIN_EVENT_STOPPED_REBOOT` is placed before the others in patch 0020, so it equals `VIR_DOMAIN_EVENT_STOPPED_LAST` and virsh reports it as unknown | Add it after `RECREATED` and give virsh its name |
| QubesOS/qubes-core-admin-client | `qvm-template repolist` with `--enablerepo` or `--disablerepo` fails with a `ValueError` | Keep the (operation, name) pair and search for the name |
| QubesOS/qubes-core-admin-client | `start_expert()` leaves the temporary `--cdrom` or `--hd` assignment when the qube fails to start | Call `unassign()`, as after a successful start |
| QubesOS/qubes-core-admin-client | `qvm-notes` edits the wrong files when the temporary path has a space, and shows a traceback when the editor fails | Quote the path, report the editor error |
| QubesOS/qubes-core-admin-client | `qvm-template-postprocess` fails for an empty `qubes` group, for a blank line in `template.conf`, and accepts "10" or "10.137.0" as an IP | Handle the group like a missing one, skip lines without `=`, require four parts |
| QubesOS/qubes-core-admin-client | Restore in a disposable raises `IndexError` for an empty log and deletes the disposable with the qube object instead of its name | Report the missing exit code, delete by name |
| QubesOS/qubes-core-admin-client | A core2 backup with `pci_strictreset="False"` never gets `no-strict-reset` | Compare the attribute with `"True"` |

## Left out on purpose

- **mirage/qubes-mirage-firewall.** Client teardown and VIF re-add in `dispatcher.ml` are rewritten by mirage/qubes-mirage-firewall#232, so fixes there would only conflict with it. The missing `/qubes-secondary-dns` key cannot happen with qubes-core-admin, which always publishes both servers. The check of the sender IP of a DNS response needs the IP header in `dispatcher.ml`, which only a build can verify.
- **Whonix/whonix-firewall.** Moving the `timesync-fail-closed` return above the `EXT_IF` loop changes which ports open in that mode, which is a decision for the maintainers. `firewall-restarter` still ignores `/run/sdwdate/success`.
- **QubesOS/qubes-video-companion.** `sender/webcam.py` is not changed. It overlaps QubesOS/qubes-video-companion#52 and #53.
- **Other small items.** Five things are not changed. The Nautilus extension still accepts files without an extension. A `#` at the start of `login-pass` still counts as a comment. The Thunderbird host still sends no reply to a JSON `null`. `libvchan_wait()` has no `strdup()` check. The proxy still closes a shared socket twice. The busy loop at `EAGAIN` in the proxy stays too. The path in `add-fd.c` is harmless as it is, because the copy sets the whole address and the kernel handles a path of 108 bytes. A second `module-null-sink` fails in PulseAudio, so it does not pile up.
- **QubesOS/qubes-core-admin-client.** Four items are not changed. One is the exclude globs for template parts numbered 100 and above. The others are the path and the file mode of `qvm-backup --save-profile`, and the second import of the VM classes in `core2.py`.

## Things to know before sending

- **Overlaps.** Every patch applies on top of each open pull request in the same repository, except for two patches of qubes-video-companion. These pull requests are Whonix/whonix-firewall#22, QubesOS/qubes-video-companion#49 and #53, QubesOS/qubes-core-vchan-xen#49, QubesOS/qubes-vmm-xen-stubdom-linux#51 and #78, QubesOS/qubes-core-libvirt#57, and QubesOS/qubes-core-admin-client#444, #555 and #575. All six qubes-video-companion patches apply on #49 and #53. On the PipeWire rewrite in #52 only the last four apply. The rewrite conflicts with the first two. It already contains the fix of the first patch, and it still lacks the port id check of the second. For the three mirage pull requests the check left out their `CHANGES.md` and hash file hunks. QubesOS/qubes-core-admin-client#409 does not apply to the base, so it was not checked.
- **OCaml.** There is no opam, dune or Mirage here. The `my_dns.ml` fix was built as it is against small stand-ins for the modules it uses, and the new checks run it. The whole firewall was not built. `qubes-firewall.sha256` and `CHANGES.md` are not touched.
- **Behaviour changes.** The `qvm-start` test for a failed start now expects an unassign call where it expected a detach call. That is the point of that fix. The libvirt fix changes the patch file for version 12.8.0 and adds the `Reboot` string to virsh, as upstream has. The restarter now reads the line that `inotifywait` prints on stderr when its watches are set.
- **Build.** The vchan-socket library does not build with the gcc of this host, because one `write()` in `init.c` ignores its result. The base has the same problem. The checks build with `-Wno-error=unused-result` and leave the file alone.
- **Not tested on a live system.** The checks use stand-ins for Xen, XenStore, QubesDB, PulseAudio, qrexec, `qvm-open-in-dvm`, the video devices and libvirt. Nothing ran in a Qubes OS installation, on a real webcam or YubiKey, or with a real QEMU. The `audiodev` change is checked only as the text that `init` produces.
- **Trailers.** No commit has a `Signed-off-by` or `Co-authored-by` line. The libvirt patch file shows the existing `Signed-off-by` line of the patch it edits, as context.
- **Test commits.** The test commit of `qubes-core-admin-client` for `qvm-start` changes an existing test that pinned the old call.
- **Failing tests on the base.** `test_010_import_appmenus` of the postprocess tests fails on the base too, and the new checks ignore it.

## How it was checked

`verify.sh` makes a shared clone per repository in a scratch directory, applies the patches, compares each resulting tree with `trees.json`, and runs the checks. "Before" is the base commit, with the test commits where a repository has them. "After" has every patch. Each "before" run has to fail and each "after" run has to pass. C code is built with AddressSanitizer and UBSan, and the vchan-socket library tests run with the sanitizers loaded into Python. The repository's lint finds nothing new in the changed Python files of qubes-video-companion and qubes-core-admin-client. `bash -n` and `shellcheck` pass for the changed shell scripts. The scratch directory, with every temporary file of the tests, is removed at the end, and the script reports leftover sockets. The last run is in `verification.log`.

```
REPOS_DIR=/path/to/checkouts ./verify.sh
```

The header of the script lists the tools and the environment variables it reads. `style-check.log` has the mechanical checks of the commit messages and of the shapes, with no failures.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Patches, tests, harnesses, this page and all checks | Claude Sonnet 5.5 (`anthropic/claude-sonnet-5-5`) |
| Review of the code, shapes, tests, packaging, conflicts with open pull requests and this page | Gemini 4 Carbon (`ai-gateway/gemini/gemini-4-carbon`) |

Gemini 4 Carbon only reviewed and wrote none of the patches or text.

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote the patches, tests, harnesses and this page and ran every check, Gemini 4 Carbon reviewed them, and nothing was checked by hand.
