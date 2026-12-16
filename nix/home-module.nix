{ self }:
{ config, lib, pkgs, ... }:

let
  cfg = config.programs.valora;
  defaultPackage = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
  runtime = "${cfg.package}/share/valora";
  nativeConfig = "${config.xdg.configHome}/valora/native.json";
in
{
  options.programs.valora = {
    enable = lib.mkEnableOption "the Valora Hyprland desktop shell";

    package = lib.mkOption {
      type = lib.types.package;
      default = defaultPackage;
      defaultText = lib.literalExpression "valora.packages.<system>.default";
      description = "Valora package to install.";
    };

    systemd = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Run Valora as a systemd user service.";
      };

      target = lib.mkOption {
        type = lib.types.str;
        default = "graphical-session.target";
        description = "User target that owns the Valora service.";
      };
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ cfg.package ];
    xdg.configFile."quickshell/valora".source = runtime;

    # Keep mutable Valora settings outside the immutable Nix store.
    home.activation.valoraNativeConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      run mkdir -p ${lib.escapeShellArg (builtins.dirOf nativeConfig)}
      if [ ! -e ${lib.escapeShellArg nativeConfig} ]; then
        run install -m 0644 ${runtime}/defaults/native.json ${lib.escapeShellArg nativeConfig}
      fi
    '';

    systemd.user.services.valora = lib.mkIf cfg.systemd.enable {
      Unit = {
        Description = "Valora shell for Hyprland";
        After = [ cfg.systemd.target ];
        PartOf = [ cfg.systemd.target ];
      };
      Service = {
        ExecStart = "${cfg.package}/bin/valora run";
        Restart = "on-failure";
        RestartSec = 2;
        Environment = [ "QT_QPA_PLATFORM=wayland" ];
      };
      Install.WantedBy = [ cfg.systemd.target ];
    };
  };
}
