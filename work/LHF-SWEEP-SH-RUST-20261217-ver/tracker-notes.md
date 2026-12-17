# Tracker notes (non-security, no submission)

These are drafts for the tracker's hardening and hygiene list. Per the 14 Dec decision, none of them gets a PR, issue or mail.

## qubes-linux-utils: `refresh_another()` word-splits udev properties

`udev/udev-block-add-change` passes `$launch_env` unquoted to `env -i`, so a property value with a TAB or newline would make `env` run the next word as root. Device data can't get a TAB or newline there: udev hex-escapes or replaces them in partition names, labels and vendor strings (live check on systemd 255; same code in v257). The one raw value, `ID_LOOP_BACKING_FILENAME`, is chosen by a process in the same qube. Fix if touched: read `udevadm info -q property` into an array with `mapfile -t` and pass `"${launch_env[@]}"`. Proof: `LHF-SWEEP-SH-RUST-20261217-ver/verdicts/lead1-qubes-linux-utils-udev-refresh-another.md`.

## rust-vmm-xen: `retry_paged_pages()` issues one ioctl past the arrays

When a paged-out frame isn't the last one, the loop ends with `i == pages` and still calls `MMAPBATCH_V2` on `arr[pages]`/`err[pages]`. The kernel then zeroes 4 bytes past `err` before rejecting the address. The code is on QubesOS/rust-vmm-xen and on rust-vmm/xen `main`, but no Qubes release builds it, and the trigger needs Xen memory paging. Fix: `if i >= pages { break; }` after the first scan loop.

## qubes-vmm-xen-stubdom-linux: libusb 1.0.23

The `full` stubdomain links libusb 1.0.23 (upstream is at 1.0.30). It parses descriptors only for a USB device the user attached to that HVM, so the worst case stops that HVM's device model. Bump it with the next stubdom update.

## Lockfile hygiene, no attacker gain

The securedrop-client proxy and app (url, h2, tokio, zod), the Arch and NixOS notification-proxy client lockfiles, the unshipped qubes-system76-firmware fork, and TFC's pinned cryptography, urllib3, certifi and idna all have old pins. None of them has an attacker who gains something across a boundary.
