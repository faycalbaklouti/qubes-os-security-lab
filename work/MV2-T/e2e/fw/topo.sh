# sourced by case.sh / reload.sh: sets FW CLI NET FWIP for a topology, plus netprep
case "$1" in
  flip) FW=e2e-mv2t-fw2; CLI=e2e-mv2t-cli2; NET=e2e-mv2t-gw; FWIP=$(cat /root/e2e/MV2-T/fw/flip-fwip);;
  *)    FW=e2e-mv2t-fw;  CLI=e2e-mv2t-cli;  NET=e2e-mv2t-net; FWIP=$(qvm-prefs e2e-mv2t-fw ip);;
esac
netprep() {
  for f in responder.py sniff.py net-prep.sh; do qvm-run -p -u root $NET "cat > /root/$f" < /root/e2e/MV2-T/fw/$f; done
  qvm-run -p -u root $NET 'sh /root/net-prep.sh'
}
