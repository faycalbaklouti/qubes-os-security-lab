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
{{FOLD}}
```

</details>

Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5 and Claude Fable 5.2, review by {{CRITICS_NO_OPUS}}, text by Claude Fable 5.2 and Claude Opus 5.5, title by Claude Fable 5.2.

Written with AI assistance.
