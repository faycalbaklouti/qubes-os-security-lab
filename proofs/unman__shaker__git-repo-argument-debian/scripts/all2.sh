#!/bin/bash
cd /root/e2e/RCUS
for arm in main pr reverted; do
  ./run.sh apply $arm > apply2-$arm.log 2>&1
  ./run.sh repos > repos2-$arm.log 2>&1
  ./run.sh anyrepo $arm > anyrepo2-$arm.log 2>&1
done
echo ALLDONE > all2.done
