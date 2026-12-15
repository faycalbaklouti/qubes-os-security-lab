#!/bin/bash
# Run as user in a vault qube. Key 1: RSA [C] primary with [S] and [E] subkeys.
# Key 2: gpg's default algorithms (ed25519 [SC] + cv25519 [E] on GnuPG 2.4).
# split-gpg2 config: PKDECRYPT allowed without a prompt, PKSIGN always asks.
# zenity and notify-send are replaced by stubs that log the prompt; the
# zenity stub answers with the word in ~/sg2-answer.
set -eu
export GNUPGHOME=$HOME/.gnupg
rm -rf "$GNUPGHOME"; mkdir -m 700 "$GNUPGHOME"
gpg --batch --quiet --passphrase '' --quick-gen-key 'Test Vault <vault@example.org>' rsa2048 cert never
fpr=$(gpg --with-colons -k vault@example.org | awk -F: '/^fpr/{print $10; exit}')
gpg --batch --quiet --passphrase '' --quick-add-key "$fpr" rsa2048 sign never
gpg --batch --quiet --passphrase '' --quick-add-key "$fpr" rsa2048 encr never
gpg --batch --quiet --passphrase '' --quick-gen-key 'Test Default <default@example.org>'
mkdir -p ~/.config/qubes-split-gpg2
printf '[DEFAULT]\npkdecrypt_autoaccept = yes\npksign_autoaccept = no\n' > ~/.config/qubes-split-gpg2/qubes-split-gpg2.conf
sudo tee /usr/local/bin/zenity >/dev/null <<'EOF'
#!/bin/sh
a=$(cat /home/user/sg2-answer 2>/dev/null || echo no)
echo "[zenity $a] $*" >> /home/user/sg2-prompts.log
[ "$a" = yes ]
EOF
sudo tee /usr/local/bin/notify-send >/dev/null <<'EOF'
#!/bin/sh
echo "[notify-send] $*" >> /home/user/sg2-prompts.log
EOF
sudo chmod +x /usr/local/bin/zenity /usr/local/bin/notify-send
echo no > ~/sg2-answer; : > ~/sg2-prompts.log
gpg --with-colons --with-keygrip -K vault@example.org > ~/sg2-colons.txt
sfpr=$(awk -F: '/^ssb/{c=$12} /^fpr/{if(c=="s"){print $10; c=""}}' ~/sg2-colons.txt)
gpg --export-ssh-key "$sfpr!" > ~/sg2-sign-ssh.pub
gpg --armor --export vault@example.org default@example.org > ~/sg2-pub.asc
gpg --with-colons --with-keygrip -K
