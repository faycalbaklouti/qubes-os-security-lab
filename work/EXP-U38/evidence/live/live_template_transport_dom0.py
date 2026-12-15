"""Benign live check in a Qubes 4.3.2 dom0. A throwaway qube stands in for the UpdateVM for one
qvm-template call; its qubes.TemplateSearch answer carries descriptions with a benign data: URL PDF
and SVG. This runs the same qvm-template command as qvm-template-gui (plus --updatevm), builds the
installed qubesmanager Template objects from the JSON and shows Template.description in a QLabel,
as template_selected() does. Nothing in dom0 is changed."""
import json
import os
import subprocess
import sys

os.environ['QT_QPA_PLATFORM'] = 'offscreen'

from PyQt6.QtCore import QT_VERSION_STR
from PyQt6.QtGui import QImageReader
from PyQt6.QtWidgets import QApplication, QLabel

UPDATEVM = sys.argv[1]
cmd = ['qvm-template', '--updatevm', UPDATEVM, 'info', '--machine-readable-json', '--installed',
       '--available', '--upgrades', '--extras']
print('$', ' '.join(cmd), flush=True)
proc = subprocess.run(cmd, capture_output=True, check=False)
print('exit', proc.returncode, 'stderr', proc.stderr.decode('ascii', 'replace')[:300], flush=True)
data = json.loads(proc.stdout.decode('ASCII'))
app = QApplication(sys.argv[:1])
from qubesmanager.qvm_template_gui import Template

print('qt', QT_VERSION_STR, 'image formats', sorted(bytes(f).decode() for f in QImageReader.supportedImageFormats()),
      flush=True)
for entry in data.get('available', []):
    if not entry['name'].startswith('exp-u38-'):
        continue
    entry = dict(entry, status='available')
    desc = entry['description']
    print('entry', entry['name'], 'repo', entry['reponame'], 'description chars', len(desc),
          'starts', repr(desc[:60]), flush=True)
    template = Template(entry)
    for label_name, text in [('without-image', template.description.split('<img')[0]),
                             ('as-shown-by-template_selected', template.description)]:
        label = QLabel()
        label.setText(text)
        hint = label.sizeHint()
        print('  QLabel', label_name, 'sizeHint', hint.width(), hint.height(), flush=True)
