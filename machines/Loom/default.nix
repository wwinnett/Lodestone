{
  pkgs,
  lib,
  self,
  inputs,
  config,
  ...
}: {
  imports = [
    ./hardware-configuration.nix
    ./configuration.nix

    inputs.nixos-hardware.nixosModules.microsoft-surface-common
    # self.nixosModules.prometheus
    self.nixosModules.academic
    #self.nixosModules.scarlet2i2
    # nixosCosmicModule
    # self.nixosModules.localai
    self.nixosModules.jellyfin

    ../../configurations/programming
    # self.ecosystem.roles.builder
  ];

  ecosystem = {
    display = {
      enable = true;
      gnome.enable = true;
      # cosmic.enable = true;
    };

    power = {
      enable = true;
      portable.enable = true;
    };
    users.tarobutter.enable = true;
  };

  services.syncthing = {
    user = "tarobutter";
    group = "users";
    dataDir = "/home/tarobutter";
    configDir = "/home/tarobutter/.config/syncthing";
  };

  profiles.shortstack = {
    enable = true;
    role = "outpost";
    cache = {
      enable = true;
      publicKey = "locomotive-1:jrTMP8eK17RUhNjDVaz8gLGxS66dFEu0EBGVLxnAMyk=";
    };
  };

  ## Profiles:
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    extraSpecialArgs = {inherit self;};
    users.tarobutter = {lib, ...}: {
      imports = [./home.nix];
      profiles.gaming.enable = lib.mkForce true;
      profiles.communications.enable = lib.mkForce true;
      profiles.development.enable = lib.mkForce true;
      # profiles.shortstack.enable = false;
    };
  };

  services.u9fs-client = {
    # TODO - Add this to a user configuration file
    enable = false;
    serverIP = "100.106.125.87"; # ipv4 of Locomotive
    mountPoint = "/storage/Orchard";
    port = 4500;
  };

  systemd.user.services.dds-zotero-sync = {
    description = "dds: send new Zotero papers to the inbox";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${inputs.dodo-delivery-service.packages.${pkgs.system}.default}/bin/dds zotero-sync";
    };
  };
  systemd.user.timers.dds-zotero-sync = {
    wantedBy = ["timers.target"];
    timerConfig = {
      OnCalendar = "hourly";
      Persistent = true;
      RandomizedDelaySec = "5m";
    };
  };

  services.calibre-web = {
    # TODO - Add this to a user configuration file
    enable = false;
    options.calibreLibrary = "/storage/Orchard/51_Library/51-4_Books";
  };

  networking.firewall.interfaces."tailscale0".allowedTCPPorts = [4500];

  nix.settings.extra-platforms = ["aarch64-linux"];

  nixpkgs = {
    overlays = [
      (final: prev: {
        python312 = prev.python312.override {
          packageOverrides = pyFinal: pyPrev: {
            scipy = pyPrev.scipy.overridePythonAttrs (old: {doCheck = false;});
            pylsp-mypy = pyPrev.pylsp-mypy.overridePythonAttrs (old: {doCheck = false;});
          };
        };
      })
    ];

    config = {
      # allowUnfree = true;

      allowUnfreePredicate = pkg:
        builtins.elem (lib.getName pkg) [
          "nvidia-x11"
          "nvidia-settings"
          "cuda"
          # Other Nvidia packages
        ];

      permittedInsecurePackages = [
        "qtwebengine-5.15.19"
        "openssl-1.1.1w"

        # Zotero still ships Firefox ESR 140 (end of life 2026-10-13). Remove once nixpkgs' zotero moves on.
        "firefox-esr-140-bin-unwrapped-140.17.0esr"
      ];
    };
  };

  ## ~~~~~ -!!- ~~~~~ -!!- ~~~~~ -!!- ~~~~~ -!!- ~~~~~ -!!- ~~~~~ -!!- ~~~~~ ##
  ####### Boot settings
  boot = {
    kernelModules = ["ntfs3" "ext4" "btrfs" "vfat" "exfat"];
    kernelParams = ["pcie_ports=compat"];
    binfmt.emulatedSystems = ["aarch64-linux"];
    supportedFilesystems = ["ntfs"];
    # kernelPackages = lib.mkForce pkgs.linuxPackages_6_12;
    # kernelPackages = pkgs.linux-surface;
    # kernelPackages = pkgs.linuxPackages_6_12;
    # boot.kernelPackages = lib.mkForce pkgs.linuxKernel.kernels.linux_surface_stable;  # confirm exact name
    loader = {
      efi = {
        canTouchEfiVariables = true;
        efiSysMountPoint = "/boot";
      };
      systemd-boot.enable = true;
    };
  };

  services = {
    # Enable the Cosmic Desktop Environment
    #displayManager.cosmic-greeter.enable = true;
    #desktopManager.cosmic.enable = true;
    #system76-scheduler.enable = true;

    #desktopManager.gnome.enable = true;
    #displayManager.gdm.enable = true;

    # Enable touchpad support (enabled default in most desktopManager).
    libinput.enable = true; # TODO - Move to tablet module
    iptsd.enable = true;

    logind = {
      settings.Login = {
        HandleLidSwitchDocked = "ignore"; # if you ever using a dock/external monitor setup
        HandleLidSwitchExternalPower = "ignore"; # plugged in at a desk → stays awake even with lid closed, useful for a 2-in-1 docked with an external display, or just running background tasks
        HandleLidSwitch = "suspend"; # closing lid while on battery → sleep, standard laptop behavior
      };
    };

    xserver = {
      wacom.enable = true;
      videoDrivers = ["nvidia"];
      # resolutions = [{ x = 1920; y = 1280; }]; # TODO - Implement for Gnome
    };
    colord.enable = true;
    thermald.enable = true;
  };
  system.stateVersion = "25.05";

  # TODO - Make a sleep module
  systemd.targets = {
    sleep.enable = true;
    suspend.enable = true;
    hibernate.enable = true;
    hybrid-sleep.enable = true;
  };
  environment.systemPackages = [
    (pkgs.writeShellApplication {
      name = "tidy";
      runtimeInputs = [pkgs.curl pkgs.jq];
      text = ''
        # tidy: run text through the local model on W-Mac.
        #   cmd 2>&1 | tidy log       trim output to the lines that matter
        #   wl-paste | tidy prompt    fix typos, keep meaning and code
        mode="''${1:-log}"
        host="''${TIDY_HOST:-http://100.81.148.49:11434}"
        model="''${TIDY_MODEL:-qwen2.5:7b}"
        case "$mode" in
          log)    sys="Trim this terminal output for a bug report. Keep the command, every error and warning, and the last relevant lines, all verbatim. Drop repeated or routine lines. Output only the trimmed text, no commentary." ;;
          prompt) sys="Fix spelling, typos and grammar in this message. Keep the meaning, my wording and tone, and everything inside code blocks or backticks exactly. Output only the corrected text, no commentary." ;;
          *) echo "usage: tidy [log|prompt] < text" >&2; exit 2 ;;
        esac
        input="$(cat)"
        if [ "''${#input}" -gt 60000 ]; then
          echo "tidy: input is ''${#input} characters; filter it first (tail, grep, journalctl -p warning)" >&2
          exit 1
        fi
        printf '%s' "$input" \
          | jq -Rs --arg sys "$sys" --arg model "$model" \
              '{model: $model, stream: false, system: $sys, prompt: ., options: {temperature: 0.1, num_ctx: 16384}}' \
          | curl -sf "$host/api/generate" -d @- \
          | jq -r .response
      '';
    })
  ];
}
