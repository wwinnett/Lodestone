## ~~~~~ -!!- ~~~~~ -!!- ~~~~~ -!!- ~~~~~ -!!- ~~~~~ -!!- ~~~~~ -!!- ~~~~~ ##
## Flakes are fun
## ~~~~~ -!!- ~~~~~ -!!- ~~~~~ -!!- ~~~~~ -!!- ~~~~~ -!!- ~~~~~ -!!- ~~~~~ ##
{
  description = "a NixOS Flake for Me";

  #### Inputs
  inputs = {
    ### Core (Nix, Flakes, Home manager, etc.)
    flake-parts.url = "github:hercules-ci/flake-parts";
    flake-utils.url = "github:numtide/flake-utils";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-hardware.url = "github:NixOS/nixos-hardware/master";
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    ### Others
    u9fs = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:justinrubek/u9fs";
    };

    # ### Mailroom
    # mailroom = {
    #   url = "git+ssh://git@github.com/bwinnett12/Mailroom.git?ref=rust";
    #   inputs.nixpkgs.follows = "nixpkgs";
    #   inputs.flake-utils.follows = "flake-utils";
    #   inputs.rust-overlay.follows = "rust-overlay";
    #   flake = true;
    # };

    dodo-delivery-service = {
      url = "git+ssh://gitea@git.platatoo.com:2222/wwinnett/DodoDeliveryService.git?ref=main";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    pokedex = {
      url = "git+ssh://gitea@git.platatoo.com:2222/wwinnett/Pokedex.git?ref=master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    well = {
      url = "git+ssh://gitea@git.platatoo.com:2222/wwinnett/well.git?ref=main";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    stylix = {
      url = "github:nix-community/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixvim = {
      url = "github:nix-community/nixvim";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    ### Desktop sources
    nixos-cosmic = {
      url = "github:lilyinstarlight/nixos-cosmic";
      inputs.nixpkgs.url = "github:NixOS/nixpkgs/9807714d6944a957c2e036f84b0ff8caf9930bc0";
    };

    ## Darwin
    nix-darwin.url = "github:nix-darwin/nix-darwin/master";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";
  };

  ## ~~~~~ -!!- ~~~~~ -!!- ~~~~~ -!!- ~~~~~ -!!- ~~~~~ -!!- ~~~~~ -!!- ~~~~~ ##
  outputs = {
    self,
    flake-parts,
    ...
  } @ inputs:
    flake-parts.lib.mkFlake {inherit inputs;} {
      systems = ["x86_64-linux" "aarch64-linux"];
      imports = [
        ./resources
        ./machines
        ./shells
        ./configurations
      ];
    };
}
