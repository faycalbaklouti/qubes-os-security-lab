"""Benign check: does a QLabel showing rich text, as qvm_template_gui.py does with
Template.description, decode a PDF given in an <img src="data:..."> URL through Qt's PDF image
plugin (PDFium)? The PDF is a one-page, 144x72 pt green rectangle built here."""
import base64
import os
import sys

os.environ.setdefault('QT_QPA_PLATFORM', 'offscreen')

from PyQt6.QtCore import QBuffer, QByteArray, QIODevice, QT_VERSION_STR
from PyQt6.QtGui import QImage, QImageReader
from PyQt6.QtWidgets import QApplication, QLabel


def benign_pdf():
    content = b'0 0.5 0 rg 0 0 144 72 re f\n'
    objects = [
        b'<< /Type /Catalog /Pages 2 0 R >>',
        b'<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
        b'<< /Type /Page /Parent 2 0 R /MediaBox [0 0 144 72] /Contents 4 0 R /Resources << >> >>',
        b'<< /Length %d >>\nstream\n' % len(content) + content + b'endstream',
    ]
    out = bytearray(b'%PDF-1.4\n')
    offsets = []
    for number, body in enumerate(objects, 1):
        offsets.append(len(out))
        out += b'%d 0 obj\n' % number + body + b'\nendobj\n'
    xref = len(out)
    out += b'xref\n0 %d\n0000000000 65535 f \n' % (len(objects) + 1)
    for offset in offsets:
        out += b'%010d 00000 n \n' % offset
    out += b'trailer\n<< /Size %d /Root 1 0 R >>\nstartxref\n%d\n%%%%EOF\n' % (len(objects) + 1, xref)
    return bytes(out)


mode = sys.argv[1]
app = QApplication(sys.argv[:1])
pdf = benign_pdf()
print('qt', QT_VERSION_STR, 'pdf-plugin', b'pdf' in [bytes(f) for f in QImageReader.supportedImageFormats()],
      'pdf bytes', len(pdf), flush=True)
if mode == 'direct':
    buffer = QBuffer()
    buffer.setData(QByteArray(pdf))
    buffer.open(QIODevice.OpenModeFlag.ReadOnly)
    reader = QImageReader(buffer)
    print('auto-detected format', bytes(reader.format()).decode(), flush=True)
    image = QImage.fromData(pdf)
    print('QImage.fromData null', image.isNull(), 'size', image.width(), image.height(),
          'pixel(10,10)', hex(image.pixel(10, 10)) if not image.isNull() else '-', flush=True)
elif mode in ('label', 'label-control'):
    text = '<b>Template name:</b> t<br>'
    if mode == 'label':
        text += '<img src="data:application/pdf;base64,' + base64.b64encode(pdf).decode() + '">'
    label = QLabel()
    label.setText(text)
    hint = label.sizeHint()
    label.grab()
    print('label sizeHint', hint.width(), hint.height(), flush=True)
