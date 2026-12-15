### Qubes OS release

Qubes OS 4.3.2 (`split-gpg2` 1.1.16-1)

### Brief summary

A compromised client qube can get a signature from a signing subkey in its split-gpg2 server qube without the signing prompt. It sends a decryption request for that subkey over qrexec, and with RSA the result is a signature. I tested an RSA key with separate signing and encryption subkeys on a server that asks before signing and decrypts without asking. The signing request was refused at the prompt, and the decryption request returned a valid signature with no prompt. Decrypting without asking is not the default.

### Steps to reproduce

The [test record](PROOF_URL) has the three scripts and the full log. Use two new qubes. The setup script adds a test key to the default keyring of the server, overwrites its split-gpg2 configuration and shadows its prompt programs.

1. Create a server qube and a client qube from a Fedora template, here `gpg-server` and `gpg-client`. Install `split-gpg2` in the server.
2. In the server, run `server-setup.sh`. It creates an RSA key with separate signing and encryption subkeys and writes this configuration:

   ```
   [DEFAULT]
   pkdecrypt_autoaccept = yes
   pksign_autoaccept = no
   ```

   It also puts stand-ins for the prompt programs in `/usr/local/bin`. They log each prompt, and the stand-in for the confirmation dialog answers no.
3. In dom0, create `/etc/qubes/policy.d/30-gpg2-test.policy` with this line:

   ```
   qubes.Gpg2 * gpg-client gpg-server allow
   ```

4. Copy `keys-colons.txt` and `sign-subkey.pub`, which the setup script writes, from the home directory of the server to the client.
5. In the client, run the probe:

   ```sh
   python3 -u probe.py gpg-server keys-colons.txt sign-subkey.pub
   ```

6. In the server, read `prompts.log`.

### Expected behavior

The server should refuse the decryption request for the signing subkey.

### Actual behavior

Request 1, the signing request, got a prompt, and the stand-in answered no. Request 2, the decryption request for the same subkey, returned a valid signature, and the server asked for no prompt:

```text
RESULT 1: no signature returned
[...]
RESULT 2: the server returned 256 bytes; they are a valid RSA signature (PKCS#1 v1.5, SHA-256) of the test message by the signing subkey: True
[...]
$ qvm-run -q -p gpg-server 'cat prompts.log'
[zenity, answered no] --question --title split-gpg2: 'gpg-client' wants to execute PKSIGN --text split-gpg2: 'gpg-client' wants to execute PKSIGN
Do you want to allow this? --timeout 30
[notify-send] split-gpg2: command filtered out
[notify-send] split-gpg2: command PKDECRYPT automatically allowed
```

### Additional information

split-gpg2 reads the usage flags of each key from GnuPG but doesn't check them when a client selects a key ([code at v1.1.16](https://github.com/QubesOS/qubes-app-linux-split-gpg2/blob/7de686c62a7482ccf3773f66441a54c963591964/splitgpg2/__init__.py#L811-L819)). In this test, gpg-agent accepted the signing subkey for decryption.

The example configuration notes that signing and decryption requests "may be indistinguishable for some key types" ([line](https://github.com/QubesOS/qubes-app-linux-split-gpg2/blob/7de686c62a7482ccf3773f66441a54c963591964/qubes-split-gpg2.conf.example#L18)). That holds for one RSA key used for both. With separate subkeys the usage flags tell the two requests apart, and split-gpg2 already reads those flags.

By default the server asks before every request ([default](https://github.com/QubesOS/qubes-app-linux-split-gpg2/blob/7de686c62a7482ccf3773f66441a54c963591964/splitgpg2/__init__.py#L361)). I didn't test that setting, and I tested only RSA keys. The prompt programs were stand-ins because my test qubes have no display.

Proposed fix: QubesOS/qubes-app-linux-split-gpg2#43, with its own test before and after the change.

The fold is the whole log of the run. The five settings after each `qvm-create` are specific to my virtual test machine. The two tracebacks are what the server prints when the stand-in denies the signing prompt. The last two commands count what is left over: each prints 0, and `grep -c` then exits with status 1.

<details><summary>Run log: Qubes OS 4.3.2, split-gpg2 1.1.16-1, a signing request and a decryption request for the signing subkey</summary>

```text
# 2026-12-14T21:01:39Z boot_id bc0c5942-3438-4f30-a797-90a308f0e0b7
$ cat /etc/qubes-release
Qubes release 4.3.2 (R4.3)
$ rpm -q qubes-core-dom0 qubes-core-qrexec-dom0
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64

# Two qubes. The five settings after each qvm-create are what this virtual test machine needs to start qubes.
$ qvm-create --class AppVM --template fedora-44-xfce --label red gpg-server
$ qvm-prefs gpg-server guivm ''
$ qvm-prefs gpg-server memory 600
$ qvm-prefs gpg-server maxmem 1000
$ qvm-prefs gpg-server qrexec_timeout 1200
$ qvm-prefs gpg-server kernelopts 'swiotlb=2048 xen_scrub_pages=0'
$ qvm-create --class AppVM --template fedora-44-xfce --label red gpg-client
$ qvm-prefs gpg-client guivm ''
$ qvm-prefs gpg-client memory 600
$ qvm-prefs gpg-client maxmem 1000
$ qvm-prefs gpg-client qrexec_timeout 1200
$ qvm-prefs gpg-client kernelopts 'swiotlb=2048 xen_scrub_pages=0'
$ qvm-start gpg-server gpg-client

# Server: split-gpg2 from the Qubes repository, then the test key, the configuration and the logging prompt programs
$ qvm-run -q -p -u root gpg-server 'timeout 900 dnf -y -q install split-gpg2 > /tmp/dnf.log 2>&1; echo dnf exit status: $?; rpm -q split-gpg2 gnupg2'
dnf exit status: 0
split-gpg2-1.1.16-1.fc44.noarch
gnupg2-2.4.9-16.fc44.x86_64
$ qvm-run -q -p gpg-server 'cat > server-setup.sh' < /tmp/gpg-test/server-setup.sh
$ qvm-run -q -p gpg-server 'bash server-setup.sh'
gpg: checking the trustdb
gpg: marginals needed: 3  completes needed: 1  trust model: pgp
gpg: depth: 0  valid:   1  signed:   0  trust: 0-, 0q, 0n, 0m, 0f, 1u
sec:u:2048:1:D5FACF82F994F15B:1797282191:::u:::cESC:::+:::23::0:
fpr:::::::::8E7C5AF49D514BCFEB2215C8D5FACF82F994F15B:
grp:::::::::DB20DCC8DE16F6223B9CACB2BAED0A98AF0B5033:
uid:u::::1797282191::3EE91FCB458E1E5BDFB0FD5695AB337DA1D2CD63::Test Key <test@example.org>::::::::::0:
ssb:u:2048:1:7443673DA5C00479:1797282191::::::s:::+:::23:
fpr:::::::::B64FDB771FEF3467767B48257443673DA5C00479:
grp:::::::::EE532C57D6EEC76E973BBD118E72749AABAB9669:
ssb:u:2048:1:AD299F89E67CBB69:1797282192::::::e:::+:::23:
fpr:::::::::CFF411ACEA3DA5F389452D75AD299F89E67CBB69:
grp:::::::::1E2EA555BCD3DDD1B3B132100E658FFED82DF57E:
$ qvm-run -q -p gpg-server 'cat .config/qubes-split-gpg2/qubes-split-gpg2.conf'
[DEFAULT]
pkdecrypt_autoaccept = yes
pksign_autoaccept = no

# dom0: policy for the test
$ echo 'qubes.Gpg2 * gpg-client gpg-server allow' > /etc/qubes/policy.d/30-gpg2-test.policy

# Client: the two files that the probe reads, then the probe
$ qvm-run -q -p gpg-server 'cat keys-colons.txt' | qvm-run -q -p gpg-client 'cat > keys-colons.txt'
$ qvm-run -q -p gpg-server 'cat sign-subkey.pub' | qvm-run -q -p gpg-client 'cat > sign-subkey.pub'
$ qvm-run -q -p gpg-client 'cat > probe.py' < /tmp/gpg-test/probe.py
$ qvm-run -q -p gpg-client 'python3 -u probe.py gpg-server keys-colons.txt sign-subkey.pub 2>&1'
keygrip of the signing subkey: EE532C57D6EEC76E973BBD118E72749AABAB9669

== Request 1: sign with the signing subkey (SIGKEY, SETHASH, PKSIGN)
  > SIGKEY EE532C57D6EEC76E973BBD118E72749AABAB9669
  < OK
  > SETHASH 8 F9CB9720D9FA73A10FD9B847C83C33F35AAB5DEB3A00A534EE5E07629A4B9D86
  < OK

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
  > PKSIGN
  < ERR 67109888 Command filtered by split-gpg2.
RESULT 1: no signature returned
command filtered out; Closing!

== Request 2: decrypt with the signing subkey (SETKEY, PKDECRYPT)
  > SETKEY EE532C57D6EEC76E973BBD118E72749AABAB9669
  < OK
  > PKDECRYPT
  < S INQUIRE_MAXLEN 4096 | INQUIRE CIPHERTEXT
  > D <283 bytes: the padded digest as RSA ciphertext> END
  < D <binary data> | OK
RESULT 2: the server returned 256 bytes; they are a valid RSA signature (PKCS#1 v1.5, SHA-256) of the test message by the signing subkey: True

# Server: every prompt that split-gpg2 asked for or announced during the two requests
$ qvm-run -q -p gpg-server 'cat prompts.log'
[zenity, answered no] --question --title split-gpg2: 'gpg-client' wants to execute PKSIGN --text split-gpg2: 'gpg-client' wants to execute PKSIGN
Do you want to allow this? --timeout 30
[notify-send] split-gpg2: command filtered out
[notify-send] split-gpg2: command PKDECRYPT automatically allowed

# Clean-up
$ rm -f /etc/qubes/policy.d/30-gpg2-test.policy
$ qvm-shutdown -q --wait --timeout 120 gpg-client gpg-server
$ qvm-remove -q -f gpg-client gpg-server
$ qvm-ls --raw-list | grep -c '^gpg-'
0
[rc=1]
$ ls /etc/qubes/policy.d/ | grep -c gpg2-test
0
[rc=1]
# 2026-12-14T21:03:25Z end
```

</details>

Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5 and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5, title by Gemini 4 Carbon.

Written with AI assistance.
