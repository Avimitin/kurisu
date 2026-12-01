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
  version = "0.2.145";

  src = fetchFromGitHub {
    owner = "DEEIX-AI";
    repo = "Winc";
    rev = "df6455ecb65d94df676e1c7470a21ff61de8fa2b";
    hash = "sha256-GhmnrQsSosxDlgs35fqoqdsA90MW+OiHrd8YBPYPJV4=";
  };

  cargoHash = "sha256-ghEMfeB9H1IzdSbbUIiVLoIdfsYEIgR1xzraSJbdGMI=";
in
rustPlatform.buildRustPackage {
  pname = "winc";
  inherit version src cargoHash;

  # Apply Vim configuration (`vim.keys`, `vim.clipboard`, etc.) and restore
  # saved Vim history on startup.
  # Upstream PR: https://github.com/DEEIX-AI/Winc/pull/762
  postPatch = ''
    patch -p1 < ${./winc-vim-startup.patch}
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
    install -Dm644 release/linux/winc-url-handler.desktop $out/share/applications/winc-url-handler.desktop
    install -Dm644 release/linux/winc.xml $out/share/mime/packages/winc.xml
    install -Dm644 crates/winc-app/assets/icon.svg $out/share/icons/hicolor/scalable/apps/winc.svg
    install -Dm644 crates/winc-app/assets/file-icons/project.svg $out/share/icons/hicolor/scalable/mimetypes/application-x-winc-project.svg
  '';

  # winit's X11 and Wayland backends (`x11-dl`, `xkbcommon-dl`) and
  # cpui-render's fontconfig lookup (`yeslogic-fontconfig-sys` with `dlopen`)
  # dlopen their shared libraries at runtime.
  postFixup = ''
    wrapProgram $out/bin/winc \
      --prefix LD_LIBRARY_PATH : ${
        lib.makeLibraryPath [
          fontconfig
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
      }
  '';

  # The test suite is run through `cargo xtask test` and is unsuited to the
  # build sandbox.
  doCheck = false;

  meta = {
    description = "A lighter, faster desktop code editor";
    homepage = "https://winc.si";
    license = lib.licenses.gpl3Plus;
    mainProgram = "winc";
    platforms = [ "x86_64-linux" ];
  };
}
