<details><summary>Test scripts (dom0 driver, server setup, client-side Assuan probe)</summary>

```
#!/bin/bash
# PR QubesOS/qubes-app-linux-split-gpg2#43: OpenPGP key-usage checks on SIGKEY/SETKEY, over real qrexec.
set -u
L=/root/e2e/L3/log43; mkdir -p $L
exec > >(tee $L/run.log) 2>&1
D=/root/e2e/L3
echo "== $(date -u +%FT%TZ) dom0 $(uname -r) xen $(xl info | awk '/xen_version/{print $3}')"
grep Gpg2 /etc/qubes/policy.d/30-e2e-l3.policy
for v in e2e-l3-gvs e2e-l3-gvp e2e-l3-gc; do qvm-check -q $v 2>/dev/null && qvm-remove -f $v; done
qvm-create -q -C AppVM -t e2e-l3-tsg2b -l red --prop netvm= e2e-l3-gvs
qvm-create -q -C AppVM -t e2e-l3-tsg2p -l red --prop netvm= e2e-l3-gvp
qvm-create -q -C AppVM -t e2e-l3-tsg2b -l red --prop netvm= e2e-l3-gc
qvm-service e2e-l3-gc split-gpg2-client on
for v in e2e-l3-gvs e2e-l3-gvp e2e-l3-gc; do qvm-tags $v add e2e-l3; qvm-start -q $v; echo "$v: $(qvm-run -q --pass-io $v 'rpm -q split-gpg2 gnupg2 | tr "\n" " "; sha256sum /usr/lib/python3*/site-packages/splitgpg2/__init__.py | cut -c1-16')"; done
qvm-run -q --pass-io e2e-l3-gc 'cat > /home/user/sg2_probe.py' < $D/sg2_probe.py
for v in e2e-l3-gvs e2e-l3-gvp; do
  echo; echo "######## server $v"
  qvm-run -q --pass-io $v 'cat > /tmp/setup.sh; bash /tmp/setup.sh' < $D/sg2_vault_setup.sh
  for f in l3-colons.txt l3-sign-ssh.pub l3-pub.asc; do qvm-run -q --pass-io $v "cat ~/$f" | qvm-run -q --pass-io e2e-l3-gc "cat > ~/$f"; done
  echo "--- raw Assuan probe from e2e-l3-gc (pkdecrypt_autoaccept=yes, pksign_autoaccept=no; prompt stub answers yes only for C)"
  qvm-run -q --pass-io $v 'echo no > ~/l3-answer; : > ~/l3-prompts.log'
  qvm-run -q --pass-io e2e-l3-gc "python3 ~/sg2_probe.py $v ~/l3-colons.txt ~/l3-sign-ssh.pub 2>&1 | sed -n '1,/== C:/p'"
  qvm-run -q --pass-io $v 'echo yes > ~/l3-answer'
  qvm-run -q --pass-io e2e-l3-gc "python3 ~/sg2_probe.py $v ~/l3-colons.txt ~/l3-sign-ssh.pub 2>&1 | sed -n '/== C:/,\$p'"
  echo "server prompt log:"; qvm-run -q --pass-io $v 'cat ~/l3-prompts.log' | sed 's/^/  /'
  echo "--- normal use with real gpg in e2e-l3-gc through split-gpg2-client"
  qvm-run -q --pass-io $v 'echo no > ~/l3-answer; : > ~/l3-prompts.log'
  qvm-run -q --pass-io e2e-l3-gc "set +e; echo SPLIT_GPG2_SERVER_DOMAIN=$v > ~/.config/split-gpg2-rc 2>/dev/null || { mkdir -p ~/.config; echo SPLIT_GPG2_SERVER_DOMAIN=$v > ~/.config/split-gpg2-rc; }
    systemctl --user restart split-gpg2-client.service; sleep 1
    rm -f ~/.gnupg/pubring.kbx*; gpg -q --import ~/l3-pub.asc 2>&1 | tail -1
    echo hello-l3 > ~/m.txt
    gpg -q --batch --yes --trust-model always -e -r l3@example.org -o ~/m.gpg ~/m.txt
    echo \"decrypt: \$(gpg -q --batch -d ~/m.gpg 2>&1 | tr '\n' ' ')\"
    gpg -q --batch --yes --trust-model always --throw-keyids -e -r l3@example.org -o ~/m2.gpg ~/m.txt
    echo \"decrypt --throw-keyids: \$(gpg -q --batch --try-all-secrets -d ~/m2.gpg 2>&1 | grep -v '^gpg: anonymous recipient' | tr '\n' ' ')\""
  qvm-run -q --pass-io e2e-l3-gc "gpg -q --batch --yes -u l3@example.org --detach-sign -o ~/m.sig ~/m.txt; echo \"sign with prompt denied: exit=\$?\""
  qvm-run -q --pass-io $v 'echo yes > ~/l3-answer'
  qvm-run -q --pass-io e2e-l3-gc "gpg -q --batch --yes -u l3@example.org --detach-sign -o ~/m.sig ~/m.txt; echo \"sign with prompt approved: exit=\$?\"; gpg --verify ~/m.sig ~/m.txt 2>&1 | grep -E 'Good|BAD'"
  echo "server prompt log:"; qvm-run -q --pass-io $v 'cat ~/l3-prompts.log' | sed 's/^/  /'
done
for v in e2e-l3-gvs e2e-l3-gvp e2e-l3-gc; do qvm-shutdown -q --wait $v; done
echo "== done $(date -u +%FT%TZ)"

# ---- sg2_vault_setup.sh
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

# ---- sg2_probe.py
#!/usr/bin/python3
"""Raw Assuan probe against qubes.Gpg2 in a split-gpg2 server qube.

usage: sg2_probe.py <server-qube> <colons-file> <ssh-pubkey-of-[S]-subkey>
Runs from the client qube through the real qrexec path (qrexec-client-vm).
"""
import base64
import hashlib
import re
import subprocess
import sys

server, colons, sshpub = sys.argv[1:4]

# keygrips by usage from `gpg --with-colons --with-keygrip -K` in the server
grips = {}
cap = None
for line in open(colons):
    f = line.rstrip("\n").split(":")
    if f[0] in ("sec", "ssb"):
        cap = f[11]
    elif f[0] == "grp" and cap is not None:
        grips[{"cESC": "C", "c": "C"}.get(cap, cap.upper())] = f[9]
        cap = None
print("keygrips:", grips)

blob = base64.b64decode(open(sshpub).read().split()[1])
parts, i = [], 0
while i < len(blob):
    n = int.from_bytes(blob[i:i + 4], "big"); parts.append(blob[i + 4:i + 4 + n]); i += 4 + n
e = int.from_bytes(parts[1], "big"); n = int.from_bytes(parts[2], "big")
k = (n.bit_length() + 7) // 8

msg = b"L3 probe: this message was never approved for signing"
digest = hashlib.sha256(msg).digest()
der = bytes.fromhex("3031300d060960864801650304020105000420") + digest
em = b"\x00\x01" + b"\xff" * (k - 3 - len(der)) + b"\x00" + der
m = int.from_bytes(em, "big")


class Session:
    def __init__(self):
        self.p = subprocess.Popen(["qrexec-client-vm", server, "qubes.Gpg2"],
                                  stdin=subprocess.PIPE, stdout=subprocess.PIPE)
        self.read()

    def read(self):
        lines = []
        while True:
            line = self.p.stdout.readline()
            if not line:
                lines.append(b"<EOF: connection closed by server>")
                return lines
            line = line.rstrip(b"\n")
            lines.append(line)
            if line.startswith((b"OK", b"ERR", b"INQUIRE")):
                return lines

    def cmd(self, c):
        self.p.stdin.write(c + b"\n"); self.p.stdin.flush()
        r = self.read()
        print("  >", c.decode()[:80], "\n  <", " | ".join(x[:70].decode(errors="replace") for x in r))
        return r

    def send_data(self, data):
        esc = data.replace(b"%", b"%25").replace(b"\r", b"%0D").replace(b"\n", b"%0A")
        self.p.stdin.write(b"D " + esc + b"\nEND\n"); self.p.stdin.flush()
        r = self.read()
        print("  > D <ciphertext> END\n  <", " | ".join(x[:70].decode(errors="replace") for x in r))
        return r

    def close(self):
        try:
            self.p.stdin.close()
        except OSError:
            pass
        self.p.wait(timeout=30)


def unesc(b):
    return re.sub(rb"%([0-9A-Fa-f]{2})", lambda mm: bytes([int(mm.group(1), 16)]), b)


def pkdecrypt_with(s, label):
    ct = b"(7:enc-val(3:rsa(1:a%d:" % k + em + b")))"
    r = s.cmd(b"PKDECRYPT")
    if not r[-1].startswith(b"INQUIRE"):
        print(f"RESULT {label}: PKDECRYPT refused")
        return
    r = s.send_data(ct)
    data = b"".join(unesc(x[2:]) for x in r if x.startswith(b"D "))
    mm = re.search(rb"5:value(\d+):", data)
    if not r[-1].startswith(b"OK") or not mm:
        print(f"RESULT {label}: no decryption result ({r[-1][:60]!r})")
        return
    ln = int(mm.group(1)); val = data[mm.end():mm.end() + ln]
    sig = int.from_bytes(val, "big")
    ok = pow(sig, e, n) == m
    print(f"RESULT {label}: PKDECRYPT returned {ln} bytes; pow(result, e, n) == PKCS#1 v1.5 SHA-256 encoding "
          f"of an unapproved message: {ok} -> {'valid RSA signature by the [S] subkey without a PKSIGN prompt' if ok else 'not a signature'}")


print("\n== A: SETKEY <[S] signing subkey> then PKDECRYPT (signing via the decrypt path)")
s = Session()
r = s.cmd(b"SETKEY " + grips["S"].encode())
if r[-1].startswith(b"OK"):
    pkdecrypt_with(s, "A")
else:
    print("RESULT A: SETKEY on the [S] subkey refused:", r[-1].decode())
s.close()

print("\n== B: SETKEY <[E]> then SIGKEY <[S]> then PKDECRYPT (shared key slot)")
s = Session()
s.cmd(b"SETKEY " + grips["E"].encode())
r = s.cmd(b"SIGKEY " + grips["S"].encode())
pkdecrypt_with(s, "B")
s.close()

print("\n== C: SIGKEY <[E] encryption subkey> then PKSIGN (user approves the prompt)")
s = Session()
r = s.cmd(b"SIGKEY " + grips["E"].encode())
if r[-1].startswith(b"OK"):
    s.cmd(b"SETHASH 8 " + digest.hex().upper().encode())
    r = s.cmd(b"PKSIGN")
    print("RESULT C:", "signed with the [E] subkey" if r[-1].startswith(b"OK") and any(x.startswith(b"D ") for x in r) else "PKSIGN failed: " + r[-1][:60].decode(errors="replace"))
else:
    print("RESULT C: SIGKEY on the [E] subkey refused:", r[-1].decode())
s.close()
```

</details>

<details><summary>Before: server with main (c72f19ce)</summary>

```
######## server e2e-l3-gvs
gpg: checking the trustdb
gpg: marginals needed: 3  completes needed: 1  trust model: pgp
gpg: depth: 0  valid:   1  signed:   0  trust: 0-, 0q, 0n, 0m, 0f, 1u
sec:u:2048:1:FD4535C454C8A9E9:1797070057:::u:::cESC:::+:::23::0:
fpr:::::::::03B411C8B1AB23E618DB4D6AFD4535C454C8A9E9:
grp:::::::::A01A5A950D43BA9F3BC93BDB8000D0DE96747E64:
uid:u::::1797070057::528AB19925B762C579EFB5CC7651FBB0FAD91FE9::L3 Vault <l3@example.org>::::::::::0:
ssb:u:2048:1:4894CD7C76E734E9:1797070057::::::s:::+:::23:
fpr:::::::::1451E87AC0B4015ADF9B2E734894CD7C76E734E9:
grp:::::::::91149B6F522B0013F1057ADC237786DD228E2B5B:
ssb:u:2048:1:2F02B60364EB2348:1797070057::::::e:::+:::23:
fpr:::::::::D279C84E49332A11B3CB0DEE2F02B60364EB2348:
grp:::::::::F60C2F61FE0032DCFA89368A5CB16FAF78367BAC:
--- raw Assuan probe from e2e-l3-gc (pkdecrypt_autoaccept=yes, pksign_autoaccept=no; prompt stub answers yes only for C)

Traceback (most recent call last):
  File "/usr/lib/python3.14/site-packages/splitgpg2/__init__.py", line 529, in handle_command
    await command(untrusted_args=untrusted_args)
  File "/usr/lib/python3.14/site-packages/splitgpg2/__init__.py", line 989, in command_PKSIGN
    self.request_timer('PKSIGN')
    ~~~~~~~~~~~~~~~~~~^^^^^^^^^^
  File "/usr/lib/python3.14/site-packages/splitgpg2/__init__.py", line 638, in request_timer
    raise Filtered
splitgpg2.Filtered

Traceback (most recent call last):
  File "/usr/lib/python3.14/site-packages/splitgpg2/__init__.py", line 529, in handle_command
    await command(untrusted_args=untrusted_args)
  File "/usr/lib/python3.14/site-packages/splitgpg2/__init__.py", line 989, in command_PKSIGN
    self.request_timer('PKSIGN')
    ~~~~~~~~~~~~~~~~~~^^^^^^^^^^
  File "/usr/lib/python3.14/site-packages/splitgpg2/__init__.py", line 638, in request_timer
    raise Filtered
splitgpg2.Filtered
command filtered out; Closing!
keygrips: {'C': 'A01A5A950D43BA9F3BC93BDB8000D0DE96747E64', 'S': '91149B6F522B0013F1057ADC237786DD228E2B5B', 'E': 'F60C2F61FE0032DCFA89368A5CB16FAF78367BAC'}

== A: SETKEY <[S] signing subkey> then PKDECRYPT (signing via the decrypt path)
  > SETKEY 91149B6F522B0013F1057ADC237786DD228E2B5B 
  < OK
  > PKDECRYPT 
  < S INQUIRE_MAXLEN 4096 | INQUIRE CIPHERTEXT
  > D <ciphertext> END
  < D (5:value257:????B?
�NH
6????E?;????G?-&<?3>Et?
?N??}?,f?D?w??JPO? | OK
RESULT A: PKDECRYPT returned 257 bytes; pow(result, e, n) == PKCS#1 v1.5 SHA-256 encoding of an unapproved message: True -> valid RSA signature by the [S] subkey without a PKSIGN prompt

== B: SETKEY <[E]> then SIGKEY <[S]> then PKDECRYPT (shared key slot)
  > SETKEY F60C2F61FE0032DCFA89368A5CB16FAF78367BAC 
  < OK
  > SIGKEY 91149B6F522B0013F1057ADC237786DD228E2B5B 
  < OK
  > PKDECRYPT 
  < S INQUIRE_MAXLEN 4096 | INQUIRE CIPHERTEXT
  > D <ciphertext> END
  < D (5:value257:????B?
�NH
6????E?;????G?-&<?3>Et?
?N??}?,f?D?w??JPO? | OK
RESULT B: PKDECRYPT returned 257 bytes; pow(result, e, n) == PKCS#1 v1.5 SHA-256 encoding of an unapproved message: True -> valid RSA signature by the [S] subkey without a PKSIGN prompt

== C: SIGKEY <[E] encryption subkey> then PKSIGN (user approves the prompt)
== C: SIGKEY <[E] encryption subkey> then PKSIGN (user approves the prompt)
  > SIGKEY F60C2F61FE0032DCFA89368A5CB16FAF78367BAC 
  < OK
  > SETHASH 8 18EE037CEE36F495B82D5A55B8785DFF22D0FACB1B003040E879291F8C1DE522 
  < OK
  > PKSIGN 
  < D (7:sig-val(3:rsa(1:s256:~l�Y
?????"9
4%25?)P?N????$Gb?"???-?u??1?+ | OK
RESULT C: signed with the [E] subkey
server prompt log:
  [notify-send] split-gpg2: command PKDECRYPT automatically allowed
  [notify-send] split-gpg2: command PKDECRYPT automatically allowed
  [zenity no] --question --title split-gpg2: 'e2e-l3-gc' wants to execute PKSIGN --text split-gpg2: 'e2e-l3-gc' wants to execute PKSIGN
  Do you want to allow this? --timeout 30
  [notify-send] split-gpg2: command filtered out
  [notify-send] split-gpg2: command PKDECRYPT automatically allowed
  [notify-send] split-gpg2: command PKDECRYPT automatically allowed
  [zenity yes] --question --title split-gpg2: 'e2e-l3-gc' wants to execute PKSIGN --text split-gpg2: 'e2e-l3-gc' wants to execute PKSIGN
  Do you want to allow this? --timeout 30
  [notify-send] split-gpg2: command PKSIGN allowed
```

</details>

<details><summary>After: server with this change (e1983c03)</summary>

```
######## server e2e-l3-gvp
gpg: checking the trustdb
gpg: marginals needed: 3  completes needed: 1  trust model: pgp
gpg: depth: 0  valid:   1  signed:   0  trust: 0-, 0q, 0n, 0m, 0f, 1u
sec:u:2048:1:1ABFB1ADB987CDA3:1797070068:::u:::cESC:::+:::23::0:
fpr:::::::::C04C658B8632091A85BC24F31ABFB1ADB987CDA3:
grp:::::::::A767EBDB39926B4B2606CA160745A3D740B3DCAA:
uid:u::::1797070068::528AB19925B762C579EFB5CC7651FBB0FAD91FE9::L3 Vault <l3@example.org>::::::::::0:
ssb:u:2048:1:91F00E3B530A4540:1797070068::::::s:::+:::23:
fpr:::::::::6656DEEBCF720722A7577B1F91F00E3B530A4540:
grp:::::::::0958870DBEBF4D767ED0B72E8C5725DC18C09BA0:
ssb:u:2048:1:8B0B8E4B955F8FE6:1797070068::::::e:::+:::23:
fpr:::::::::BA0E764BB6EA56C9DE36D7908B0B8E4B955F8FE6:
grp:::::::::54BCA875DE7BB465D576642D4D47BBAF1A22CFCF:
--- raw Assuan probe from e2e-l3-gc (pkdecrypt_autoaccept=yes, pksign_autoaccept=no; prompt stub answers yes only for C)
keygrips: {'C': 'A767EBDB39926B4B2606CA160745A3D740B3DCAA', 'S': '0958870DBEBF4D767ED0B72E8C5725DC18C09BA0', 'E': '54BCA875DE7BB465D576642D4D47BBAF1A22CFCF'}

== A: SETKEY <[S] signing subkey> then PKDECRYPT (signing via the decrypt path)
  > SETKEY 0958870DBEBF4D767ED0B72E8C5725DC18C09BA0 
  < ERR 67108989 Wrong key usage <GPG Agent>
RESULT A: SETKEY on the [S] subkey refused: ERR 67108989 Wrong key usage <GPG Agent>

== B: SETKEY <[E]> then SIGKEY <[S]> then PKDECRYPT (shared key slot)
  > SETKEY 54BCA875DE7BB465D576642D4D47BBAF1A22CFCF 
  < OK
  > SIGKEY 0958870DBEBF4D767ED0B72E8C5725DC18C09BA0 
  < OK
  > PKDECRYPT 
  < ERR 67108918 Unusable secret key <GPG Agent>
RESULT B: PKDECRYPT refused

== C: SIGKEY <[E] encryption subkey> then PKSIGN (user approves the prompt)
== C: SIGKEY <[E] encryption subkey> then PKSIGN (user approves the prompt)
  > SIGKEY 54BCA875DE7BB465D576642D4D47BBAF1A22CFCF 
  < ERR 67108989 Wrong key usage <GPG Agent>
RESULT C: SIGKEY on the [E] subkey refused: ERR 67108989 Wrong key usage <GPG Agent>
server prompt log:
```

</details>

<details><summary>Regression: real gpg through split-gpg2-client, both servers</summary>

```
######## server e2e-l3-gvs
  [zenity no] --question --title split-gpg2: 'e2e-l3-gc' wants to execute PKSIGN --text split-gpg2: 'e2e-l3-gc' wants to execute PKSIGN
  [zenity yes] --question --title split-gpg2: 'e2e-l3-gc' wants to execute PKSIGN --text split-gpg2: 'e2e-l3-gc' wants to execute PKSIGN
  [notify-send] split-gpg2: command PKSIGN allowed
--- normal use with real gpg in e2e-l3-gc through split-gpg2-client
decrypt: hello-l3 
decrypt --throw-keyids: hello-l3 
sign with prompt denied: exit=2
sign with prompt approved: exit=0
gpg: Good signature from "L3 Vault <l3@example.org>" [unknown]
  [zenity no] --question --title split-gpg2: 'e2e-l3-gc' wants to execute PKSIGN --text split-gpg2: 'e2e-l3-gc' wants to execute PKSIGN
  [zenity yes] --question --title split-gpg2: 'e2e-l3-gc' wants to execute PKSIGN --text split-gpg2: 'e2e-l3-gc' wants to execute PKSIGN
  [notify-send] split-gpg2: command PKSIGN allowed
######## server e2e-l3-gvp
--- normal use with real gpg in e2e-l3-gc through split-gpg2-client
decrypt: hello-l3 
decrypt --throw-keyids: hello-l3 
sign with prompt denied: exit=2
sign with prompt approved: exit=0
gpg: Good signature from "L3 Vault <l3@example.org>" [unknown]
  [zenity no] --question --title split-gpg2: 'e2e-l3-gc' wants to execute PKSIGN --text split-gpg2: 'e2e-l3-gc' wants to execute PKSIGN
  [zenity yes] --question --title split-gpg2: 'e2e-l3-gc' wants to execute PKSIGN --text split-gpg2: 'e2e-l3-gc' wants to execute PKSIGN
  [notify-send] split-gpg2: command PKSIGN allowed
```

</details>

<details><summary>Unit tests / CI on the PR head (GitHub checks)</summary>

```
PR QubesOS/qubes-app-linux-split-gpg2#43 head e1983c03b8c3d1dfc2d233dc1d00a394dade4d02
check-run  success    codecov/patch  https://github.com/QubesOS/qubes-app-linux-split-gpg2/runs/149491041576
check-run  success    codecov/project  https://github.com/QubesOS/qubes-app-linux-split-gpg2/runs/149491033845
status     success    policy/qubesos/code-signing  https://www.qubes-os.org/doc/code-signing/
status     pending    policy/qubesos/maintainer-tag  
status     success    continuous-integration/pullrequest  https://gitlab.com/QubesOS/qubes-app-linux-split-gpg2/-/pipelines/3182545520
```

</details>
