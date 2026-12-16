With `main`'s image clipboard, copying text from Global Config or the updater after a qube copied an image leaves the next paste into another qube sending the image instead of the text. Both buttons use a helper that replaces the text but keeps the old metadata. qubes-guid uses it to choose between text and image. Released 4.3 only copies text.

The helper now writes dom0 text metadata using qui-clipboard's existing writer, moved to `gtk_utils` for both to share. Deleting the metadata would also fix the paste, but qubes-guid uses its timestamp to discard replies to older copy requests.

qui-clipboard now reads the record instead of guessing from file sizes. A dom0 copy of 65,000 bytes or more no longer shows "size exceeded". This overlaps #361 in qui-clipboard but merges without conflict.

[collapsed: Testing and verification]

[collapsed: Paste into the other qube: official package, the change, official again]

[collapsed: Unit test and CI]

Written with AI assistance: AI models found the bug, wrote the patch, the test and this text, ran all tests and reviewed the code, with nothing checked by hand.
