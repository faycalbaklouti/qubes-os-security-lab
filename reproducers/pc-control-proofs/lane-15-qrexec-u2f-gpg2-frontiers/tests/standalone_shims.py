import email.message
"""Clean-clone fallback shims when optional PyQt6 / fido2 / qubesadmin dist-info are absent."""
import importlib.metadata
import sys
import types
from pathlib import Path


def install_clean_clone_fallbacks(vendor_dir: Path) -> None:
    deps_dir = vendor_dir / "_deps"
    try:
        import fido2  # noqa: F401
    except ModuleNotFoundError:
        if deps_dir.is_dir() and str(deps_dir) not in sys.path:
            sys.path.append(str(deps_dir))

    orig_metadata = importlib.metadata.metadata

    def _safe_metadata(name: str):
        try:
            return orig_metadata(name)
        except importlib.metadata.PackageNotFoundError:
            if name in ("qubesadmin", "qubes", "qrexec", "qubesmanager"):
                msg = email.message.Message()
                for k, v in (("Name", name), ("Version", "4.3.36"), ("Summary", name), ("Author", "Qubes OS"), ("Author-email", "qubes@qubes-os.org"), ("License", "LGPL-2.1-or-later"), ("Home-page", "https://www.qubes-os.org")):
                    msg[k] = v
                return msg
            raise

    importlib.metadata.metadata = _safe_metadata

    try:
        import PyQt6  # noqa: F401
    except ModuleNotFoundError:
        class _DummyQtBase:
            def __init__(self, *args, **kwargs):
                pass
            def __getattr__(self, _name):
                return _DummyQtBase()
            def __call__(self, *args, **kwargs):
                return _DummyQtBase()
            def isValid(self):
                return False

        def _pyqt_signal(*args, **kwargs):
            return _DummyQtBase()

        qtcore = types.ModuleType("PyQt6.QtCore")
        qtcore.QObject = _DummyQtBase
        qtcore.QAbstractItemModel = _DummyQtBase
        qtcore.QAbstractTableModel = _DummyQtBase
        qtcore.QModelIndex = _DummyQtBase
        qtcore.QRegularExpression = _DummyQtBase
        qtcore.QEvent = _DummyQtBase
        qtcore.QTranslator = _DummyQtBase
        qtcore.QLocale = _DummyQtBase
        qtcore.Qt = _DummyQtBase()
        qtcore.pyqtSignal = _pyqt_signal
        qtcore.pyqtSlot = lambda *a, **kw: (lambda fn: fn)

        class _QCoreApp(_DummyQtBase):
            @staticmethod
            def translate(_ctx, text, *_args):
                return text

        qtcore.QCoreApplication = _QCoreApp

        qtgui = types.ModuleType("PyQt6.QtGui")
        for attr in ("QIcon", "QImage", "QClipboard", "QRegularExpressionValidator", "QStandardItemModel", "QStandardItem", "QAction", "QColor", "QBrush", "QFont"):
            setattr(qtgui, attr, _DummyQtBase)

        qtwidgets = types.ModuleType("PyQt6.QtWidgets")
        for attr in ("QDialog", "QWidget", "QMainWindow", "QMessageBox", "QComboBox", "QDialogButtonBox", "QSpinBox", "QToolBar", "QApplication", "QAbstractButton", "QWizard", "QPushButton", "QLabel", "QCheckBox", "QLineEdit"):
            setattr(qtwidgets, attr, _DummyQtBase)

        pyqt6 = types.ModuleType("PyQt6")
        pyqt6.QtCore = qtcore
        pyqt6.QtGui = qtgui
        pyqt6.QtWidgets = qtwidgets
        sys.modules["PyQt6"] = pyqt6
        sys.modules["PyQt6.QtCore"] = qtcore
        sys.modules["PyQt6.QtGui"] = qtgui
        sys.modules["PyQt6.QtWidgets"] = qtwidgets

    try:
        import qasync  # noqa: F401
    except ModuleNotFoundError:
        qa = types.ModuleType("qasync")
        qa.asyncSlot = lambda *a, **kw: (lambda fn: fn)
        qa.asyncClose = lambda fn: fn
        qa.QEventLoop = object
        sys.modules["qasync"] = qa
