# Don't use 'dmsetup table --showkeys', it doesn't work with LUKS2 (#41, merged by marmarek)

LUKS2 keeps master key in kernel 'login' keyring by default. Raw key
cannot be exported from there. Instead, ask the user for the passphrase
(cryptsetup will do that).
