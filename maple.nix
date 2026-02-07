{
  lib,
  stdenv,
  buildFHSEnv,
  makeWrapper,
  mapleSrc ? null,
  licenseSrc ? null,
}:
let

  mapleRunEnv = buildFHSEnv {
    name = "maple-env";

    targetPkgs =
      pkgs:
      (with pkgs; [
        xorg.libX11
        xorg.libXext
        xorg.libXrender
        xorg.libXtst
        xorg.libXcursor
        xorg.libXrandr

        gtk3
        gdk-pixbuf
        atk
        glib
        zlib
        libGL
        stdenv.cc.cc.lib

        # font
        libXi
        fontconfig
        freetype
        alsa-lib
      ]);

    runScript = "";
  };

in
stdenv.mkDerivation rec {
  pname = "maple";
  version = "2025.2";

  src =
    if mapleSrc != null then
      mapleSrc
    else
      throw ''
        Maple installer not provided. Please build with:
          nix-build -E '(import <nixpkgs> {}).callPackage ./default.nix {
            mapleSrc = /path/to/Maple${version}LinuxX64Installer.run;
            licenseSrc = /path/to/license.dat;  # optional if needed
          }'
      '';

  nativeBuildInputs = [
    makeWrapper
  ];

  dontStrip = true;
  dontPatchELF = true;
  dontAutoPatchelf = true;

  fhsEnv = buildFHSEnv {
    name = "maple-installer-fhs";

    targetPkgs =
      pkgs:
      (with pkgs; [
        stdenv.cc.cc.lib
        xorg.libX11
        xorg.libXext
        xorg.libXrender
        xorg.libXtst
        xorg.libXi
        xorg.libXrandr
        xorg.libXft
        glib
        zlib
        libGL
        gtk3
        fontconfig
        freetype
        bash
        coreutils
      ]);

    runScript = "bash";
  };

  unpackPhase = ''
    runHook preUnpack

    # Copy installer to a writable location
    cp ${src} installer.run
    chmod +x installer.run

    runHook postUnpack
  '';

  buildPhase = ''
    runHook preBuild

    # Run installer in unattended mode
    # Test the install 
    ${fhsEnv}/bin/maple-installer-fhs -c "
            ./installer.run \
            --mode unattended \
            --installdir $out \
            --desktopshortcut 0 \
            --defaultapp 0 \
            --enableUpdates 0 \
            --checkForUpdatesNow 0 \
            --licenseType "network"
            # --licenseType ${if licenseSrc != null then "single" else "network"}
    "

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall


    ${lib.optionalString (licenseSrc != null) ''
      mkdir -p $out/license/
      cp ${licenseSrc} $out/license/license.dat
    ''}

    for FILE in $(ls $out/bin); do
      FILE_PATH="$out/bin/$FILE"
      if [[ -x $FILE_PATH ]]; then
        mv $FILE_PATH $FILE_PATH-unwrapped
        makeWrapper ${mapleRunEnv}/bin/maple-env $FILE_PATH --add-flags "$FILE_PATH-unwrapped"
      fi
    done


    runHook postInstall
  '';

  meta = {
    description = "Maple a symbolic and numeric computing environment.";
    homepage = "https://www.maplesoft.com/";
    # license = lib.licenses.unfree;
    maintainers = with lib.maintainers; [ ];
  };
}

# wrapProgram "$exe" \
#   --prefix LD_LIBRARY_PATH : "$out/lib:${lib.makeLibraryPath buildInputs}"
