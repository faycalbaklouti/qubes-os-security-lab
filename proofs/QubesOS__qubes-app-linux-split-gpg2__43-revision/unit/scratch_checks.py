# Scratch checks for the PR #43 lane, not part of the branch. Copied into a
# tree's splitgpg2/ directory and run there with the TC_Server fixture.
import asyncio
import logging
import shutil
import subprocess
import sys

from splitgpg2.test_server import TC_Server

logging.basicConfig(stream=sys.stderr, level=logging.DEBUG, format='%(message)s')


class Scratch(TC_Server):
    def _client_gpg(self, *args: str, data: bytes = b'') -> 'subprocess.CompletedProcess[bytes]':
        p = self.loop.run_until_complete(asyncio.create_subprocess_exec(
            'gpg', '--batch', '--trust-model', 'always', *args, env=self.test_environ,
            stdin=subprocess.PIPE, stderr=subprocess.PIPE, stdout=subprocess.PIPE))
        out, err = self.loop.run_until_complete(p.communicate(data))
        assert p.returncode is not None
        return subprocess.CompletedProcess(args, p.returncode, out, err)

    def _export_to_client(self) -> None:
        shutil.copy(self.gpg_dir.name + '/server/pubring.kbx', self.gpg_dir.name + '/pubring.kbx')

    def test_hidden_recipient_rsa(self) -> None:
        fpr, _ = self.generate_key('RSA', 'RSA', 2048, 2048, client=False)
        self._export_to_client()
        enc = self._client_gpg('--throw-keyids', '-r', fpr.decode(), '--encrypt',
                               '--output', self.gpg_dir.name + '/enc', '-', data=b'hidden hello')
        self.assertEqual(enc.returncode, 0, enc.stderr)
        dec = self._client_gpg('--decrypt', self.gpg_dir.name + '/enc')
        print('RESULT hidden-recipient decrypt exit', dec.returncode, 'stdout', dec.stdout,
              'stderr', dec.stderr.decode(errors='replace').strip().replace('\n', ' | '))
        print('RESULT request_timer calls', self.request_timer_mock.call_args_list)

    def test_ed25519_signing_subkey(self) -> None:
        uid = 'Ed Subkey <ed@example.org>'
        for args in (['--quick-gen-key', uid, 'ed25519', 'cert', 'never'],):
            subprocess.run(['gpg', '--batch', '--passphrase', ''] + args, check=True, capture_output=True)
        fpr = [l.split(':')[9] for l in subprocess.check_output(
            ['gpg', '--with-colons', '-K', uid]).decode().splitlines() if l.startswith('fpr:')][0]
        for algo, usage in (('ed25519', 'sign'), ('cv25519', 'encr')):
            subprocess.run(['gpg', '--batch', '--passphrase', '', '--quick-add-key', fpr, algo, usage, 'never'],
                           check=True, capture_output=True)
        print('RESULT server listing', subprocess.check_output(
            ['gpg', '--with-colons', '--with-keygrip', '-K', fpr]).decode())
        self._export_to_client()
        sig = self._client_gpg('--local-user', fpr, '--detach-sign', '--output',
                               self.gpg_dir.name + '/sig', '-', data=b'signed by the ed25519 subkey')
        print('RESULT sign exit', sig.returncode, sig.stderr.decode(errors='replace').strip())
        with open(self.gpg_dir.name + '/data', 'wb') as f:
            f.write(b'signed by the ed25519 subkey')
        ver = self._client_gpg('--verify', self.gpg_dir.name + '/sig', self.gpg_dir.name + '/data')
        print('RESULT verify exit', ver.returncode, ver.stderr.decode(errors='replace').strip().replace('\n', ' | '))
        print('RESULT request_timer calls', self.request_timer_mock.call_args_list)
