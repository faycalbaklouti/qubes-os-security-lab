#!/bin/bash
# Run as user in the split-gpg2 server (vault) qube. Creates RSA [C] primary + [S] + [E] subkeys,
# the split-gpg2 config (pkdecrypt autoaccept, pksign asks) and prompt stubs that log instead of showing dialogs.
set -eu
export GNUPGHOME=$HOME/.gnupg
rm -rf "$GNUPGHOME"; mkdir -m 700 "$GNUPGHOME"
gpg --batch --quiet --passphrase '' --quick-gen-key 'L3 Vault <l3@example.org>' rsa2048 cert never
fpr=$(gpg --with-colons -k | awk -F: '/^fpr/{print $10; exit}')
gpg --batch --quiet --passphrase '' --quick-add-key "$fpr" rsa2048 sign never
gpg --batch --quiet --passphrase '' --quick-add-key "$fpr" rsa2048 encr never
mkdir -p ~/.config/qubes-split-gpg2
printf '[DEFAULT]\npkdecrypt_autoaccept = yes\npksign_autoaccept = no\n' > ~/.config/qubes-split-gpg2/qubes-split-gpg2.conf
# prompt stubs (PATH has /usr/local/bin first); the answer is read from ~/l3-answer
sudo tee /usr/local/bin/zenity >/dev/null <<'EOF'
#!/bin/sh
a=$(cat /home/user/l3-answer 2>/dev/null || echo no)
echo "[zenity $a] $*" >> /home/user/l3-prompts.log
[ "$a" = yes ]
EOF
sudo tee /usr/local/bin/notify-send >/dev/null <<'EOF'
#!/bin/sh
echo "[notify-send] $*" >> /home/user/l3-prompts.log
EOF
sudo chmod +x /usr/local/bin/zenity /usr/local/bin/notify-send
echo no > ~/l3-answer; : > ~/l3-prompts.log
gpg --with-colons --with-keygrip -K > ~/l3-colons.txt
sfpr=$(awk -F: '/^ssb/{c=$12} /^fpr/{if(c=="s"){print $10; c=""}}' ~/l3-colons.txt)
gpg --export-ssh-key "$sfpr!" > ~/l3-sign-ssh.pub
gpg --armor --export "$fpr" > ~/l3-pub.asc
cat ~/l3-colons.txt
