{ inputs }:

final: prev: {
  inherit (inputs.phono.packages.${final.stdenv.hostPlatform.system})
    phono-fcitx5-addon
    phono-model
    ;

  mkAppleFonts = final.callPackage ./pkgs/make-apple-fonts.nix { };

  ioskeley-mono = final.lib.recurseIntoAttrs (final.callPackage ./pkgs/ioskeley-mono.nix { });

  nordwand-mono = final.callPackage ./pkgs/nordwand-mono.nix { };

  egui-askpass = final.callPackage ./pkgs/egui-askpass { };

  akira-companion = final.callPackage ./pkgs/akira-companion.nix { };

  iphone-control = final.callPackage ./pkgs/iphone-control.nix { };

  meka = final.callPackage ./pkgs/meka.nix { };

  meka-studio = final.callPackage ./pkgs/meka-studio.nix { };

  mekabridge = final.callPackage ./pkgs/mekabridge.nix { };

  qbitorrent-cli = final.callPackage ./pkgs/qbittorrent-cli.nix { };

  winc = final.callPackage ./pkgs/winc.nix { };

  dms-plugins = final.fetchFromGitHub {
    owner = "AvengeMedia";
    repo = "dms-plugins";
    rev = "9e2752586d79a6509b93c00c6fa4be0334ae4755";
    hash = "sha256-QgeeB6Ix8L5oaqTUCopPvGu6vr0ECsF+jO3mQIxPKIw=";
  };

  inherit (import inputs.nixpkgs-master { system = final.stdenv.hostPlatform.system; })
    niri
    ;

  iets = inputs.iets.packages.${final.stdenv.hostPlatform.system}.default;
}
