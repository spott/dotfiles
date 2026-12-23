# herdr-core (`hc`): the background service behind the Herdr desktop app, and
# what each remote machine runs too. Not in nixpkgs, so this repackages the
# upstream release binary. hc sees it lives in /nix/store and won't self-update.
#
# To bump: copy version and hashes from https://releases.herdr.dev/core/latest.json
{
  lib,
  stdenvNoCC,
  fetchurl,
}: let
  version = "0.1.23";
  targets = {
    aarch64-darwin = {
      name = "macos-aarch64";
      sha256 = "42627cb9328d181b80aaa82f64e4f404fd7df12f9f8c723269d7208d5ea76d09";
    };
    x86_64-linux = {
      name = "linux-x86_64";
      sha256 = "c2779a183d8dae5183e08a3492b7fcb24e95d5da26386428365a884a9c02066d";
    };
    aarch64-linux = {
      name = "linux-aarch64";
      sha256 = "7ea2d4a3ed1d5b8b93331f72666aabf6e219dc73c1791a84ab4ff4a6ef93483d";
    };
  };
  system = stdenvNoCC.hostPlatform.system;
  target = targets.${system} or (throw "herdr-core: no release for ${system}");
in
  stdenvNoCC.mkDerivation {
    pname = "herdr-core";
    inherit version;

    src = fetchurl {
      url = "https://releases.herdr.dev/core/${version}/herdr-core-${target.name}.tar.gz";
      inherit (target) sha256;
    };
    sourceRoot = ".";

    dontConfigure = true;
    dontBuild = true;
    # Stripping or patching would break the macOS code signature.
    dontFixup = true;

    # On macOS run the binary inside the signed bundle, as upstream's installer
    # does, so privacy permissions attach to "Herdr Core".
    installPhase = ''
      runHook preInstall
      mkdir -p $out/bin $out/share/doc/herdr-core
      if [ -d "Herdr Core.app" ]; then
        mkdir -p $out/libexec
        cp -R "Herdr Core.app" $out/libexec/
        ln -s "$out/libexec/Herdr Core.app/Contents/MacOS/herdr-core" $out/bin/herdr-core
      else
        install -m755 herdr-core $out/bin/herdr-core
      fi
      ln -s herdr-core $out/bin/hc
      cp LICENSE THIRD-PARTY-NOTICES $out/share/doc/herdr-core/
      runHook postInstall
    '';

    meta = {
      description = "Terminals for coding agents";
      homepage = "https://github.com/herdrdev/herdr-core";
      license = lib.licenses.asl20;
      mainProgram = "hc";
      platforms = builtins.attrNames targets;
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    };
  }
