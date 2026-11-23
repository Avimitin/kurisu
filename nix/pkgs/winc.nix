{
  fetchFromGitHub,
  fontconfig,
  lib,
  libX11,
  libXcursor,
  libXext,
  libXfixes,
  libXi,
  libXrandr,
  libXrender,
  libxcb,
  libxkbcommon,
  makeWrapper,
  pkg-config,
  rustPlatform,
  wayland,
}:

let
  version = "0.1.857";

  src = fetchFromGitHub {
    owner = "DEEIX-AI";
    repo = "Winc";
    rev = "2ede2b73d045e65a19c388838bbcbecc01dfcf1d";
    hash = "sha256-gGXQDaaI1hwgSJF8KPBqHfx35mXAg+FAuxdp9dKFn+0=";
  };

  cargoHash = "sha256-yBor8it0DttAlXa7zsAcBGFmVvQSGrWYshXJijvSsic=";
in
rustPlatform.buildRustPackage {
  pname = "winc";
  inherit version src cargoHash;

  # Ask fontconfig for configured font names on Linux. It is the authoritative
  # registry of installed fonts and applies the user's aliases and substitutions,
  # which a fixed directory scan misses. See nix/pkgs/winc-fontconfig.patch.
  postPatch = ''
    patch -p1 < ${./winc-fontconfig.patch}
  '';

  # The workspace's default member is only `winc`; build the terminal and
  # remote helpers too. `cargoInstallHook` installs all three into $out/bin.
  cargoBuildFlags = [
    "--package"
    "winc"
    "--package"
    "winc-pty"
    "--package"
    "winc-server"
  ];

  nativeBuildInputs = [
    makeWrapper
    pkg-config
  ];

  buildInputs = [ wayland ];

  # `winc-pty` is located next to the executable, and `winc-server-<OS>-<arch>`
  # is looked up in ../lib/winc relative to bin.
  #
  # The server is built against the Nix glibc, so it runs on remote hosts that
  # share a compatible Nix store (for example another NixOS machine). Upstream
  # release builds target generic glibc and also ship an aarch64 copy; this
  # package installs only the native x86_64 server.
  postInstall = ''
    mkdir -p $out/lib/winc
    mv $out/bin/winc-server $out/lib/winc/winc-server-Linux-x86_64
    install -Dm644 release/linux/winc.desktop $out/share/applications/winc.desktop
    install -Dm644 crates/winc-app/assets/icon.svg $out/share/icons/hicolor/scalable/apps/winc.svg
  '';

  # winit's X11 and Wayland backends dlopen their libraries (`x11-dl`,
  # `xkbcommon-dl`), and font discovery shells out to `fc-match`, so expose
  # both at runtime.
  postFixup = ''
    wrapProgram $out/bin/winc \
      --prefix LD_LIBRARY_PATH : ${
        lib.makeLibraryPath [
          libX11
          libXcursor
          libXext
          libXfixes
          libXi
          libXrandr
          libXrender
          libxcb
          libxkbcommon
          wayland
        ]
      } \
      --prefix PATH : ${lib.makeBinPath [ fontconfig ]}
  '';

  # The test suite is run through `cargo xtask test` and is unsuited to the
  # build sandbox.
  doCheck = false;

  meta = {
    description = "A lighter, faster desktop code editor";
    homepage = "https://winc.si";
    license = lib.licenses.asl20;
    mainProgram = "winc";
    platforms = [ "x86_64-linux" ];
  };
}
