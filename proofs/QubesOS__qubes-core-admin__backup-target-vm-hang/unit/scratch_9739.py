# uncommitted scratch copy of TC_20.test_030 for branches without TC_20
import asyncio
import itertools
import os
import shutil
import tempfile
import unittest.mock

import qubes.backup
import qubes.exc
import qubes.tests


class TC_20_Scratch(qubes.tests.QubesTestCase):
    def setUp(self):
        super().setUp()
        self.tmpdir = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.tmpdir)
        store = os.path.join(self.tmpdir, "qubes.xml")
        open(store, "w", encoding="ascii").close()
        app = unittest.mock.Mock(store=store, domains=[])
        self.backup = qubes.backup.Backup(
            app, vms_list=[], passphrase="pass", target_dir=self.tmpdir
        )
        for patcher in (
            unittest.mock.patch("qubes.Qubes"),
            unittest.mock.patch.object(
                self.backup, "_prepare_backup_header", self.no_header
            ),
        ):
            patcher.start()
            self.addCleanup(patcher.stop)

    @staticmethod
    async def no_header():
        return ()

    def test_030_write_error_queue_full(self):
        self.backup.target_dir = "/dev/full"

        async def send_files(_files, queue):
            for i in itertools.count():
                name = "chunk.{:03d}".format(i)
                with open(os.path.join(self.backup.tmpdir, name), "wb") as f:
                    f.write(b"x" * 1024)
                await queue.put(name)

        with unittest.mock.patch.object(
            self.backup, "_wrap_and_send_files", send_files
        ):
            with self.assertRaisesRegex(
                qubes.exc.QubesException, "Failed to write the backup"
            ):
                self.loop.run_until_complete(
                    asyncio.wait_for(self.backup.backup_do(), 10)
                )
