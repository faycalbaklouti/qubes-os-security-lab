# Context for the council on QubesOS/qubes-app-linux-split-gpg2#43 (revision)

Repository `main` is `c72f19ce` (unchanged since the PR was opened). PR head `e1983c03`: `git diff --shortstat main...pr43` = `2 files changed, 403 insertions(+), 14 deletions(-)` (`splitgpg2/__init__.py` 93+/14-, new `splitgpg2/test_key_usage.py` 310+). The PR diff is the other context file. There is no review and no maintainer comment on the PR or on QubesOS/qubes-issues#11366.

## 1. Base code (`splitgpg2/__init__.py` at `main`, line numbers as on `main`)

Error codes and `Filtered`:
```python
  90  class GPGErrorCode:
  91      # see gpg-error.h
  92      SOURCE_SHIFT = 24
  93      SOURCE_GPGAGENT = 4
  94      ERR_USER_1 = 1024
  95      ERR_NO_SCDAEMON = 119
  96      ERR_ASS_UNKNOWN_CMD = 275
  97  
  98      UnknownIPCCommand = SOURCE_GPGAGENT << SOURCE_SHIFT | ERR_ASS_UNKNOWN_CMD
  99      NoSCDaemon = SOURCE_GPGAGENT << SOURCE_SHIFT | ERR_NO_SCDAEMON
 100  
 101  
 102  class StartFailed(Exception):
 103      pass
 104  
 105  
 106  class GetSocketPathFailed(Exception):
 107      pass
 108  
 109  
 110  class ProtocolError(Exception):
 111      pass
 112  
 113  
 114  class Filtered(Exception):
 115      gpg_message = "Command filtered by split-gpg2."
 116      code = (GPGErrorCode.SOURCE_GPGAGENT << GPGErrorCode.SOURCE_SHIFT |
 117              GPGErrorCode.ERR_USER_1)
```

Refusal path (`Filtered` closes the connection):
```python
 507      def close_on_filtered_error(self, e: Filtered) -> None:
 508          self.log.exception(e)
 509          self.notify('command filtered out')
 510          self.client_write('ERR {} {}\n'.format(e.code, e.gpg_message).encode())
 511          # Break handling since we aren't sure that clients handle the error
 512          # correctly. This makes the filtering easier to implement and
 513          # we ensure that a client does not wrongly assumes that a command
 514          # was successful while is was indeed filtered out.
 515          self.close('command filtered out')
 516  
 517      async def handle_command(self) -> None:
 518          try:
 519              untrusted_line = await self.read_one_line_from_client()
 520              if not untrusted_line:
 521                  # EOF
 522                  return
 523  
 524              untrusted_cmd, untrusted_args = extract_args(untrusted_line)
 525              try:
 526                  command = self.commands[untrusted_cmd]
 527              except KeyError as e:
 528                  raise Filtered from e
 529              await command(untrusted_args=untrusted_args)
 530          except Filtered as e:
 531              self.log.exception(e)
 532              self.close_on_filtered_error(e)
 533          except BaseException as e:  # pylint: disable=broad-except
 534              self.log.exception(e)
 535              self.close('error')
```

Key selection and the existing lookup:
```python
 811      async def command_SIGKEY(self, untrusted_args: Optional[bytes]) -> None:
 812          args = self.verify_keygrip_arguments(1, 1, untrusted_args, False)
 813          await self.send_agent_command(b'SIGKEY', args)
 814          await self.setkeydesc(args)
 815  
 816      async def command_SETKEY(self, untrusted_args: Optional[bytes]) -> None:
 817          args = self.verify_keygrip_arguments(1, 1, untrusted_args, False)
 818          await self.send_agent_command(b'SETKEY', args)
 819          await self.setkeydesc(args)
 820  
 821      async def setkeydesc(self, keygrip: bytes) -> None:
 822          key: Union[KeyInfo, SubKeyInfo]
 823          info = self.keygrip_map.get(keygrip)
 824          if info is None:
 825              self.update_keygrip_map()
 826              info = self.keygrip_map.get(keygrip)
 827  
 828          if info is None:
 829              if not self.allow_keygen:
 830                  raise Filtered
 831              desc = b'Keygrip: ' + keygrip
 832          else:
 833              if isinstance(info, SubKeyInfo):
 834                  key = info.key
 835                  subkey_desc = b'\nSubkey Fingerprint: %s' % info.fingerprint
 836              else:
 837                  key = info
 838                  subkey_desc = b''
 839              assert key is not None, 'no key?'
 840  
 841              desc = b'%s\nFingerprint: %s%s' % (
 842                      (b'UID: ' + key.first_uid.split(b'\n')[0])
 843                      if key.first_uid is not None
 844                      else b'',
 845                      key.fingerprint,
 846                      subkey_desc)
 847  
 848          assert self.agent_writer is not None, "no writer?"
 849          self.agent_write(b'SETKEYDESC %s\n' % self.percent_plus_escape(desc), self.agent_writer)
 850  
 851          assert self.agent_reader is not None
 852          untrusted_line = await self.agent_reader.readline()
 853          untrusted_line = untrusted_line.rstrip(b'\n')
 854          self.log_io('A >>>', untrusted_line)
 855          if untrusted_line != b'OK':
 856              raise ProtocolError('SETKEYDESC failed')
 857  
```

Operations that use the selected key, and the existing error reply that keeps gpg's search going:
```python
 950      async def command_PKDECRYPT(self, untrusted_args: Optional[bytes]) -> None:
 951          if untrusted_args is not None:
 952              raise Filtered
 953          self.request_timer('PKDECRYPT')
 954          await self.send_agent_command(b'PKDECRYPT', None)
...
 981      async def command_PKSIGN(self, untrusted_args: Optional[bytes]) -> None:
 982          if untrusted_args is not None:
 983              if not untrusted_args.startswith(b'-- '):
 984                  raise Filtered
 985              if self.cache_nonce_regex.match(untrusted_args[3:]) is None:
 986                  raise Filtered
 987          args = untrusted_args
 988  
 989          self.request_timer('PKSIGN')
 990  
 991          # String checked to be '-- ' followed by a cache nonce
 992          await self.send_agent_command(b'PKSIGN', args)
...
1008      async def command_SCD(self, untrusted_args: Optional[bytes]) -> None:
1009          # We don't support smartcard daemon commands, but fake enough that the
1010          # search for a default key doesn't fail.
1011  
1012          if untrusted_args not in (b'SERIALNO openpgp', b'SERIALNO'):
1013              raise Filtered
1014  
1015          self.fake_respond(
1016              b'ERR %d No SmartCard daemon' % GPGErrorCode.NoSCDaemon)
```

`BaseKeyInfo.capabilities` is field 12 of `gpg --list-secret-keys --with-colons` (`update_keygrip_map()`):
```python
 132  class BaseKeyInfo:
 133      """
 134      Base class for KeyInfo and SubKeyInfo.  Do not use as a type for variables;
 135      use ``Union[KeyInfo, SubKeyInfo]`` instead.
 136      """
 137      fingerprint: Optional[bytes]
 138      keygrip: Optional[bytes]
 139      capabilities: bytes
 140      __slots__ = ('fingerprint', 'keygrip', 'capabilities')
 141      def __init__(self, capabilities: bytes) -> None:
 142          self.fingerprint = None
 143          self.keygrip = None
 144          self.capabilities = capabilities
 145  
 146  class SubKeyInfo(BaseKeyInfo):
 147      key: 'KeyInfo'
 148      __slots__ = ('key',)
 149      def __init__(self, capabilities: bytes, key: 'KeyInfo'):
 150          super().__init__(capabilities)
 151          self.key = key
 152  
 153  class KeyInfo(BaseKeyInfo):
 154      subkeys: List[SubKeyInfo]
 155      first_uid: Optional[bytes]
 156      __slots__ = ('subkeys', 'first_uid')
 157      def __init__(self, capabilities: bytes):
 158          super().__init__(capabilities)
 159          self.first_uid = None
 160          self.subkeys = []
 161  
...
 891      def update_keygrip_map(self) -> None:
 892          out = subprocess.check_output([
 893              'gpg', *self.homedir_opts(), '--list-secret-keys', '--with-colons'
 894          ])
 895          keys: List[KeyInfo] = []
 896          primary_key: Optional[KeyInfo] = None
 897          subkey: Optional[SubKeyInfo] = None
 898          for line in out.split(b"\n"):
 899              fields = line.split(b":")
 900              if fields[0] in [b"sec", b"ssb", b""]:
 901                  if subkey is not None:
 902                      assert primary_key is not None, 'bad output from GnuPG'
 903                      subkey.key = primary_key
 904                      primary_key.subkeys.append(subkey)
 905                      subkey = None
 906              if fields[0] in [b"sec", b""] and primary_key is not None:
 907                  keys.append(primary_key)
 908              if fields[0] == b"sec":
 909                  primary_key = KeyInfo(fields[11])
 910              elif fields[0] == b"ssb":
 911                  assert primary_key is not None, 'subkey before primary key?'
 912                  subkey = SubKeyInfo(fields[11], primary_key)
```

## 2. gpg-agent: one key slot per connection (GnuPG STABLE-BRANCH-2-4 `agent/command.c`; 2.2 is the same)

```c
static gpg_error_t
reset_notify (assuan_context_t ctx, char *line)
{
  ctrl_t ctrl = assuan_get_pointer (ctx);

  (void) line;

  memset (ctrl->keygrip, 0, 20);
  ctrl->have_keygrip = 0;
  ctrl->digest.valuelen = 0;
  xfree (ctrl->digest.data);
  ctrl->digest.data = NULL;

  xfree (ctrl->server_local->keydesc);
  ctrl->server_local->keydesc = NULL;

  clear_nonce_cache (ctrl);

  /* Note that a RESET does not clear the ephemeral store becuase
   * clients are used to issue a RESET on a connection.  */

  return 0;
}

static const char hlp_sigkey[] =
  "SIGKEY <hexstring_with_keygrip>\n"
  "SETKEY <hexstring_with_keygrip>\n"
  "\n"
  "Set the  key used for a sign or decrypt operation.";
static gpg_error_t
cmd_sigkey (assuan_context_t ctx, char *line)
{
  int rc;
  ctrl_t ctrl = assuan_get_pointer (ctx);

  rc = parse_keygrip (ctx, line, ctrl->keygrip);
  if (rc)
    return rc;
  ctrl->have_keygrip = 1;
  return 0;
}
```
Command table: `{ "SIGKEY", cmd_sigkey, hlp_sigkey }, { "SETKEY", cmd_sigkey, hlp_sigkey },` (lines 4304-4305). `grep -n "ctrl->keygrip\|have_keygrip" agent/command.c` finds only `reset_notify()` and `cmd_sigkey()` as writers.

## 3. gpg: hidden recipients (GnuPG STABLE-BRANCH-2-4 `g10/pubkey-enc.c`, `get_session_key()`)

```c
  while (search_for_secret_keys)
    {
      sk = xmalloc_clear (sizeof *sk);
      err = enum_secret_keys (ctrl, &enum_context, sk);
      if (err)
        break;

      /* Check compliance.  */
      if (! gnupg_pk_is_allowed (opt.compliance, PK_USE_DECRYPTION,
                                 sk->pubkey_algo, 0,
                                 sk->pkey, nbits_from_pk (sk), NULL))
        {
          log_info (_("key %s is not suitable for decryption"
                      " in %s mode\n"),
                    keystr_from_pk (sk),
                    gnupg_compliance_option_string (opt.compliance));
          continue;
        }

      /* FIXME: The list needs to be sorted so that we try the keys in
       * an appropriate order.  For example:
       * - On-disk keys w/o protection
       * - On-disk keys with a cached passphrase
       * - On-card keys of an active card
       * - On-disk keys with protection
       * - On-card keys from cards which are not plugged it.  Here a
       *   cancel-all button should stop asking for other cards.
       * Without any anonymous keys the sorting can be skipped.
       */
      for (k = list; k; k = k->next)
        {
          if (!(k->pubkey_algo == PUBKEY_ALGO_ELGAMAL_E
                || k->pubkey_algo == PUBKEY_ALGO_ECDH
                || k->pubkey_algo == PUBKEY_ALGO_RSA
                || k->pubkey_algo == PUBKEY_ALGO_RSA_E
                || k->pubkey_algo == PUBKEY_ALGO_ELGAMAL))
            continue;

          if (openpgp_pk_test_algo2 (k->pubkey_algo, PUBKEY_USAGE_ENC))
            continue;

          if (sk->pubkey_algo != k->pubkey_algo)
            continue;

          keyid_from_pk (sk, keyid);

          if (!k->keyid[0] && !k->keyid[1])
            {
              if (opt.skip_hidden_recipients)
                continue;

              if (!opt.quiet)
                log_info (_("anonymous recipient; trying secret key %s ...\n"),
                          keystr (keyid));
            }
          else if (opt.try_all_secrets
                   || (k->keyid[0] == keyid[0] && k->keyid[1] == keyid[1]))
            {
              if (!opt.quiet && !(sk->pubkey_usage & PUBKEY_USAGE_XENC_MASK))
                log_info (_("used key is not marked for encryption use.\n"));
            }
          else
            continue;

          err = get_it (ctrl, k, dek, sk, keyid);
          k->result = err;
          if (!err)
            {
              if (!opt.quiet && !k->keyid[0] && !k->keyid[1])
                {
                  log_info (_("okay, we are the anonymous recipient.\n"));
                  if (!(sk->pubkey_usage & PUBKEY_USAGE_XENC_MASK))
                    log_info (_("used key is not marked for encryption use.\n")
                              );
                }
              search_for_secret_keys = 0;
              break;
            }
          else if (gpg_err_code (err) == GPG_ERR_FULLY_CANCELED)
            {
              search_for_secret_keys = 0;
              break; /* Don't try any more secret keys.  */
            }
        }
```
GnuPG 2.2 (`STABLE-BRANCH-2-2`) instead skips keys without `PUBKEY_USAGE_ENC` in its anonymous-recipient loop:
```c
  else  /* Anonymous receiver: Try all available secret keys.  */
    {
      void *enum_context = NULL;
      u32 keyid[2];

      for (;;)
        {
          sk = xmalloc_clear (sizeof *sk);
          rc = enum_secret_keys (ctrl, &enum_context, sk);
          if (rc)
            {
              sk = NULL;  /* enum_secret_keys turns SK into a shallow copy! */
              rc = GPG_ERR_NO_SECKEY;
              break;
            }
          if (sk->pubkey_algo != k->pubkey_algo)
            continue;
          if (!(sk->pubkey_usage & PUBKEY_USAGE_ENC))
            continue;
          keyid_from_pk (sk, keyid);
          if (!opt.quiet)
```

## 4. Measured on `main` (gpg 2.4.4, the repository's `TC_Server` fixture, RSA 2048 [SC] primary plus RSA 2048 [E] subkey, message encrypted with `--throw-keyids`)

```
RESULT gpg stderr: gpg: encrypted with RSA key, ID 0000000000000000
gpg: anonymous recipient; trying secret key 926A3EA086B86CFF ...
gpg: anonymous recipient; trying secret key A2A77D6CA0FD989D ...
gpg: okay, we are the anonymous recipient.
RESULT request_timer calls: [call('PKDECRYPT'), call('PKDECRYPT')]
RESULT commands split-gpg2 sent to the agent: RESET GETINFO OPTION HAVEKEY RESET SETKEY SETKEYDESC PKDECRYPT D END RESET SETKEY SETKEYDESC PKDECRYPT D END
```
So on `main` gpg selects the [SC] primary and sends PKDECRYPT before it tries the [E] subkey; split-gpg2 forwards both, and the agent runs a raw private-key operation with the signing key each time.

## 5. The 12 Dec end-to-end result (Qubes OS 4.3.2, Fedora 44 qubes, gnupg2 2.4.9, over real qrexec, `pkdecrypt_autoaccept = yes`, `pksign_autoaccept = no`)

On `main`: `SETKEY <[S]>; PKDECRYPT` returned 257 bytes that verify as a PKCS#1 v1.5 SHA-256 signature of an unapproved message by the [S] subkey, with no PKSIGN prompt (only "command PKDECRYPT automatically allowed"). With the PR head all three sequences were refused. Proof folder: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/cc5270ef7a6f99666c54e84cf9bf13555341dbfc/proofs/QubesOS__qubes-app-linux-split-gpg2__43

## 6. Repository conventions (from the repository guide, measured on its history)

Tests: `TC_Server` unit tests in `splitgpg2/test_server.py` named `test_NNN_what` that drive the real server against a temporary gpg home; `generate_key(..., client=False)` creates a key in the server's home; `test_013`/`test_014` drive raw Assuan over `self.socket_path`. CI: `./run-tests.sh --coverage`, `pylint splitgpg2` (10.00 on main), `mypy --strict splitgpg2`. Style: not black-formatted, single quotes, 100 columns. Commits: subject median 41 characters, p90 58; subjects without a prefix are capitalised; body explains why; issue line `Fixes QubesOS/qubes-issues#N` or bare `QubesOS/qubes-issues#N`.
