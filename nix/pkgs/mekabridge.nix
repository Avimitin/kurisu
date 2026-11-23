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
  version = "0.25.4";

  src = fetchFromGitHub {
    owner = "k4yt3x";
    repo = "meka-bridge";
    rev = "5433b0ec6356e5f99c6f4bbc1bff96e44bbd654b";
    hash = "sha256-cJyp+qzcd795zboXEuITrmbT4P3ga2O/5IIEfhuCjOA=";
  };

  cargoHash = "sha256-0ax6sIRhL1FZqkDKDUJTx3wOewzUfLLmrqZ7cUS9p88=";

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
