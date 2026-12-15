import asyncio, shutil, subprocess
from splitgpg2.test_server import TC_Server as _Base

class HiddenRecipient(_Base):
    def test_hidden(self) -> None:
        fpr, _ = self.generate_key('RSA', 'RSA', 2048, 2048, client=False)
        shutil.copy(self.gpg_dir.name + '/server/pubring.kbx', self.gpg_dir.name + '/pubring.kbx')
        p = self.loop.run_until_complete(asyncio.create_subprocess_exec(
            'gpg', '--trust-model', 'always', '--throw-keyids', '-r', fpr.decode(), '--encrypt',
            '--output', self.gpg_dir.name + '/encrypted', '-', env=self.test_environ,
            stdin=subprocess.PIPE, stderr=subprocess.PIPE, stdout=subprocess.PIPE))
        out, err = self.loop.run_until_complete(p.communicate(b'Data to encrypt'))
        self.assertEqual(p.returncode, 0, err)
        p = self.loop.run_until_complete(asyncio.create_subprocess_exec(
            'gpg', '--decrypt', self.gpg_dir.name + '/encrypted', env=self.test_environ,
            stderr=subprocess.PIPE, stdout=subprocess.PIPE))
        out, err = self.loop.run_until_complete(p.communicate())
        print('RESULT decrypt exit', p.returncode, 'stdout', out, 'stderr', err.decode())
        print('RESULT request_timer calls', self.request_timer_mock.call_args_list)
