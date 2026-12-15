
import base64, os, subprocess, sys
os.environ['QT_QPA_PLATFORM'] = 'offscreen'
from PyQt6.QtCore import QT_VERSION_STR, Qt
from PyQt6.QtGui import QImageReader
from PyQt6.QtWidgets import QApplication, QLabel, QMessageBox, QTextEdit

BENIGN_SVG = (
    b'<svg xmlns="http://www.w3.org/2000/svg" width="123" height="77">'
    b'<rect width="123" height="77" fill="#3a7"/></svg>'
)
CVE_6210_SVG = b'<svg><line x1="4" id="lledr" marker-end="url(#lledr)" stroke="#00f"/></svg>'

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
    for n, body in enumerate(objects, 1):
        offsets.append(len(out))
        out += b'%d 0 obj\n' % n + body + b'\nendobj\n'
    xref = len(out)
    out += b'xref\n0 %d\n0000000000 65535 f \n' % (len(objects) + 1)
    for off in offsets:
        out += b'%010d 00000 n \n' % off
    out += b'trailer\n<< /Size %d /Root 1 0 R >>\nstartxref\n%d\n%%%%EOF\n' % (len(objects) + 1, xref)
    return bytes(out)

SVG_URL = 'data:image/svg+xml;base64,' + base64.b64encode(BENIGN_SVG).decode()
SVG_6210_URL = 'data:image/svg+xml;base64,' + base64.b64encode(CVE_6210_SVG).decode()
PDF_URL = 'data:application/pdf;base64,' + base64.b64encode(benign_pdf()).decode()

IMG_SVG = f'<img src="{SVG_URL}">'
IMG_6210 = f'<img src="{SVG_6210_URL}">'
IMG_PDF = f'<img src="{PDF_URL}">'

def run_case(case, img):
    app = QApplication(sys.argv[:1])
    if case == 'qvm_template_desc':
        lbl = QLabel()
        lbl.setText('<b>Template name:</b> t<br><br>desc ' + img)
        h = lbl.sizeHint()
        lbl.grab()
        print(f'{case}: sizeHint={h.width()}x{h.height()}', flush=True)
    elif case == 'qvm_template_install_err':
        te = QTextEdit()
        status = f'[Qrexec] {img}\nERROR: failed'
        te.setHtml(status.replace('\n', '<br />') + "<br /><font color='red'>ERROR PERFORMING OPERATION</font>")
        te.resize(300, 200)
        te.grab()
        doc_sz = te.document().size()
        print(f'{case}: docSize={doc_sz.width():.1f}x{doc_sz.height():.1f}', flush=True)
    elif case == 'qvm_template_refresh_err_newline':
        mb = QMessageBox(QMessageBox.Icon.Warning, 'Failed to fetch template list!',
                         'Failed to fetch template list: \n[Qrexec] ' + img)
        mb.adjustSize()
        mb.grab()
        print(f'{case}: sizeHint={mb.sizeHint().width()}x{mb.sizeHint().height()}', flush=True)
    elif case == 'qvm_template_refresh_err_firstline':
        mb = QMessageBox(QMessageBox.Icon.Warning, 'Failed to fetch template list!',
                         'Failed to fetch template list: ' + img)
        mb.adjustSize()
        mb.grab()
        print(f'{case}: sizeHint={mb.sizeHint().width()}x{mb.sizeHint().height()}', flush=True)
    elif case == 'backup_err':
        mb = QMessageBox(QMessageBox.Icon.Warning, 'Backup error',
                         'ERROR: Backup failed: ' + img)
        mb.adjustSize()
        mb.grab()
        print(f'{case}: sizeHint={mb.sizeHint().width()}x{mb.sizeHint().height()}', flush=True)
    elif case == 'restore_header_err':
        mb = QMessageBox(QMessageBox.Icon.Warning, 'Restore error!',
                         'Backup header retrieval failed (exit code 1): ' + img)
        mb.adjustSize()
        mb.grab()
        print(f'{case}: sizeHint={mb.sizeHint().width()}x{mb.sizeHint().height()}', flush=True)
    elif case == 'restore_thread_msg':
        mb = QMessageBox(QMessageBox.Icon.Warning, 'Restore qubes',
                         '<b><font color="red">Finished with errors!</font></b><br />' + img)
        mb.adjustSize()
        mb.grab()
        print(f'{case}: sizeHint={mb.sizeHint().width()}x{mb.sizeHint().height()}', flush=True)
    elif case == 'restore_log_append':
        te = QTextEdit()
        te.append(f'<font color="red">{img}</font>')
        te.resize(300, 200)
        te.grab()
        doc_sz = te.document().size()
        print(f'{case}: docSize={doc_sz.width():.1f}x{doc_sz.height():.1f}', flush=True)
    elif case == 'restore_log_plain_append':
        te = QTextEdit()
        te.append(f'Backup warning: {img}')
        te.resize(300, 200)
        te.grab()
        doc_sz = te.document().size()
        print(f'{case}: docSize={doc_sz.width():.1f}x{doc_sz.height():.1f}', flush=True)

if len(sys.argv) == 3:
    kind_map = {'plain': 'PLAIN', 'svg': IMG_SVG, 'pdf': IMG_PDF, 'cve6210': IMG_6210}
    run_case(sys.argv[1], kind_map[sys.argv[2]])
else:
    cases = [
        'qvm_template_desc',
        'qvm_template_install_err',
        'qvm_template_refresh_err_newline',
        'qvm_template_refresh_err_firstline',
        'backup_err',
        'restore_header_err',
        'restore_thread_msg',
        'restore_log_append',
        'restore_log_plain_append',
    ]
    for c in cases:
        for k in ['plain', 'svg', 'pdf', 'cve6210']:
            p = subprocess.run([sys.executable, __file__, c, k], capture_output=True, text=True, timeout=30)
            out = ' | '.join(l for l in (p.stdout + p.stderr).splitlines() if not l.startswith(('QStandardPaths', 'This plugin')))
            print(f'{c:36s} {k:8s} rc={p.returncode:4d} {out}')
