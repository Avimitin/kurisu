{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.kurisu.hm.winc;
  myLib = import ../../nix/myLib.nix { inherit config; };
in
{
  options.kurisu.hm.winc.enable =
    lib.mkEnableOption "Winc with this repository's declarative configuration";

  config = lib.mkIf cfg.enable {
    home.packages = [
      pkgs.winc
      # Backs `format.commands.markdown` in config.json.
      pkgs.prettier
    ];

    # A symlink into the repo rather than a store path: Winc rewrites
    # config.json when a setting changes in the app, and it preserves
    # symlinks when writing.
    xdg.configFile.winc = myLib.fromDotfile "winc/config.json";
  };
}
