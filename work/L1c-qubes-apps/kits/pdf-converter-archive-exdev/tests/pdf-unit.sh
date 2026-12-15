#!/bin/bash
# Runs the project's unit tests the way .gitlab-ci.yml does.
cd /src && python3 -m unittest discover -p 'test_*.py' -s qubespdfconverter -t . 2>&1 | tail -4
python3 -m unittest discover -p 'test_client.py' -s qubespdfconverter -t . -k TC_Archive -v 2>&1 | grep -E "test_000_archive|Error|OK|FAILED"
