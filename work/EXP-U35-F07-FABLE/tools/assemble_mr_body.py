#!/usr/bin/env python3
"""Join the MR text: the visible part, the bold Testing and verification spoiler, the trace folds, then the model
line and the disclosure line last.

usage: assemble_mr_body.py <visible.md> <testing.md> <traces.md> <models-line.txt> <out.md>
"""
import sys

visible, testing, traces, models, out = sys.argv[1:6]
parts = [open(path).read().strip() for path in (visible, testing, traces, models)] + ['Written with AI assistance.']
with open(out, 'w') as f:
    f.write('\n\n'.join(parts) + '\n')
