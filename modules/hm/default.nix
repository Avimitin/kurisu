{ inputs }:

{
  tools = ./tools.nix;
  fcitx5 = ./fcitx5.nix;
  fontconfig = ./fontconfig.nix;
  home-assistant = ./home-assistant.nix;
  terminal = ./terminal;
  unixporn = ./unixporn;
  zed = {
    imports = [
      ./zed/myconfig.nix
      inputs.nix-zed-extensions.homeManagerModules.default
    ];
  };
  winc = ./winc.nix;
}
