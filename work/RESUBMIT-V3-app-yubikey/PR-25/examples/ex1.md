1554b94 renamed config file. RPM moves the old one to .rpmsave on update
(if it was modified by the user, otherwise it removes it). Add a
post-trans script that migrates password from the old file to the new
one, otherwise it might break user login.

Take care to not override password already set in the new file. And
remove old file after migration, to not repeat it again.

Use post-trans script, not just post-install, because rename of .rpmsave
happens a bit later.

Fixes: 1554b94 "add NitroKey3 HOTP support"
Fixes #23
