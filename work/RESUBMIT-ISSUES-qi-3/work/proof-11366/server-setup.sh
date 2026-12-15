#!/bin/bash
set -eu
gpg --batch --quiet --passphrase '' --quick-gen-key 'Test Key <test@example.org>' rsa2048 cert never
fpr=$(gpg --with-colons -k | awk -F: '/^fpr/{print $10; exit}')
gpg --batch --quiet --passphrase '' --quick-add-key "$fpr" rsa2048 sign never
gpg --batch --quiet --passphrase '' --quick-add-key "$fpr" rsa2048 encr never

mkdir -p ~/.config/qubes-split-gpg2
printf '[DEFAULT]\npkdecrypt_autoaccept = yes\npksign_autoaccept = no\n' > ~/.config/qubes-split-gpg2/qubes-split-gpg2.conf

sudo tee /usr/local/bin/zenity >/dev/null <<'EOF'
#!/bin/sh
echo "[zenity, answered no] $*" >> /home/user/prompts.log
exit 1
EOF
sudo tee /usr/local/bin/notify-send >/dev/null <<'EOF'
#!/bin/sh
echo "[notify-send] $*" >> /home/user/prompts.log
EOF
sudo chmod +x /usr/local/bin/zenity /usr/local/bin/notify-send
: > ~/prompts.log

gpg --with-colons --with-keygrip -K > ~/keys-colons.txt
sign_fpr=$(awk -F: '/^ssb/{c=$12} /^fpr/{if(c=="s"){print $10; c=""}}' ~/keys-colons.txt)
gpg --export-ssh-key "$sign_fpr!" > ~/sign-subkey.pub
cat ~/keys-colons.txt
