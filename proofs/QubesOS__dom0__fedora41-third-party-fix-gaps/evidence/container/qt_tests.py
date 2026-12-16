"""Feed upstream qtsvg regression inputs to Qt 6.8.3, directly and through a QLabel rich-text
data: URL built the way qubesmanager/qvm_template_gui.py builds Template.description."""
import base64
import os
import sys

os.environ.setdefault('QT_QPA_PLATFORM', 'offscreen')

from PyQt6.QtCore import QByteArray, QT_VERSION_STR
from PyQt6.QtGui import QImage, QImageReader, QPainter
from PyQt6.QtSvg import QSvgRenderer
from PyQt6.QtWidgets import QApplication, QLabel

INPUTS = {
    'benign-123x77': b'<svg xmlns="http://www.w3.org/2000/svg" width="123" height="77">'
                     b'<rect width="123" height="77" fill="#3a7"/></svg>',
    'cve-2025-10729-misplaced-pattern': b'<svg>\n<text><pattern id="ptn" width="4" height="4"/></text>\n'
                                        b'<g fill="url(#ptn) "/>\n</svg>',
    'cve-2025-10728-recursive-pattern': b'<svg><pattern id="pattern" width="4" height="4"\nfill="url(#pattern) ">\n'
                                        b'<rect width="2" height="2" fill=" "/></pattern>\n'
                                        b'<rect width="2" height="2" fill="url(#pattern) "/>\n</svg>',
    'cve-2025-10728-cyclic-from-parent': b'<svg stroke="url(#c)"><pattern height="2" width="4" id="c"/>'
                                         b'<path stroke="#F00" d="v2"/></svg>',
    'cve-2026-6210-line-as-marker': b'<svg><line x1="4" id="lledr" marker-end="url(#lledr)" stroke="#00f"/></svg>',
}

mode, name = sys.argv[1], sys.argv[2]
app = QApplication(sys.argv[:1])
svg = INPUTS[name]
print('qt', QT_VERSION_STR, 'svg-plugin', b'svg' in [bytes(f) for f in QImageReader.supportedImageFormats()],
      flush=True)
if mode == 'direct':
    renderer = QSvgRenderer(QByteArray(svg))
    image = QImage(20, 20, QImage.Format.Format_ARGB32_Premultiplied)
    image.fill(0)
    painter = QPainter(image)
    renderer.render(painter)
    painter.end()
    print('direct render returned, valid =', renderer.isValid(), flush=True)
elif mode == 'label':
    description = '<img src="data:image/svg+xml;base64,' + base64.b64encode(svg).decode() + '">'
    text = '<b>Template name:</b> t<br>' + description
    label = QLabel()
    label.setText(text)
    hint = label.sizeHint()
    label.grab()
    print('label sizeHint', hint.width(), hint.height(), flush=True)
elif mode == 'label-control':
    label = QLabel()
    label.setText('<b>Template name:</b> t<br>')
    hint = label.sizeHint()
    print('label sizeHint', hint.width(), hint.height(), flush=True)
