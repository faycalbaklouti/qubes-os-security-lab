#!/bin/bash
# usage: publish_map.sh <file>...
# Replaces lab names with neutral ones in files copied for publication.
for f in "$@"; do
    sed -i \
        -e 's#/srv/lanes/RESUBMIT-V3-core-admin-client/work/repro546#/srv/scratch/repro546#g' \
        -e 's#RESUBMIT-V3-core-admin-client#qubes-core-admin-client-test#g' \
        -e 's#rv3c541-a#test-qube#g' \
        -e 's#rv3cac-ci#cac-ci#g' \
        -e 's#rv3cmain#main#g' \
        -e 's#RV3C54\([16]\)#T54\1#g' \
        -e 's#rv3c54\([16]\)#t54\1#g' \
        -e 's#RV3C546_INSTALLED#T546_INSTALLED#g' \
        -e 's#qubes-lab-aws2#build-host#g' \
        -e 's#[0-9a-f]\{8\}-[0-9a-f]\{4\}-[0-9a-f]\{4\}-[0-9a-f]\{4\}-[0-9a-f]\{12\}#<boot-id>#g' \
        "$f"
done
