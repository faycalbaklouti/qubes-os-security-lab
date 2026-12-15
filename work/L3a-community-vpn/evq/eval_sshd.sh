#!/bin/sh
# Evaluate the real NixOS configuration of evq/qubes-nixos-template with
# services.qubes.sshd.enable = true and print what sshd exposes.
# Runs inside the docker.io/nixos/nix container; /src is the repo checkout.
set -eu
cd /src
NIX="nix --extra-experimental-features nix-command --extra-experimental-features flakes"
echo "nix: $($NIX --version)"
echo "nixpkgs (flake.lock): $(sed -n '/"nixpkgs"/,/}/p' flake.lock | grep -m1 '"rev"' | tr -d ' ,')"
$NIX eval --impure --json --expr '
let
  f = builtins.getFlake "path:/src";
  sys = f.nixosConfigurations.nixos.extendModules {
    modules = [ { services.qubes.sshd.enable = true; } ];
  };
  c = sys.config;
in {
  firewall_enable = c.networking.firewall.enable;
  firewall_allowedTCPPorts = c.networking.firewall.allowedTCPPorts;
  sshd_listenAddresses = c.services.openssh.listenAddresses;
  sshd_ports = c.services.openssh.ports;
  sshd_PasswordAuthentication = c.services.openssh.settings.PasswordAuthentication;
  sshd_KbdInteractiveAuthentication = c.services.openssh.settings.KbdInteractiveAuthentication;
  sshd_PermitRootLogin = c.services.openssh.settings.PermitRootLogin;
  sshd_extraConfig_mentions_PermitEmptyPasswords = builtins.match ".*PermitEmptyPasswords.*" c.services.openssh.extraConfig != null;
  pam_sshd_allowNullPassword = c.security.pam.services.sshd.allowNullPassword;
  pam_sshd_has_nullok = builtins.match ".*nullok.*" c.security.pam.services.sshd.text != null;
  user_password_is_empty = c.users.users.user.password == "";
  user_extraGroups = c.users.users.user.extraGroups;
  wheelNeedsPassword = c.security.sudo.wheelNeedsPassword;
}'
echo
