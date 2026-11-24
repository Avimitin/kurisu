{ inputs }:

final: prev:
let
  # The stock nixpkgs build compiles remote_server in the GUI invocation and
  # produces a dynamically linked binary. Build it separately below so it can
  # be a portable musl executable and so the editor does not build it twice.
  unpatchedZedEditor = prev.zed-editor.override {
    buildRemoteServer = false;
  };

  unprocessedZedRemoteServer =
    if final.stdenv.hostPlatform.system == "x86_64-linux" then
      final.callPackage ./pkgs/zed-remote-server.nix {
        inherit unpatchedZedEditor;
      }
    else
      null;

  zedRemoteServer =
    if unprocessedZedRemoteServer != null then
      final.callPackage ./pkgs/zed-remote-server-package.nix {
        unprocessedRemoteServer = unprocessedZedRemoteServer;
      }
    else
      null;
in
{
  inherit (inputs.phono.packages.${final.stdenv.hostPlatform.system})
    phono-fcitx5-addon
    phono-model
    ;

  mkAppleFonts = final.callPackage ./pkgs/make-apple-fonts.nix { };

  ioskeley-mono = final.lib.recurseIntoAttrs (final.callPackage ./pkgs/ioskeley-mono.nix { });

  nordwand-mono = final.callPackage ./pkgs/nordwand-mono.nix { };

  zed-editor = final.callPackage ./pkgs/zed-editor.nix {
    inherit unpatchedZedEditor;
    inherit zedRemoteServer;
  };

  zed-remote-server = zedRemoteServer;

  pathy-server = final.callPackage ./pkgs/pathy-server.nix { };

  egui-askpass = final.callPackage ./pkgs/egui-askpass { };

  akira-companion = final.callPackage ./pkgs/akira-companion.nix { };

  meka = final.callPackage ./pkgs/meka.nix { };

  meka-studio = final.callPackage ./pkgs/meka-studio.nix { };

  mekabridge = final.callPackage ./pkgs/mekabridge.nix { };

  zed-extensions-path-only = final.lib.recurseIntoAttrs (
    final.callPackage ./pkgs/zed-extensions-path-only.nix { }
  );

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
