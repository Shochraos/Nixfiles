{ lib }:
dependency:
if (dependency.pname or "") == "patchelf" && (dependency.version or "") == "0.19.3" then
  dependency.overrideAttrs (previous: {
    patches = lib.filter (
      patch:
      !(
        builtins.isAttrs patch && (patch.name or "") == "patchelf-fix-executable-header-load-overlap.patch"
      )
    ) (previous.patches or [ ]);
  })
else
  dependency
