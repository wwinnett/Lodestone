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
  # Not NixOS profiles: home-manager profiles, and anything else that lives here
  notProfiles = ["general" "citizens"];
  entries = builtins.readDir ./.;
  isProfile = name: type:
    type
    == "directory"
    && !(lib.elem name notProfiles)
    && builtins.pathExists (./. + "/${name}/default.nix");
  profiles = lib.mapAttrs (name: _: ./. + "/${name}") (lib.filterAttrs isProfile entries);
in {
  flake.nixosModules =
    profiles
    // {
      profiles = {imports = lib.attrValues profiles;};
    };
}
