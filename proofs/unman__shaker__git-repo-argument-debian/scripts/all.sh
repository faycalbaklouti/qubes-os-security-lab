#!/bin/bash
cd /root/e2e/RCUS
./run.sh env > env.log 2>&1
./run.sh setup > setup.log 2>&1
for arm in main pr reverted; do
  ./run.sh apply $arm > apply-$arm.log 2>&1
  ./run.sh repos > repos-$arm.log 2>&1
  ./run.sh test $arm > test-$arm.log 2>&1
  ./run.sh anyrepo $arm > anyrepo-$arm.log 2>&1
done
echo ALLDONE > all.done
