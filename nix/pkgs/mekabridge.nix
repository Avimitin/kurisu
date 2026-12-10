{
  aws-lc,
  cacert,
  fetchFromGitHub,
  lib,
  openssl,
  pkg-config,
  rustPlatform,
  sqlite,
  zstd,
}:

rustPlatform.buildRustPackage {
  pname = "meka-bridge";
  version = "0.25.5";

  src = fetchFromGitHub {
    owner = "k4yt3x";
    repo = "meka-bridge";
    rev = "171acf81006902390edc45b85b98671a1a0725c9";
    hash = "sha256-RyBWUfqlrDi/igZt0K2Q76vGLWS1EZk+12MaRXXr0bs=";
  };

  cargoHash = "sha256-t24WxNT/mzjWZVePEMjivz4RaWObQnDPd3w6CWbULCk=";

  # nixpkgs' cargo hook forces system libraries (AWS_LC_SYS_USE_SYSTEM,
  # ZSTD_SYS_USE_PKG_CONFIG, OPENSSL_NO_VENDOR), so provide them explicitly.
  nativeBuildInputs = [ pkg-config ];
  buildInputs = [
    aws-lc
    openssl
    sqlite
    zstd
  ];
  ZSTD_SYS_USE_PKG_CONFIG = "1";

  # The Discord unit tests construct HTTPS clients even without network access.
  nativeCheckInputs = [ cacert ];

  meta = {
    description = "Bridge between meka and Telegram or Discord";
    homepage = "https://github.com/k4yt3x/meka-bridge";
    license = lib.licenses.mit;
    mainProgram = "meka-bridge";
    platforms = lib.platforms.unix;
  };
}
