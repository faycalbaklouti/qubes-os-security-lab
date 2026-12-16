Name:           dd-marker
Version:        1.0
Release:        1
Summary:        Marker package for driver-update disk tests
License:        GPL-2.0-or-later
BuildArch:      x86_64
Provides:       installer-enhancement = 19.0

%description
Prints one line on the console when the installer service starts, to show
that this package was applied as a driver update.

%install
mkdir -p %{buildroot}/usr/lib/systemd/system/anaconda.service.d
cat > %{buildroot}/usr/lib/systemd/system/anaconda.service.d/99-dd-marker.conf << 'DROPIN'
[Service]
ExecStartPre=/usr/bin/sh -c 'echo "DD-MARKER: driver-update RPM from the OEMDRV volume ran as uid=$(id -u)" > /dev/console'
DROPIN

%files
/usr/lib/systemd/system/anaconda.service.d/99-dd-marker.conf
