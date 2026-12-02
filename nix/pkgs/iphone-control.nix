{
  bashInteractive,
  bzip2,
  cacert,
  fetchFromGitHub,
  fish,
  installShellFiles,
  lib,
  pkg-config,
  rustPlatform,
  stdenv,
  xz,
  zsh,
}:

let
  version = "0.3.4";

  src = fetchFromGitHub {
    owner = "Derrors";
    repo = "iphone-control";
    tag = "v${version}";
    hash = "sha256-MD9zGCsSVAX71L6xQhrVTCmO5O3Rn71JCIDuyNFFY70=";
  };

  cargoHash = "sha256-sanUEyXJF8Vn/iFwZGoh3SEALD9SSkFxIekSnmm2j14=";
in
rustPlatform.buildRustPackage {
  pname = "iphone-control";
  inherit version src cargoHash;

  # Prefer an active profile symlink (e.g. /run/current-system/sw/bin/iphone-control)
  # over a transient /nix/store/<hash> path when writing MCP configs or user units.
  postPatch = ''
    patch -p1 < ${./iphone-control-nix-stable-exe.patch}
  '';

  nativeBuildInputs = [
    installShellFiles
    pkg-config
  ];

  buildInputs = [
    bzip2
    xz
  ];

  # HTTPS client unit/integration tests read system roots via SSL_CERT_FILE
  # (set by cacert's setup hook), and `tests/completions.rs` syntax-checks and
  # exercises Bash, Zsh, and Fish completions when those shells are on PATH.
  nativeCheckInputs = [
    bashInteractive
    cacert
    fish
    zsh
  ];

  # `ictl_daemon::maintenance` creates `maintenance.lock` under
  # `$HOME/.local/share/iphone-control` regardless of `XDG_DATA_HOME`, and
  # `tests/completions.rs` invokes `bash` expecting the `complete` builtin
  # (stdenv's non-interactive bash in initialPath omits programmable completion).
  preCheck = ''
    export HOME="$(mktemp -d)"
    export PATH="${lib.getBin bashInteractive}/bin:$PATH"
  '';

  postInstall = ''
    install -Dm644 packaging/env.example $out/share/doc/iphone-control/env.example
  ''
  + lib.optionalString (stdenv.buildPlatform.canExecute stdenv.hostPlatform) ''
    installShellCompletion --cmd iphone-control \
      --bash <(IPHONE_CONTROL_LANG=en $out/bin/iphone-control completions bash) \
      --fish <(IPHONE_CONTROL_LANG=en $out/bin/iphone-control completions fish) \
      --zsh <(IPHONE_CONTROL_LANG=en $out/bin/iphone-control completions zsh)
  '';

  meta = {
    description = "Daemon, CLI, and MCP server for operating a real iPhone or iPad over USB";
    homepage = "https://github.com/Derrors/iphone-control";
    changelog = "https://github.com/Derrors/iphone-control/releases/tag/v${version}";
    license = with lib.licenses; [
      mit
      mpl20
    ];
    mainProgram = "iphone-control";
    platforms = lib.platforms.unix;
  };
}
