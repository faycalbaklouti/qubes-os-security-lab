# Does what Qubes Manager's backup wizard does when it shows the summary page:
# write the temporary profile, call admin.backup.Info, and map the errors the same way
# (qubesmanager/backup.py, current_page_changed()).
import os
import yaml
import qubesadmin
import qubesadmin.exc

PROFILE = "/etc/qubes/backup/qubes-manager-backup-tmp.conf"
profile = {"include": ["dom0"], "destination_vm": "dom0",
           "destination_path": "/var/tmp/r8867-bk", "passphrase_text": "qubes8867",
           "compression": True}
with open(PROFILE, "w", encoding="utf-8") as f:
    yaml.safe_dump(profile, f)
app = qubesadmin.Qubes()
try:
    summary = app.qubesd_call("dom0", "admin.backup.Info", "qubes-manager-backup-tmp").decode()
    print("admin.backup.Info returned:")
    print(summary)
except qubesadmin.exc.QubesDaemonAccessError as e:
    print("QubesDaemonAccessError: %s" % e)
    print('-> the backup wizard shows: "Failed to get backup summary: insufficient permissions"')
except qubesadmin.exc.QubesException as e:
    print("QubesException: %s" % e)
finally:
    os.remove(PROFILE)
