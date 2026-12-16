# Round 1 (plan) responses, author anthropic/claude-opus-5-5

## Blocking

1. Local definition of an unaccepted ioctl number. Accepted, fixed in the owner. The local `#define IOCTL_EVTCHN_STATUS` and struct are gone; io.c includes `<xen/sys/evtchn.h>` (Xen's copy of the Linux header, what libxenevtchn uses) and the ioctl branch compiles only `#if !defined(CONFIG_STUBDOM) && defined(IOCTL_EVTCHN_STATUS)`. A build against today's headers has no ioctl call (checked: `nm -D` shows no `ioctl` import; with a header carrying the RFC definition it shows one). The end-to-end proof builds one extra arm against the RFC header for the ioctl rows, and the PR says so.
2. ENOTTY/ENOSYS contract. Accepted. The code accepts both (`errno != ENOSYS && errno != ENOTTY`), with a comment that ENOSYS is the stock driver's answer (drivers/xen/evtchn.c `default: rc = -ENOSYS`). Contract in the helper's comment: -1 with errno as `xc_evtchn_status()`, EPERM when neither way is available. ESRCH stays the only "peer dead" signal in `libvchan__check_domain_alive()`; `libvchan_is_open()` keeps its own port check and maps only EPERM to "can't tell".
3. Waiting descriptor lifetime. Fixed by design: no descriptor is kept. A client still waiting for its server opens `/dev/xen/evtchn` for the one ioctl and closes it at once; a connected vchan uses its own fd from `libxenvchan_fd_for_select()`. No struct field, no init.c fd handling, no path through `libvchan_client_init()` can leak it.
4. Failed capabilities read. Accepted. `use_xc_at_init()` returns true (today's privileged path) when `/proc/xen/capabilities` can't be opened or a read error occurs; only a successful read without `control_d` (an empty file in other domains) selects the new path. Stubdomains return true as today.
5. Overstated result. Accepted for the PR text: with today's headers the change defers privcmd until the first check; only a build with the ioctl header on a kernel with the ioctl avoids it. The lost detection of an abruptly destroyed peer with restricted privcmd and no ioctl goes in the visible part of the PR.
6. Verification. Accepted: gcc and clang `-Werror` with and without `-DHAVE_RELEASE_DOMAIN_DOMID_WATCH` and with the RFC header, `make -C test`, stubdom syntax check, Xen >= 4.18 headers (`HAVE_XC_DOMAIN_GETINFO_SINGLE`) in the Fedora build, and a fresh installed-package comparison of main, this branch and the revert on Qubes OS 4.3.2 (bare metal perf2bm, KSM off): waiting and connected peers killed, descriptor counts, normal traffic, pause, unrelated shutdown, dom0 CPU. clang fails on unmodified main too (`init.c:84` single-bit bit-field, base code), recorded as pre-existing.

## Non-blocking

- Helpers placed by owner: accepted. `use_xc_at_init()` is static in init.c; `libvchan__evtchn_status()` static in io.c; the header gains only `xc_open_tried` and the new `check_domain_alive(ctrl)` prototype. Exported symbols equal main's 17; public API, Windows code and soname untouched.
- "nothing else changes": accepted wording for FACTS ("each caller interprets the result as before, except when privcmd is unavailable"). The client ring update on disconnect is kept unchanged.
- #48 quote used out of context: accepted; the quote is dropped from the rationale. The build picks the interface from the headers; the running kernel may still answer ENOSYS.
- Lead with the failure: accepted for FACTS and the body.
- "A killed peer isn't noticed": accepted wording, "can miss an abruptly destroyed peer".
- One commit, no mock suite: kept; the reason for more than 30 lines is in FACTS and SUMMARY (both owners plus the init decision; the smallest variant, option C, leaves privcmd open in every agent).
- Evidence layout for the body: accepted, follows the 15 Dec standard.
