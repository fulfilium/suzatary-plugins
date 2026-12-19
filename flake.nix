{
  description = "Suzatary's plugins: one bundle each, its component built for wasm32-wasip2";

  inputs = {
    # The host at the commit `wit/contract.lock` names: its `plugin-check`, and its pins of nixpkgs,
    # crane and the Rust toolchain, so a plugin builds with the toolchain core builds its own with.
    # Move this url and the lock together.
    suzatary-core.url = "github:fulfilium/suzatary-core/ea423ea61385e0bb56d1667e8e33e56f1e438bb5";
    nixpkgs.follows = "suzatary-core/nixpkgs";
    flake-utils.follows = "suzatary-core/flake-utils";
    crane.follows = "suzatary-core/crane";
    rust-overlay.follows = "suzatary-core/rust-overlay";
  };

  outputs = { self, suzatary-core, nixpkgs, flake-utils, crane, rust-overlay }:
    flake-utils.lib.eachSystem [ "x86_64-linux" "aarch64-linux" ] (system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
        inherit (nixpkgs) lib;

        # Core's plugin toolchain, rustup's 1.98.1 with the wasm32-wasip2 std, with the native
        # tests' lints and formatter beside it.
        rust = (rust-overlay.lib.mkRustBin { } pkgs).stable."1.98.1".minimal.override {
          targets = [ "wasm32-wasip2" ];
          extensions = [ "clippy" "rustfmt" ];
        };
        craneLib = (crane.mkLib pkgs).overrideToolchain rust;

        src = lib.fileset.toSource {
          root = ./.;
          fileset = lib.fileset.unions [ ./Cargo.toml ./Cargo.lock ./wit ./plugins ];
        };
        common = {
          pname = "suzatary-plugins";
          version = "0";
          inherit src;
          strictDeps = true;
        };
        cargoVendorDir = craneLib.vendorCargoDeps { cargoLock = ./Cargo.lock; };

        # Every directory under plugins/ is a bundle, named by its directory.
        names = builtins.attrNames (lib.filterAttrs (_: kind: kind == "directory") (builtins.readDir ./plugins));
        manifest = name: lib.importTOML ./plugins/${name}/plugin.toml;
        # A sink or a source names a schema; a lookup writes no table and names none.
        schemas = name: lib.optional ((manifest name) ? schema) (manifest name).schema;

        # Cargo hashes the `host:` line of `rustc -vV` into each build script and proc macro, and
        # each crate that uses one takes that hash into its own. Those hashes name every symbol and
        # fix the order of the component's code, so a build on another host gave other bytes.
        # This wrapper makes every system report one host. Cargo uses the name as a label only:
        # host-side units are still built by the system's own rustc, for the system itself.
        rustc-same-host = pkgs.writeShellScript "rustc-same-host" ''
          if [ "$2" = -vV ]; then
            "$@" | ${pkgs.gnused}/bin/sed 's/^host: .*/host: x86_64-unknown-linux-gnu/'
          else
            exec "$@"
          fi
        '';

        # One bundle: the crate its directory holds, built as a component, beside its manifest, schema and tapes,
        # in `$out/<name>/`. Its bytes are the same on every system. The vendored sources' store
        # path is spelt `/vendor`, and `rustc-same-host` fixes the crate hashes.
        built = name:
          let
            crate = (lib.importTOML ./plugins/${name}/Cargo.toml).package;
            inherit (manifest name) component;
            # Cargo names the artifact after the library, with `_` where the package has `-`.
            artifact = lib.replaceStrings [ "-" ] [ "_" ] crate.name;
          in
          craneLib.mkCargoDerivation (common // {
            pname = name;
            inherit (crate) version;
            inherit cargoVendorDir;
            cargoArtifacts = null;
            doCheck = false;
            doInstallCargoArtifacts = false;
            RUSTFLAGS = "--remap-path-prefix=${cargoVendorDir}=/vendor";
            RUSTC_WRAPPER = rustc-same-host;
            buildPhaseCargoCommand = ''
              cargo rustc --offline --frozen --release --target wasm32-wasip2 -p ${crate.name} --crate-type cdylib
            '';
            installPhaseCommand = ''
              mkdir -p "$out/${name}"
              cp plugins/${name}/plugin.toml "$out/${name}/plugin.toml"
              cp target/wasm32-wasip2/release/${artifact}.wasm "$out/${name}/${component}"
              ${lib.concatMapStringsSep "\n" (schema: ''cp -L plugins/${name}/${schema} "$out/${name}/${schema}"'') (schemas name)}
              cp -r plugins/${name}/tapes "$out/${name}/tapes"
            '';
          });

        # A bundle with no crate of its own runs another bundle's component: the one its manifest's
        # `component` names. It has that bundle's bytes, its own manifest and its own tapes.
        hasCrate = name: builtins.pathExists ./plugins/${name}/Cargo.toml;
        shares = name:
          let
            inherit (manifest name) component;
            fromName = lib.removeSuffix ".wasm" component;
            from = bundles.${fromName};
          in
          pkgs.runCommand name { } ''
            mkdir -p "$out/${name}"
            cp ${./plugins/${name}/plugin.toml} "$out/${name}/plugin.toml"
            cp ${from}/${fromName}/${component} "$out/${name}/${component}"
            ${lib.concatMapStringsSep "\n" (schema: ''cp ${from}/${fromName}/${schema} "$out/${name}/${schema}"'') (schemas name)}
            cp -r ${./plugins/${name}/tapes} "$out/${name}/tapes"
          '';
        bundles = lib.genAttrs names (name: if hasCrate name then built name else shares name);

        # Every bundle in one tree, one directory each, as a deployment fetches them.
        plugins = pkgs.symlinkJoin {
          name = "suzatary-plugins";
          paths = builtins.attrValues bundles;
        };

        plugin-check = suzatary-core.packages.${system}.plugin-check;

        # `nix run .#check -- plugins/<name>`: core's admission laws over that bundle as this tree
        # builds it. It prints the admission record when every law holds.
        check = pkgs.writeShellApplication {
          name = "check";
          text = ''
            if [ "$#" -lt 1 ]; then
              echo "usage: nix run .#check -- plugins/<name> [plugin-check's options]" >&2
              exit 2
            fi
            name="$(basename "$1")"
            shift
            case "$name" in
              ${lib.concatMapStrings (name: "${name}) bundle=${bundles.${name}}/${name} ;;\n") names}
              *)
                echo "check: plugins/ has no bundle $name" >&2
                exit 2
                ;;
            esac
            exec ${lib.getExe plugin-check} "$bundle" "$@"
          '';
        };

        # The digests a version is published by: each bundle's component and, where it has one, schema, as
        # `sha256sum` prints them from the tree `plugins` builds.
        sums = pkgs.runCommand "SHA256SUMS" { } ''
          cd ${plugins}
          sha256sum ${lib.concatMapStringsSep " " (name: lib.concatMapStringsSep " " (file: "${name}/${file}") ([ (manifest name).component ] ++ schemas name)) names} >"$out"
        '';

        # What `wit/contract.lock` says against the files: the vendored ones, and core's at the
        # commit the `suzatary-core` input pins.
        lock = lib.importTOML ./wit/contract.lock;
        relative = root: path: lib.removePrefix "${toString root}/" (toString path);
        listed = root: lib.filter (file: file != "contract.lock")
          (map (relative root) (lib.filesystem.listFilesRecursive root));
        coreWit = "${suzatary-core}/app/wit";
        digest = path: builtins.hashFile "sha256" path;
        refusals =
          lib.optional (suzatary-core.rev != lock.core)
            "the suzatary-core input is at ${suzatary-core.rev}, and the lock names ${lock.core}"
          ++ lib.optional (lib.sort lib.lessThan (listed ./wit) != lib.attrNames lock.sha256)
            "wit/ holds ${toString (listed ./wit)}, and the lock names ${toString (lib.attrNames lock.sha256)}"
          ++ lib.optional (listed ./wit != listed coreWit)
            "wit/ holds ${toString (listed ./wit)}, and core's app/wit/ ${toString (listed coreWit)}"
          ++ lib.concatMap
            (file:
              lib.optional (digest ./wit/${file} != lock.sha256.${file}) "wit/${file} is not the digest the lock names"
              ++ lib.optional (digest "${coreWit}/${file}" != lock.sha256.${file}) "core's app/wit/${file} is not the digest the lock names")
            (lib.attrNames lock.sha256);

        native = common // { cargoArtifacts = craneLib.buildDepsOnly common; };
      in
      {
        packages = bundles // {
          inherit plugins check plugin-check sums;
        };

        checks = bundles // {
          # Core's admission laws over each bundle, offline, over its tapes.
          admitted = pkgs.runCommand "admitted" { } ''
            touch "$out"
            ${lib.concatMapStrings (name: ''
              ${lib.getExe plugin-check} ${bundles.${name}}/${name} >>"$out"
            '') names}
          '';
          # The committed SHA256SUMS is the build's.
          sums = pkgs.runCommand "sums" { } ''
            diff -u ${./SHA256SUMS} ${sums}
            touch "$out"
          '';
          contract = pkgs.runCommand "contract" { } ''
            ${lib.concatMapStrings (refusal: "echo ${lib.escapeShellArg refusal} >&2\n") refusals}
            ${if refusals == [ ] then "touch \"$out\"" else "exit 1"}
          '';
          # The merge gate against invented terms.
          pr-scan = pkgs.runCommand "pr-scan" { nativeBuildInputs = [ pkgs.git pkgs.perl ]; } ''
            HOME="$TMPDIR" bash ${./scripts}/test-pr-scan.sh
            touch "$out"
          '';
          test = craneLib.cargoTest native;
          clippy = craneLib.cargoClippy (native // { cargoClippyExtraArgs = "--all-targets -- -D warnings"; });
          fmt = craneLib.cargoFmt common;
        };

        devShells.default = craneLib.devShell { };
      });
}
