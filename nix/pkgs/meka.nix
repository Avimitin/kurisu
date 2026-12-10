{
  aws-lc,
  fetchFromGitHub,
  lib,
  openssl,
  pkg-config,
  rustPlatform,
  sqlite,
  zstd,
}:

rustPlatform.buildRustPackage {
  pname = "meka";
  version = "0.97.3";

  src = fetchFromGitHub {
    owner = "k4yt3x";
    repo = "meka";
    rev = "338b52f036042d742b1da81cc4a23191c54c34f5";
    hash = "sha256-hXj9jOMtWTrIjFVqrGEuRyebhFzNaO0SeVPe/KwR3ow=";
  };

  cargoHash = "sha256-p1M9mv6+jVpDkkduuEUBZlWoBVDdwMA9s76vahhgipU=";

  # nixpkgs' cargo hook forces system libraries (AWS_LC_SYS_USE_SYSTEM,
  # ZSTD_SYS_USE_PKG_CONFIG, OPENSSL_NO_VENDOR), so provide them explicitly.
  nativeBuildInputs = [ pkg-config ];
  buildInputs = [
    aws-lc
    openssl
    sqlite
    zstd
  ];

  # The test suite imports `crate::provider::mock`, which is only compiled
  # under `debug_assertions` or the `mock-provider` feature. `cargoCheckHook`
  # runs `cargo test` in the release profile, so `mock` is gated out and the
  # harness fails to compile. The integration tests (serve, ACP, PTY REPL,
  # multiprocess) are also heavyweight and unsuited to the sandbox, so skip
  # them.
  doCheck = false;

  meta = {
    description = "A general-purpose AI agent harness";
    homepage = "https://github.com/k4yt3x/meka";
    license = lib.licenses.agpl3Plus;
    mainProgram = "meka";
    platforms = lib.platforms.unix;
  };
}
