{
  lib,
  callPackage,
  fetchurl,
  ghidra,
  jdk21,
  makeWrapper,
  nodejs_24,
  patchelf,
  procps,
  rea,
  python3,
  stdenv,
  versionCheckHook,
  pythonEnvironment ? callPackage ./python.nix { inherit python3; },
}:
let
  reaPackage = rea.override { nodejs = nodejs_24; };
  fridaVersion = "17.31.1";
  fridaModule = fetchurl {
    url = "https://registry.npmjs.org/frida/-/frida-${fridaVersion}.tgz";
    hash = "sha512-qEo7Jj3U/AW17hlbOR8H3ek9n4rhFgFebu0X/ETD9KBruwF1IrTY33ALOa+bKE+2dqNSj2jdkTq9wrOrefonHQ==";
  };
  fridaPrebuild =
    {
      x86_64-linux = {
        platform = "linux-x64";
        hash = "sha256-MN8Npde7MPnSUvPc9an9jvCbajiXJTA2jWbI+lnvTw8=";
      };
      aarch64-linux = {
        platform = "linux-arm64";
        hash = "sha256-wi5luM79dVz3xvYNGN5y/4AGWcETXWx8pCiUXLATeQw=";
      };
      i686-linux = {
        platform = "linux-ia32";
        hash = "sha256-jnpysfjK9ZvRq357S+ElX39XvkYpdkg/93qJWdIVjl8=";
      };
      armv7l-linux = {
        platform = "linux-armv7l";
        hash = "sha256-oWX4wTbnSnxADmD+xpbjy9kPIQNLcBA+XjR63MSC6OU=";
      };
      aarch64-darwin = {
        platform = "darwin-arm64";
        hash = "sha256-Y4Ik+OWHSg3sog9CE4O8SXIiUjHJXibaNDxsOPWaZOc=";
      };
      x86_64-darwin = {
        platform = "darwin-x64";
        hash = "sha256-UhgJO2YYyn8P5hdiuMVfKnlYIZ+3QB01RxGfGsoVpTE=";
      };
    }
    .${stdenv.hostPlatform.system} or null;
  fridaBinding =
    if
      fridaPrebuild != null
      && (stdenv.hostPlatform.isDarwin || stdenv.hostPlatform.isGnu)
      && (
        stdenv.hostPlatform.system != "armv7l-linux" || stdenv.hostPlatform.parsed.abi.name == "gnueabihf"
      )
    then
      fetchurl {
        url = "https://github.com/frida/frida/releases/download/${fridaVersion}/frida-v${fridaVersion}-napi-v8-${fridaPrebuild.platform}.tar.gz";
        inherit (fridaPrebuild) hash;
      }
    else
      null;
  runtimePath = lib.makeBinPath [
    nodejs_24
    procps
    pythonEnvironment
    jdk21
  ];
in
stdenv.mkDerivation {
  inherit (reaPackage) pname version;

  dontUnpack = true;
  dontConfigure = true;
  dontBuild = true;

  nativeBuildInputs = [
    makeWrapper
  ]
  ++ lib.optional (fridaBinding != null && stdenv.hostPlatform.isLinux) patchelf;

  installPhase = ''
    runHook preInstall

    srcPkg="${reaPackage}/lib/node_modules/rea-agents"
    dstPkg="$out/lib/node_modules/rea-agents"
    mkdir -p "$dstPkg/node_modules" "$out/bin"

    shopt -s dotglob nullglob
    for entry in "$srcPkg"/*; do
      name="$(basename "$entry")"
      case "$name" in
        dist|scripts|package.json)
          cp -r --no-preserve=mode "$entry" "$dstPkg/$name"
          ;;
        node_modules)
          ;;
        *)
          ln -s "$entry" "$dstPkg/$name"
          ;;
      esac
    done

    for entry in "$srcPkg/node_modules"/*; do
      ln -s "$entry" "$dstPkg/node_modules/$(basename "$entry")"
    done

    chmod +x "$dstPkg/scripts/rea.mjs"

    ${lib.optionalString (fridaBinding != null) (
      ''
        requiredFridaVersion="$(${lib.getExe nodejs_24} -p "JSON.parse(require('node:fs').readFileSync('$dstPkg/package.json', 'utf8')).optionalDependencies.frida")"
        if [ "$requiredFridaVersion" != "${fridaVersion}" ]; then
          echo "rea frida version mismatch: expected $requiredFridaVersion, got ${fridaVersion}" >&2
          exit 1
        fi
        mkdir "$dstPkg/node_modules/frida"
        tar -xzf ${fridaModule} -C "$dstPkg/node_modules/frida" --strip-components=1
        tar -xzf ${fridaBinding} -C "$dstPkg/node_modules/frida" build/frida_binding.node
      ''
      + lib.optionalString stdenv.hostPlatform.isLinux ''
        patchelf --set-rpath ${
          lib.makeLibraryPath [ stdenv.cc.libc ]
        } "$dstPkg/node_modules/frida/build/frida_binding.node"
      ''
    )}

    for binName in rea rea-agents; do
      makeWrapper ${lib.getExe nodejs_24} "$out/bin/$binName" \
        --add-flags "$dstPkg/scripts/rea.mjs" \
        --set-default GHIDRA_INSTALL_DIR "${ghidra}/lib/ghidra" \
        --prefix PATH : "${runtimePath}"
    done

    runHook postInstall
  '';

  nativeInstallCheckInputs = [ versionCheckHook ];
  versionCheckProgram = "${placeholder "out"}/bin/rea";
  versionCheckProgramArg = "--version";
  doInstallCheck = true;

  passthru = (reaPackage.passthru or { }) // {
    inherit pythonEnvironment;
  };

  meta = reaPackage.meta // {
    platforms = lib.intersectLists reaPackage.meta.platforms ghidra.meta.platforms;
  };
}
