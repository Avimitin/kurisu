{
  aws-lc,
  buildNpmPackage,
  cacert,
  fetchFromGitHub,
  git,
  lib,
  nodejs_24,
  openssl,
  pkg-config,
  rustPlatform,
  sqlite,
}:

let
  version = "0.45.1";

  src = fetchFromGitHub {
    owner = "k4yt3x";
    repo = "meka-studio";
    rev = "0e73209fee08d90f65c88216293af51453886130";
    hash = "sha256-Ney9zlvRUITvcJ4jvWff1j/YAnWqkNaUHcLUy3WYJAk=";
  };

  # rust-embed compiles the interface into the executable, so the Vite site is
  # built first and copied into place before cargo runs. It stays an
  # intermediate of this package: Meka Studio serves it from the binary.
  web = buildNpmPackage {
    pname = "meka-studio-web";
    inherit version src;

    sourceRoot = "${src.name}/web";
    nodejs = nodejs_24;
    npmDepsHash = "sha256-PaGiW6A5BVqvU24u8eHhQzkzCF2HGJhw0ekRGUKT9+I=";
    npmDepsFetcherVersion = 2;
    npmBuildScript = "build";

    installPhase = ''
      runHook preInstall
      mkdir -p $out
      cp -r dist/. $out/
      runHook postInstall
    '';
  };
in
rustPlatform.buildRustPackage {
  pname = "meka-studio";
  inherit version src;

  cargoHash = "sha256-i0BWFaDSQhCjbSwbhfuQxLpMn1Zm4CEz7fm5tTQ84QI=";

  # The workspace's other member is the Tauri desktop app, whose GTK/WebKit
  # stack the server does not use. Only the server is built and installed.
  cargoBuildFlags = [
    "--package"
    "meka-studio"
  ];
  cargoTestFlags = [
    "--package"
    "meka-studio"
  ];

  preBuild = ''
    mkdir -p web
    cp -r ${web} web/dist
  '';

  # nixpkgs' cargo hook forces system libraries (AWS_LC_SYS_USE_SYSTEM,
  # OPENSSL_NO_VENDOR, LIBSQLITE3_SYS_USE_PKG_CONFIG), so provide them
  # explicitly instead of letting openssl-sys and libsqlite3-sys vendor theirs.
  nativeBuildInputs = [ pkg-config ];
  buildInputs = [
    aws-lc
    openssl
    sqlite
  ];

  # Files and the session tests call the `git` executable. The API tests build
  # an HTTPS client, whose rustls verifier reads its roots from SSL_CERT_FILE,
  # which cacert's setup hook sets.
  nativeCheckInputs = [
    cacert
    git
  ];

  # Everything else passes. This test writes a name that is not UTF-8, which
  # the build host's ZFS dataset (utf8only=on) refuses with EILSEQ; APFS is
  # excluded in the test for the same reason.
  checkFlags = [
    "--skip"
    "files::tests::a_tree_is_removed_whatever_its_names_and_without_following_links"
  ];

  meta = {
    description = "Web interface for Meka, served from the Meka host";
    homepage = "https://github.com/k4yt3x/meka-studio";
    license = lib.licenses.agpl3Plus;
    mainProgram = "meka-studio";
    platforms = lib.platforms.unix;
  };
}
