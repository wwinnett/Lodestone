# resources/modules/hosts/default.nix
{
  inputs,
  self,
  pkgs,
  ...
}: {
  # Zotero still ships Firefox ESR 140 (end of life 2026-10-13). Remove once nixpkgs' zotero moves on.
  nixpkgs.config.permittedInsecurePackages = ["firefox-esr-140-bin-unwrapped-140.17.0esr"];
  environment.systemPackages = [
    pkgs.zotero
    pkgs.libreoffice
    pkgs.hunspell
    pkgs.hunspellDicts.en_US
    pkgs.hunspellDicts.th_TH
    # pkgs.hunspellDiscts.jp_JP
    #
    pkgs.qalculate-gtk # TODO - Move this somewhere better
    pkgs.foliate # TODO - Move this somewhere better
  ];
}
