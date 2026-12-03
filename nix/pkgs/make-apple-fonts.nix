# https://github.com/VergeDX/nur-packages/blob/master/pkgs/apple-fonts/common.nix

{
  stdenv,
  fetchurl,
  p7zip,
  cpio,
}:

{
  fontName ? "",
  hash ? "",
}:
stdenv.mkDerivation {
  name = "Apple-${fontName}";

  src = fetchurl {
    url = "https://devimages-cdn.apple.com/design/resources/download/${fontName}.dmg";
    inherit hash;
  };

  nativeBuildInputs = [
    p7zip
    cpio
  ];
  unpackPhase = ''
    7z x $src
  '';

  buildPhase = ''
    # Some disk images unpack directly to the cpio payload.
    if [[ ! -f 'Payload~' ]]; then
      pkg=$(find . -type f -name '*.pkg' -print -quit)
      7z x "$pkg"
    fi
    cpio -id < 'Payload~'
  '';

  installPhase = ''
    mkdir -p $out/share/fonts/opentype/
    cp -v Library/Fonts/* $out/share/fonts/opentype/
  '';
}
