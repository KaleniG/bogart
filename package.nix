{ lib
, stdenv
, makeWrapper
, makeDesktopItem
, copyDesktopItems
, winePackages
  # Not called "wine", or callPackage would fill in the stable 11.0.
, winePackage ? (if lib.versionAtLeast winePackages.stable.version "11.21" then winePackages.stable else winePackages.unstable)
, coreutils
, findutils
, gnugrep
, gnused
, libx11
, libnotify
, p7zip
, util-linux
, xdotool
  # Where the game is kept, e.g. "$HOME/Games/Bogart".
  # null: ~/.local/share/bogart
, gameFolder ? null
}:

let
  wrapperArgs = [
    "--set" "BOGART_PACKAGED" "1"
    "--prefix" "PATH" ":" (lib.makeBinPath [
      winePackage coreutils findutils gnugrep gnused libnotify p7zip util-linux xdotool
    ])
  ] ++ lib.optionals (gameFolder != null) [
    # Double quotes, so that $HOME in it works.
    "--run" ''export BOGART_DIR="''${BOGART_DIR:-${gameFolder}}"''
  ];
in
stdenv.mkDerivation {
  pname = "bogart";
  version = "1.0.0";

  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [ ./bogart ./icon.png ./bars.c ];
  };

  nativeBuildInputs = [ makeWrapper copyDesktopItems ];
  buildInputs = [ libx11 ];
  dontConfigure = true;
  buildPhase = ''
    runHook preBuild
    $CC -O2 -Wall -Wextra -o bars bars.c -lX11
    runHook postBuild
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "bogart";
      desktopName = "Bogart";
      comment = "Run and jump through old walls";
      exec = "bogart";
      icon = "bogart";
      categories = [ "Game" ];
      startupWMClass = "bogart.exe";
    })
  ];

  installPhase = ''
    runHook preInstall
    install -Dm755 bogart $out/bin/bogart
    install -Dm644 icon.png $out/share/icons/hicolor/256x256/apps/bogart.png
    install -Dm755 bars $out/libexec/bogart/bars
    runHook postInstall
  '';

  postFixup = ''
    wrapProgram $out/bin/bogart ${lib.escapeShellArgs wrapperArgs} --set BOGART_BARS $out/libexec/bogart/bars
  '';

  meta = {
    description = "Setup and launcher for Bogart (2006) with Wine; the game itself is not included";
    homepage = "https://github.com/KaleniG/bogart";
    license = lib.licenses.mit;
    mainProgram = "bogart";
    platforms = [ "x86_64-linux" ];
  };
}
