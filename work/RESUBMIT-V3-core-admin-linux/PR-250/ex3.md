dom0-update: don't fail if there is nothing to install

Do not fail the whole qubes-dom0-update call if download completed with
exit code 0 but didn't sent any packages. This usually means the
requested package is already installed.

Fixes QubesOS/qubes-issues#10316
