# configurations/default.nix (a flake-parts module, imported from the flake)
#
# Every folder here is a NixOS profile, except the home-manager ones listed in
# `homeManager`. Each one is exported as nixosModules.<name>, and all of them
# together as nixosModules.profiles, which common imports for every machine.
# A profile does nothing until a machine sets profiles.<name>.enable, so
# a machine only says what it is:
#
#   profiles.shortstack = { enable = true; role = "outpost"; };
{lib, ...}: let
  homeManager = ["general"]; # home-manager profiles (profiles.gaming, …): imported elsewhere
  entries = builtins.readDir ./.;
  dirs = lib.filterAttrs (name: type: type == "directory" && !(lib.elem name homeManager)) entries;
  profiles = lib.mapAttrs (name: _: ./. + "/${name}") dirs;
in {
  flake.nixosModules =
    profiles
    // {
      profiles = {imports = lib.attrValues profiles;};
    };
}
