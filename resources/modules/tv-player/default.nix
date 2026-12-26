#### TV player: mpv on the HDMI port, always running, idle until told to play.
#
#   ecosystem.tvPlayer.enable = true;          # on the machine wired to the TV (Locomotive for now)
#
# - No login needed: a system user `tv` runs mpv straight on the display (DRM)
#   and the HDMI sound device (ALSA), by names that don't change between boots.
# - Controlled through a socket, /run/tv-player/mpv.sock, by members of group
#   `tv` (`controllers`): `tvctl play <file>` from a shell, DDS's play route later.
# - Capped (memoryMax, low CPU weight) so a movie never takes other services down,
#   and it only ever reads media: the Orchard is read-only to it.
# - Moving to better hardware = enable it there and set connector/audioDevice.
{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.ecosystem.tvPlayer;
  socket = "/run/tv-player/mpv.sock";
  tvctl = pkgs.writeShellApplication {
    name = "tvctl";
    runtimeInputs = [pkgs.socat pkgs.jq];
    text = ''
      # tvctl play <file> | pause | resume | stop | seek <seconds> | volume <0-100> | status
      sock=${socket}
      send() { printf '%s\n' "$1" | socat - "$sock"; }
      cmd() { send "$(jq -cn --args '{command: $ARGS.positional}' "$@")"; }
      get() { cmd get_property "$1" | jq -r '.data // empty'; }
      case "''${1:-status}" in
        play)   f="$(realpath "$2")"; cmd loadfile "$f" replace >/dev/null; echo "playing $f" ;;
        pause)  cmd set_property pause true >/dev/null ;;
        resume) cmd set_property pause false >/dev/null ;;
        stop)   cmd stop >/dev/null ;;
        seek)   cmd seek "$2" relative >/dev/null ;;
        volume) cmd set_property volume "$2" >/dev/null ;;
        status) echo "file:     $(get path)"
                echo "position: $(get time-pos) / $(get duration) s"
                echo "paused:   $(get pause)"
                echo "dropped:  $(get frame-drop-count)" ;;
        *) echo "usage: tvctl play <file> | pause | resume | stop | seek <s> | volume <0-100> | status" >&2; exit 2 ;;
      esac
    '';
  };
in {
  options.ecosystem.tvPlayer = {
    enable = lib.mkEnableOption "the TV player (mpv on HDMI, controlled over a socket)";
    connector = lib.mkOption {
      type = lib.types.str;
      default = "HDMI-A-2";
      description = "DRM connector the TV is on. Locomotive: HDMI-A-2 (vc4hdmi1).";
    };
    mode = lib.mkOption {
      type = lib.types.str;
      default = "1920x1080";
    };
    audioDevice = lib.mkOption {
      type = lib.types.str;
      default = "alsa/hdmi:CARD=vc4hdmi1,DEV=0";
      description = "mpv --audio-device. `aplay -L` lists the names.";
    };
    hwdec = lib.mkOption {
      type = lib.types.str;
      default = "no";
      description = "mpv --hwdec. `no` on the mainline kernel; `auto` once a decoder driver is there.";
    };
    memoryMax = lib.mkOption {
      type = lib.types.str;
      default = "1200M";
    };
    cacheMax = lib.mkOption {
      type = lib.types.str;
      default = "150MiB";
      description = "How far ahead mpv reads into memory (part of memoryMax).";
    };
    mediaPaths = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = ["/storage"];
      description = "Where it may read media from (read-only).";
    };
    controllers = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = ["tarobutter"];
      description = "Users who may control it (added to group tv). Add \"dds\" on the Shortstack host.";
    };
  };

  config = lib.mkIf cfg.enable {
    users.groups.tv = {};
    users.users =
      {
        tv = {
          isSystemUser = true;
          group = "tv";
          extraGroups = ["video" "audio" "render" "storage"];
          home = "/var/lib/tv-player";
        };
      }
      // lib.genAttrs cfg.controllers (_: {extraGroups = ["tv"];});

    environment.systemPackages = [pkgs.mpv tvctl];

    systemd.services.tv-player = {
      description = "TV player (mpv on ${cfg.connector}, idle until told to play)";
      wantedBy = ["multi-user.target"];
      after = ["systemd-udev-settle.service" "sound.target"];
      unitConfig.RequiresMountsFor = cfg.mediaPaths;
      environment.HOME = "/var/lib/tv-player";
      serviceConfig = {
        User = "tv";
        Group = "tv";
        ExecStart = lib.concatStringsSep " " [
          "${pkgs.mpv}/bin/mpv"
          "--idle=yes"
          "--no-terminal"
          "--input-ipc-server=${socket}"
          "--vo=drm"
          "--drm-connector=${cfg.connector}"
          "--drm-mode=${cfg.mode}"
          "--hwdec=${cfg.hwdec}"
          "--ao=alsa"
          "--audio-device=${cfg.audioDevice}"
          "--cache=yes"
          "--demuxer-max-bytes=${cfg.cacheMax}"
          "--demuxer-max-back-bytes=32MiB"
          "--save-position-on-quit"
          "--watch-later-dir=/var/lib/tv-player/watch-later"
          "--msg-level=all=info"
        ];
        # mpv makes its socket owner-only (0600) whatever the umask; open it to group tv.
        ExecStartPost = pkgs.writeShellScript "tv-player-socket" ''
          for _ in $(seq 100); do
            if [ -S ${socket} ]; then ${pkgs.coreutils}/bin/chmod 0660 ${socket}; exit 0; fi
            sleep 0.1
          done
          echo "mpv's socket didn't appear" >&2; exit 1
        '';
        Restart = "always";
        RestartSec = 3;
        RuntimeDirectory = "tv-player";
        RuntimeDirectoryMode = "0750";
        StateDirectory = "tv-player";
        UMask = "0007";
        MemoryMax = cfg.memoryMax;
        CPUWeight = 50; # your other services come first
        IOWeight = 50;
        ProtectSystem = "strict";
        ProtectHome = true;
        ReadOnlyPaths = cfg.mediaPaths;
        PrivateTmp = true;
        NoNewPrivileges = true;
      };
    };
  };
}
