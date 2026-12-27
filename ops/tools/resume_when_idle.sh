#!/bin/bash
# Old guard requests carry neither a reviewed role nor an authorized retry.
echo 'not resumed: automatic idle retries are disabled' >&2
exit 1
