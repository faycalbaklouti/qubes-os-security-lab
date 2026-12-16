Converting an image from the file manager can replace a file in another directory of the same qube. It happens when a directory named `<file>-untrusted`, or a symlink to one, already sits next to the image. An unpacked archive can supply the symlink. Before conversion, `mv -f` moves the image into that directory instead of renaming it, replacing any file of the same name. Conversion then fails, leaving the image in that directory.

`mv -fT` replaces the symlink itself, so conversion succeeds. For a real directory, `mv` fails and the image stays in place.

[collapsed: Testing and verification]

[collapsed: Before (stock 1.2.19)]

[collapsed: After (this branch)]

[collapsed: Normal use (this branch)]

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests, with no checks by hand.
