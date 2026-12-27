{
  den.aspects.crypto = {
    nixos = _: {
      services.tor = {
        enable = true;
        client = {
          enable = true;
          socksListenAddress.port = 9050;
        };
      };
    };

    provides.to-users.homeManager =
      { lib, pkgs, ... }:
      let
        featherLocalTor =
          pkgs.runCommandLocal "feather-local-tor"
            {
              nativeBuildInputs = [ pkgs.makeWrapper ];
            }
            ''
              makeWrapper ${lib.getExe pkgs.feather} $out/bin/feather --add-flags --use-local-tor
              cp -r ${pkgs.feather}/share $out/share
            '';

        electrum = pkgs.electrum.override {
          python3 = pkgs.python3.override {
            packageOverrides = _: previous: {
              aiorpcx =
                (previous.aiorpcx.override { pytest-asyncio_0 = previous.pytest-asyncio; }).overridePythonAttrs
                  (old: {
                    patches = [
                      (pkgs.fetchpatch2 {
                        url = "https://github.com/kyuupichan/aiorpcX/commit/b8ce32889c45c98b44c4e247ec0b0ae206e9ee91.patch?full_index=1";
                        hash = "sha256-t4+X9OqEQAzCAyfJk4LBAMCLxBEDQfv5TnB/66LTOxU=";
                      })
                    ]
                    ++ lib.drop 1 old.patches;
                  });
              construct-classes = previous.construct-classes.override {
                flit-core = previous.flit-core_3;
              };
            };
          };
        };
      in
      {
        home.packages = [
          electrum
          featherLocalTor
        ];
      };
  };
}
