d["notes"] = ["e2e-l7-win is back on stock QWT 4.3.0 files (swap.log 12:19 UTC); after each swap reboot the qube (restartwin.sh), because restarting gui-agent in a running session breaks its screen capture", "policy file renamed to 29-e2e-l7.policy"]
json.dump(d, open(p, "w"), indent=1)
