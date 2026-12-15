import json, os, sys
os.environ['QT_QPA_PLATFORM'] = 'offscreen'
from PyQt6.QtWidgets import QApplication, QLabel
app = QApplication(sys.argv[:1])
from qubesmanager.qvm_template_gui import Template
entry = dict(json.load(open(sys.argv[1])), status='available')
label = QLabel()
label.setText(Template(entry).description)
hint = label.sizeHint()
label.grab()
print('QLabel sizeHint', hint.width(), hint.height(), flush=True)
