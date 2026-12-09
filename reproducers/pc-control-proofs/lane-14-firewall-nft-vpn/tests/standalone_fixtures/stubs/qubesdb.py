class Error(Exception):
    pass

class QubesDB:
    def __init__(self, *args, **kwargs):
        raise Error('Stub QubesDB; unit tests inject DummyQubesDB')
