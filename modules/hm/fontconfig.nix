{
  lib,
  config,
  pkgs,
  ...
}:
let
  inherit (lib) mkEnableOption mkIf;

  cfg = config.kurisu.hm.fontconfig;

  apple-sf-mono = pkgs.mkAppleFonts {
    fontName = "SF-Mono";
    hash = "sha256-bUoLeOOqzQb5E/ZCzq0cfbSvNO1IhW1xcaLgtV2aeUU=";
  };
  apple-sf-pro = pkgs.mkAppleFonts {
    fontName = "SF-Pro";
    hash = "sha256-sn/mYi8fqWpwfHPcpmZtQ5w1sxLVsdR+DimA5hjrSyg=";
  };
  apple-newyork = pkgs.mkAppleFonts {
    fontName = "NY";
    hash = "sha256-HC7ttFJswPMm+Lfql49aQzdWR2osjFYHJTdgjtuI+PQ=";
  };
in
{
  options.kurisu.hm.fontconfig = {
    enable = mkEnableOption "Enable fontconfig with Noto Sans CJK SC for Chinese";
  };

  config = mkIf cfg.enable {
    fonts.fontconfig.enable = true;

    home.packages = with pkgs; [
      noto-fonts
      noto-fonts-cjk-sans
      noto-fonts-color-emoji
      nordwand-mono
      nerd-fonts.symbols-only
      apple-sf-mono
      apple-sf-pro
      apple-newyork
    ];

    fonts.fontconfig.hinting = "slight";
    fonts.fontconfig.subpixelRendering = "rgb";
    fonts.fontconfig.antialiasing = true;

    fonts.fontconfig.defaultFonts = {
      serif = [
        "New York Medium"
        "Noto Serif CJK SC"
        "Noto Serif"
      ];
      sansSerif = [
        "SF Pro"
        "Noto Sans CJK SC"
        "Noto Sans"
      ];
      monospace = [
        "Nordwand Mono"
        "SF Mono"
        "Noto Sans Mono CJK SC"
        "Noto Sans Mono"
      ];
      emoji = [
        "Noto Color Emoji"
      ];
    };
  };
}
