"""Benign live check in a Qubes 4.3.2 dom0 (nothing is changed, nothing crashes):
1. the installed qubesmanager Template.description, given a description with a data: URL SVG,
   makes a QLabel decode that SVG (the label grows by the image size);
2. dom0's Pango accepts font_features and letter_spacing span attributes from markup."""
import base64
import os
import sys

os.environ['QT_QPA_PLATFORM'] = 'offscreen'

import cairo
import gi
from PyQt6.QtCore import QT_VERSION_STR
from PyQt6.QtGui import QImageReader
from PyQt6.QtWidgets import QApplication, QLabel

gi.require_version('Pango', '1.0')
gi.require_version('PangoCairo', '1.0')
from gi.repository import Pango, PangoCairo

app = QApplication(sys.argv[:1])
from qubesmanager.qvm_template_gui import Template

SVG = (b'<svg xmlns="http://www.w3.org/2000/svg" width="123" height="77">'
       b'<rect width="123" height="77" fill="#3a7"/></svg>')


def entry(description):
    return {'status': 'available', 'name': 'debian-13-xfce', 'buildtime': '2026-11-01 10:00:00',
            'installtime': '', 'epoch': '0', 'version': '4.3.0', 'release': '202611010000',
            'reponame': 'qubes-templates-itl', 'size': '1048576000', 'license': 'GPLv3+',
            'description': description}


print('qt', QT_VERSION_STR, 'svg plugin', b'svg' in [bytes(f) for f in QImageReader.supportedImageFormats()])
for name, description in [
        ('plain-description', 'Debian 13 template.'),
        ('data-url-svg-description',
         '<img src="data:image/svg+xml;base64,' + base64.b64encode(SVG).decode() + '">')]:
    label = QLabel()
    label.setText(Template(entry(description)).description)
    hint = label.sizeHint()
    print(name, 'QLabel sizeHint', hint.width(), hint.height())

markup = '?******: <span font_features="kern=1" letter_spacing="1024">bench</span> unknown'
ok, attrs, text, _accel = Pango.parse_markup(markup, -1, '\0')
types = []
iterator = attrs.get_iterator()
while True:
    for attr in iterator.get_attrs():
        types.append(attr.klass.type.value_nick)
    if not iterator.next():
        break
layout = PangoCairo.create_layout(cairo.Context(cairo.ImageSurface(cairo.FORMAT_ARGB32, 8, 8)))
layout.set_text(text, -1)
layout.set_attributes(attrs)
print('pango', Pango.version_string(), 'parsed', ok, 'attr types', sorted(set(types)),
      'pixel size', layout.get_pixel_size())
