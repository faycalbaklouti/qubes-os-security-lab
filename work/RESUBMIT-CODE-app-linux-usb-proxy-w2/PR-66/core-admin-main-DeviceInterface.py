    Display = ("p0300**", "p0380**")  # PCI screens?
    Memory = ("p05****",)
    PCI_Bridge = ("p06****",)
    Docking_Station = ("p0a****",)
    Processor = ("p0b****", "p40****")
    PCI_Serial_Bus = ("p0c****",)
    PCI_USB = ("p0c03**",)

    @staticmethod
    def from_str(interface_encoding: str) -> "DeviceCategory":
        """
        Returns `DeviceCategory` from data encoded in string.
        """
        result = DeviceCategory.Other
        if len(interface_encoding) != len(DeviceCategory.Other.value[0]):
            return result
        best_score = 0

        for interface in DeviceCategory:
            for pattern in interface.value:
                score = 0
                for itf, pat in zip(interface_encoding, pattern):
                    if itf == pat:
                        score += 1
                    elif pat != "*":
                        score = -1  # inconsistent with a pattern
                        break

                if score > best_score:
                    best_score = score
                    result = interface

        return result


class DeviceInterface:
    """
    Peripheral device interface wrapper.
    """

    def __init__(self, interface_encoding: str, devclass: Optional[str] = None):
        ifc_padded = interface_encoding.ljust(6, "*")
        if devclass:
            if len(ifc_padded) > 6:
                print(
                    f"{interface_encoding=} is too long "
                    f"(is {len(interface_encoding)}, expected max. 6) "
                    f"for given {devclass=}",
                    file=sys.stderr,
                )
            if not all(c in string.hexdigits + "*" for c in ifc_padded):
                raise ProtocolError("Invalid characters in interface encoding")
            devclass_code = devclass[0].lower()
            if devclass_code not in string.ascii_lowercase:
                raise ProtocolError("Invalid characters in devclass encoding")
            ifc_full = devclass_code + ifc_padded
        else:
            known_devclasses = {
                "p": "pci",
                "u": "usb",
                "b": "block",
                "m": "mic",
            }
            devclass = known_devclasses.get(interface_encoding[0], None)
            if len(ifc_padded) > 7:
                print(
                    f"{interface_encoding=} is too long "
                    f"(is {len(interface_encoding)}, expected max. 7)",
                    file=sys.stderr,
                )
                ifc_full = ifc_padded
            elif len(ifc_padded) == 6:
                ifc_full = "?" + ifc_padded
            else:
                ifc_full = ifc_padded

        self._devclass = devclass
        self._interface_encoding = ifc_full
        self._category = DeviceCategory.from_str(self._interface_encoding)

    @property
    def devclass(self) -> Optional[str]:
        """Immutable Device class such like: 'usb', 'pci' etc."""
        return self._devclass

    @property
    def category(self) -> DeviceCategory:
        """Immutable Device category such like: 'Mouse', 'Mass_Data' etc."""
        return self._category

    @classmethod
    def unknown(cls) -> "DeviceInterface":
        """Value for unknown device interface."""
