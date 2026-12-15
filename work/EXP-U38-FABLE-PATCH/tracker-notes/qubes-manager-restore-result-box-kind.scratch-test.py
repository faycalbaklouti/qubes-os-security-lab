import logging
from unittest import mock

import pytest
from qubesadmin import exc
from qubesmanager import restore


@pytest.fixture
def restore_dlg(qapp, test_qubes_app):
    logger = logging.getLogger('qubesadmin.backup')
    handlers, level = logger.handlers[:], logger.level
    with mock.patch('sys.argv', ['qubes-backup-restore']):
        dlg = restore.RestoreVMsWindow(qapp, test_qubes_app)
    dlg.show()
    yield dlg
    dlg.close()
    logger.handlers[:] = handlers
    logger.setLevel(level)


@pytest.mark.parametrize('text', ['tar: read error', 'tar: read was not successful'])
def test_box_kind(restore_dlg, text, capsys):
    backup_restore = mock.Mock()
    backup_restore.restore_do.side_effect = exc.QubesException(text)
    restore_dlg.thread = restore.RestoreThread(backup_restore, {})
    restore_dlg.thread.run()
    with mock.patch('PyQt6.QtWidgets.QMessageBox.warning') as warning, \
            mock.patch('PyQt6.QtWidgets.QMessageBox.information') as information:
        restore_dlg.thread_finished()
    with capsys.disabled():
        print('\nRESULT error text %r: warning box calls %d, information box calls %d'
              % (text, warning.call_count, information.call_count))
