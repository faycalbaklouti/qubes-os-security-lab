#!/usr/bin/env python3
"""Copy the EXP-U62 run files into the tracker proof folders, scrubbed.

Rules keep the length of every test qube name and marker, so the byte counts recorded in the results files still
match the published captures. Lines are otherwise kept byte for byte. Writes scrub-report.json next to this script.
"""
import json
import os
import re
import sys

SRC = '/srv/lanes/FINDINGS-EXP-U62/src'
DST = '/srv/lanes/FINDINGS-EXP-U62/tracker/proofs'

RULES = [
    (rb"grep -c '\^e2e-exp-u62-ver'", b"grep -c -E '^test-(standalone-sa|template-tmpl)$'", 'leftover-qube count'),
    (rb'grep -c u62 ', b'grep -c testrun-two ', 'leftover-policy count'),
    (rb'e2e-exp-u62-ver-sa', b'test-standalone-sa', 'second-run standalone name'),
    (rb'e2e-exp-u62-ver-tm', b'test-template-tmpl', 'second-run template name'),
    (rb'e2e-exp-u62-ver-"', b'test-standalone-"', 'qube name cut by a preview'),
    (rb'e2e-exp-u62-sa', b'bm-standalone1', 'first-run standalone name'),
    (rb'e2e-exp-u62-tmpl', b'bm-template-tmpl', 'first-run template name'),
    (rb'e2e-exp-u6"', b'bm-standal"', 'qube name cut by a preview'),
    (rb'"xp-u62-tmpl:', b'"mplate-tmpl:', 'qube name cut by a preview'),
    (rb'"2-sa:out:', b'"one1:out:', 'qube name cut by a preview'),
    (rb'# EXP-U62-ver stand-in for', b'# Stand-in for', 'audit working name'),
    (rb'Written independently of the EXP-U62 harness\.', b"Written independently of the first run's harness.",
     'audit working name'),
    (rb'EXP-U62-ver|exp-u62-ver', b'testrun-two', 'audit working name'),
    (rb'EXP-U62|exp-u62|exp_u62', b'testrun', 'audit working name'),
    (rb'U62V', b'TEST', 'probe marker'),
    (rb'u62v', b'test', 'probe marker'),
    (rb'perf2bm', b'bm-host', 'host name'),
]
LEFTOVER = re.compile(rb'aws\d|e2e1|lab\d|u62|exp-u|EXP-|/srv/|perf\dbm|lanes|10\.137\.|192\.168\.|i-0[0-9a-f]{8}',
                      re.I)

V = 'EXP-U62-ver'
F = 'EXP-U62'
POC_COMMON = [
    (f'{V}/poc/u62v_agent.py', 'poc/test_agent.py'),
    (f'{V}/poc/install_wrapper_in_qube.sh', 'poc/install_wrapper_in_qube.sh'),
    (f'{V}/poc/setup.sh', 'poc/setup.sh'),
    (f'{V}/poc/cleanup.sh', 'poc/cleanup.sh'),
    (f'{V}/poc/SOURCES.txt', 'poc/SOURCES.txt'),
]
RUN_LOGS = [(f'{V}/logs/01-setup.log', 'logs/01-setup.log'), (f'{V}/logs/99-cleanup.log', 'logs/99-cleanup.log')]


def captures(prefixes, streams=('stdout', 'stderr')):
    out = []
    for p in prefixes:
        for variant in ('stock', 'main'):
            for s in streams:
                out.append((f'{V}/captures/{p}__{variant}.{s}', f'captures/{p}__{variant}.{s}'))
    return out


def qube_logs(prefixes, kinds):
    out = []
    for p in prefixes:
        for variant in ('stock', 'main'):
            for k in kinds:
                out.append((f'{V}/logs/{p}__{variant}.{k}', f'logs/{p}__{variant}.{k}'))
    return out


FOLDERS = {
    'QubesOS__qubes-desktop-linux-manager__updater-64k-line-stall':
        POC_COMMON + RUN_LOGS + [
            (f'{V}/poc/gui_harness.py', 'poc/gui_harness.py'),
            (f'{V}/poc/run_gui.sh', 'poc/run_gui.sh'),
            (f'{V}/poc/cli_matrix.py', 'poc/cli_matrix.py'),
            (f'{V}/logs/04-gui-arms.log', 'logs/04-gui-arms.log'),
            (f'{V}/logs/gui_G1_main_gui_main_cli_long64k.log', 'logs/gui_G1_main_gui_main_cli_long64k.log'),
            (f'{V}/logs/gui_G2_main_gui_main_cli_ok.log', 'logs/gui_G2_main_gui_main_cli_ok.log'),
            (f'{V}/logs/gui_G3_stock_gui_stock_cli_long64k.log', 'logs/gui_G3_stock_gui_stock_cli_long64k.log'),
            (f'{V}/logs/gui_G4_main_gui_stock_cli_long64k.log', 'logs/gui_G4_main_gui_stock_cli_long64k.log'),
            (f'{F}/finding-01/poc/3arm-do-update-selected.log', 'first-run/3arm-do-update-selected.log'),
        ] + captures(['long64k_jpp_show_pipes']),
    'QubesOS__qubes-core-admin-linux__vmupdate-no-progress-lost-stderr':
        POC_COMMON + RUN_LOGS + [
            (f'{V}/poc/cli_matrix.py', 'poc/cli_matrix.py'),
            (f'{V}/logs/02-cli-stand-in.log', 'logs/02-cli-stand-in.log'),
            (f'{V}/logs/03-cli-real.log', 'logs/03-cli-real.log'),
            (f'{V}/results/cli_real_results.json', 'results/cli_real_results.json'),
            (f'{F}/finding-02/poc/error_exit_noprog_show__stock_4.3.26.stdout',
             'first-run/error_exit_noprog_show__stock_4.3.26.stdout'),
            (f'{F}/finding-02/poc/error_exit_noprog_show__main_f2120f69.stdout',
             'first-run/error_exit_noprog_show__main_f2120f69.stdout'),
            (f'{F}/evidence/logs/error_exit_noprog_show__stock_4.3.26.sa.log',
             'first-run/error_exit_noprog_show__stock_4.3.26.sa.log'),
            (f'{F}/evidence/logs/error_exit_noprog_show__main_f2120f69.sa.log',
             'first-run/error_exit_noprog_show__main_f2120f69.sa.log'),
        ] + captures(['fail_noprog_show_pipes', 'fail_show_pipes', 'real_noprog_show_pipes', 'real_show_pipes'])
          + qube_logs(['fail_noprog_show_pipes', 'fail_show_pipes', 'real_noprog_show_pipes', 'real_show_pipes'],
                      ['sa_log', 'main_log']),
    'QubesOS__qubes-core-admin-linux__vmupdate-qube-output-filtering':
        POC_COMMON + RUN_LOGS + [
            (f'{V}/poc/cli_matrix.py', 'poc/cli_matrix.py'),
            (f'{V}/poc/extra_checks.sh', 'poc/extra_checks.sh'),
            (f'{V}/logs/02-cli-stand-in.log', 'logs/02-cli-stand-in.log'),
            (f'{V}/logs/05-extra-checks.log', 'logs/05-extra-checks.log'),
            (f'{V}/logs/filter_escape.out', 'logs/filter_escape.out'),
            (f'{V}/logs/filter_escape.err', 'logs/filter_escape.err'),
            (f'{V}/logs/filter_escape_stderr.err', 'logs/filter_escape_stderr.err'),
            (f'{V}/results/cli_stand-in_results.json', 'results/cli_stand-in_results.json'),
            (f'{F}/evidence/cli_matrix_results.json', 'first-run/cli_matrix_results.json'),
            (f'{F}/evidence/logs/progress_page_escapes_buffers.txt', 'first-run/progress_page_escapes_buffers.txt'),
        ] + [(f'{V}/captures/{p}__{v}.typescript', f'captures/{p}__{v}.typescript')
             for p in ('esc_default_tty', 'esc_show_tty', 'esc_noprog_show_tty') for v in ('stock', 'main')]
          + captures(['esc_jpp_show_pipes', 'esc_noprog_show_pipes'])
          + qube_logs(['esc_default_tty', 'esc_show_tty', 'esc_noprog_show_tty'], ['sa_log', 'main_log'])
          + qube_logs(['esc_jpp_show_pipes', 'esc_noprog_show_pipes'], ['sa_log', 'tm_log', 'main_log']),
    'QubesOS__qubes-desktop-linux-manager__updates-tray-vm-name-sets': [
        (f'{V}/poc/tray_check.py', 'poc/tray_check.py'),
        (f'{V}/poc/extra_checks.sh', 'poc/extra_checks.sh'),
        (f'{V}/logs/05-extra-checks.log', 'logs/05-extra-checks.log'),
    ],
}


def main():
    report = []
    bad = 0
    for folder, files in FOLDERS.items():
        for src_rel, dst_rel in files:
            src = os.path.join(SRC, src_rel)
            with open(src, 'rb') as f:
                data = f.read()
            counts = {}
            for pattern, repl, label in RULES:
                data, n = re.subn(pattern, repl, data)
                if n:
                    counts[label] = counts.get(label, 0) + n
            dst = os.path.join(DST, folder, dst_rel)
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            with open(dst, 'wb') as f:
                f.write(data)
            if os.access(src, os.X_OK):
                os.chmod(dst, 0o755)
            left = sorted({m.decode('latin1') for m in LEFTOVER.findall(data)})
            report.append({'folder': folder, 'file': dst_rel, 'source': src_rel, 'bytes': len(data),
                           'source_bytes': os.path.getsize(src), 'replaced': counts, 'leftover': left})
            if left:
                bad += 1
                print(f'LEFTOVER {folder}/{dst_rel}: {left}')
    with open('/srv/lanes/FINDINGS-EXP-U62/scrub-report.json', 'w') as f:
        json.dump(report, f, indent=1)
    changed = [r for r in report if r['bytes'] != r['source_bytes']]
    print(f'{len(report)} files copied, {sum(1 for r in report if r["replaced"])} scrubbed, '
          f'{len(changed)} changed size, {bad} with leftover markers')
    for r in changed:
        print('  size changed:', r['folder'], r['file'], r['source_bytes'], '->', r['bytes'], r['replaced'])
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main())
