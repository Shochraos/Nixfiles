{
  lib,
  fetchurl,
  hyprland,
  hyprlandPlugins,
  cmake,
  ninja,
  python3,
}:
let
  revision = "9daf84643781286443a1fcb949c0e76abfa9bd75";
in
hyprlandPlugins.mkHyprlandPlugin (finalAttrs: {
  pluginName = "cua-hyprland-plugin";
  version = "0.82.1";

  src = fetchurl {
    url = "https://github.com/trycua/cua/releases/download/cua-driver-rs-v${finalAttrs.version}/cua-hyprland-plugin-${finalAttrs.version}-${revision}.tar.gz";
    hash = "sha256-BRlh+A491yE99wNrk63NN+t5X9oj/tnBUnlMPOlzQAg=";
  };

  nativeBuildInputs = [
    cmake
    ninja
    python3
  ];

  cmakeBuildType = "Release";
  cmakeFlags = [
    (lib.cmakeBool "CUA_HYPRLAND_BUILD_PLUGIN" true)
    (lib.cmakeBool "CUA_HYPRLAND_INPUT" true)
    (lib.cmakeBool "CUA_HYPRLAND_TEST_INPUT" false)
    (lib.cmakeBool "CUA_HYPRLAND_INPUT_TRACE" false)
    (lib.cmakeFeature "CUA_HYPRLAND_TEST_OPERATOR_KEY" "")
    (lib.cmakeFeature "CUA_HYPRLAND_EXPECTED_VERSION" hyprland.version)
    (lib.cmakeBool "BUILD_TESTING" true)
  ];

  doCheck = true;
  preCheck = ''
    export CUA_HYPRLAND_REQUIRE_XKBCOMMON=1
  '';

  postInstall = ''
    mv "$out/lib/cua/hyprland/cua-hyprland-plugin.so" "$out/lib/libcua-hyprland-plugin.so"
    rmdir "$out/lib/cua/hyprland" "$out/lib/cua"
    install -Dm644 "$NIX_BUILD_TOP/$sourceRoot/LICENSE.md" "$out/share/licenses/cua-hyprland-plugin/LICENSE"
    install -Dm644 "$NIX_BUILD_TOP/$sourceRoot/SOURCE-PROVENANCE.json" "$out/share/cua-hyprland-plugin/SOURCE-PROVENANCE.json"
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    module="$out/lib/libcua-hyprland-plugin.so"
    $READELF -d "$module" | grep -q 'Shared library: \[libstdc++\.so'
    commit=$(sed -n 's/^#define GIT_COMMIT_HASH *"\([0-9a-f]*\)".*/\1/p' "${lib.getDev hyprland}/include/hyprland/src/version.h")
    test -n "$commit"
    grep -aq "$commit" "$module"
    runHook postInstallCheck
  '';

  meta = {
    description = "Cua input v3 plugin (agent seats and exact-target foreground) for Hyprland";
    homepage = "https://github.com/trycua/cua/tree/cua-driver-rs-v0.82.1/libs/cua-driver/hyprland-plugin";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
  };
})
