import dbus, time
bus = dbus.SessionBus()
ss = dbus.Interface(bus.get_object('org.freedesktop.ScreenSaver', '/ScreenSaver'), 'org.freedesktop.ScreenSaver')
cookie = ss.Inhibit('u65-lab', 'scripted GUI checks in a private test lab')
print('inhibit cookie', cookie, flush=True)
time.sleep(4 * 3600)
