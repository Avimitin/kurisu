{ inputs }:

final: prev: {
  inherit (inputs.phono.packages.${final.stdenv.hostPlatform.system})
    phono-fcitx5-addon
    phono-model
    ;

  mkAppleFonts = final.callPackage ./pkgs/make-apple-fonts.nix { };

  ioskeley-mono = final.lib.recurseIntoAttrs (final.callPackage ./pkgs/ioskeley-mono.nix { });

  nordwand-mono = final.callPackage ./pkgs/nordwand-mono.nix { };

  bambu-studio = prev.bambu-studio.overrideAttrs (
    finalAttrs: old: {
      version = "02.09.02.62";
      src = old.src.override { hash = "sha256-kc9Np6K5MmZ6IPo4vHcwolLt0OAqrEE7jPKIu+1vbfs="; };

      # nixpkgs builds the pnpm frontend separately. Keep upstream's new static HTML target.
      patches = builtins.filter (
        p:
        !(builtins.elem (baseNameOf p) [
          "cmake.patch"
          "no-device-web-node-download.patch"
        ])
      ) old.patches;
      postPatch = old.postPatch + ''
        sed -i '/^function(prepare_node_env)/,/^# ===.*DeviceWebHtml:/d' src/slic3r/GUI/DeviceWeb/CMakeLists.txt
      '';

      cmakeFlags = old.cmakeFlags ++ [
        (final.lib.cmakeFeature "CMAKE_POLICY_VERSION_MINIMUM" "3.10")
        # Use the bundled MCUT backend when OpenMeshCraft is unavailable in nixpkgs.
        (final.lib.cmakeBool "SLIC3R_ALLOW_MCUT_BOOLEAN" true)
      ];

      passthru = old.passthru // {
        device_page = old.passthru.device_page.overrideAttrs (page: {
          pnpmDeps = page.pnpmDeps.override { hash = "sha256-FNRptF0+fTvPlg3x9eZYs4bODXDkCE1ecQD8WAtpHEU="; };
        });
      };

      postInstall = ''
        install -m644 "$src/LICENSE" "$out/share/BambuStudio/LICENSE.txt"
        install -m644 "$src/README.md" "$out/share/BambuStudio/README.md"
        cp -r --no-preserve=mode ${finalAttrs.passthru.device_page}/dist "$out/share/BambuStudio/web/device_page/"
      '';

      preFixup = old.preFixup + ''
        # Agora loads libpulse.so.0 at runtime when it initializes audio.
        gappsWrapperArgs+=(--prefix LD_LIBRARY_PATH : "${final.lib.getLib final.libpulseaudio}/lib")
      '';
    }
  );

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
