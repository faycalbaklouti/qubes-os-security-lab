cd ~/proof
echo '$ qubes-gpg-client-wrapper --list-keys owner@example.org'
qubes-gpg-client-wrapper --list-keys owner@example.org 2>&1
echo "list rc=$?"
printf 'hello from work\n' > note.txt
rm -f note.txt.asc
echo '$ qubes-gpg-client-wrapper --armor --detach-sign -u owner@example.org -o note.txt.asc note.txt'
qubes-gpg-client-wrapper --armor --detach-sign -u owner@example.org -o note.txt.asc note.txt 2>&1
echo "sign rc=$?"
echo '$ qubes-gpg-client-wrapper --verify note.txt.asc note.txt'
qubes-gpg-client-wrapper --verify note.txt.asc note.txt 2>&1
echo "verify rc=$?"
