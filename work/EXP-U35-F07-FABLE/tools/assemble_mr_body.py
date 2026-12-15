#!/usr/bin/env python3
"""Join the MR text: the visible part (ending with the cc line), the trace folds, then the model line and the
disclosure line last.

usage: assemble_mr_body.py <visible.md> <traces.md> <models-line.txt> <out.md>
"""
import sys

visible, traces, models, out = sys.argv[1:5]
parts = [open(visible).read().strip(), open(traces).read().strip(), open(models).read().strip(),
         'Written with AI assistance.']
with open(out, 'w') as f:
    f.write('\n\n'.join(parts) + '\n')
