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

    # Symlink into the repo rather than store paths: Winc rewrites config.json
    # when a setting changes in the app (preserving symlinks when writing), and
    # its theme loader checks `DirEntry::file_type().is_file()` (lstat), which
    # skips symlinked `.json` files inside `themes/`.
    xdg.configFile = {
      winc = myLib.fromDotfile "winc/config.json";
      winc-themes = myLib.fromDotfile "winc/themes";
    };
  };
}
