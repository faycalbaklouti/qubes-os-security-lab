#!/usr/bin/env python3
import runpy

g = runpy.run_path('/srv/lanes/council.py', run_name='council_lib')
keep = ('openai/gpt-6.3-astra', 'ai-gateway/gemini/gemini-4-neon', 'ai-gateway/gemini/gemini-4-carbon')
g['POOL'][:] = [m for m in g['POOL'] if m[0] in keep]
g['main']()
