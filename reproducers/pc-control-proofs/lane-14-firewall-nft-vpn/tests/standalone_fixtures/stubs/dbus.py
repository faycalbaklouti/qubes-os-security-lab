class _Exceptions:
    class DBusException(Exception):
        def __init__(self, name='org.freedesktop.DBus.Error.NoReply'):
            self._name = name
        def get_dbus_name(self):
            return self._name
exceptions = _Exceptions()
def SystemBus():
    raise exceptions.DBusException()
