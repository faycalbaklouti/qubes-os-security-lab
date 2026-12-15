#!/bin/sh
cd /src
nix --extra-experimental-features 'nix-command flakes' eval --impure --raw --expr '
let f = builtins.getFlake "path:/src";
  sys = f.nixosConfigurations.nixos.extendModules { modules = [ { services.qubes.sshd.enable = true; } ]; };
in sys.config.security.pam.services.sshd.text + "\n---- sshd settings ----\n" + builtins.toJSON sys.config.services.openssh.settings + "\n---- nixpkgs: " + sys.config.system.nixos.version + " openssh " + sys.pkgs.openssh.version + " linux-pam " + sys.pkgs.linux-pam.version' 2>&1 | grep -v '^warning:'
