The summary might be denied in case the user didn't allow the call to avoid leaking more information about the backup than necessary. This can happen on non-dom0, where the caller doesn't have the backup passphrase or know about the included and excluded qubes, as some information can be only seen from dom0, such as the backup profile.

For: https://github.com/qubesos/qubes-issues/issues/11062
