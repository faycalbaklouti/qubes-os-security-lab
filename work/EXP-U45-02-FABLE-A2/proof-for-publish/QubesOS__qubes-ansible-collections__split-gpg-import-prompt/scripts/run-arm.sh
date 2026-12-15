set -u
arm=$1
rpm_file=$2
{
  bash /root/proof/scripts/arm-prepare.sh "$arm" "$rpm_file" && bash /root/proof/scripts/arm-import.sh "$arm"
  echo "RUN_ARM_END $arm rc=$?"
} < /dev/null > "/root/proof/logs/arm-$arm.log" 2>&1
