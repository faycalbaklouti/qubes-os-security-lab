vmupdate: apply whonix settings when downloading dom0 updates

Whonix Gateway adds a wrapper for /usr/bin/dnf, which adds proxy-related
options. This works fine as long as it's called as a standalone process,
but when qubes-vm-update calls DNF via Python API, the wrapper is
not used, and the options are not set. This way even generic uwtwrapper
is not used, which makes DNF attept connections directly (without any
proxy), which is (intentionally) blocked.

Fix this by adding the dnf's uwt wrapper logic into vmupdate code,
when it's using API. This basically covers two parts:
 - waiting for Tor daemon to be running
 - configuring dnf to use Tor as a proxy

Fixes QubesOS/qubes-issues#11034
