{
  description = "Homelab flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs =
    { nixpkgs, ... }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-darwin"
      ];
    in
    {
      devShells = nixpkgs.lib.genAttrs systems (
        system:
        let
          pkgs = import nixpkgs { inherit system; };
          incusos-flasher = pkgs.buildGo127Module {
            pname = "incusos-flasher";
            version = "0-unstable-2026-11-20";
            src = pkgs.fetchFromGitHub {
              owner = "lxc";
              repo = "incus-os";
              rev = "95d29ace0fd42d0e42e69919ed44cc1eb3dd8191";
              hash = "sha256-vzxhKdlXIVMW01ixn2rSCZn4lryQ7QO+R/jLXsIxcwg=";
            };
            modRoot = "incus-osd";
            subPackages = [ "cmd/flasher-tool" ];
            vendorHash = "sha256-dX/N+jac1y++XiDKZ/okqsAebn3a+NV0t/y1ApSXJfs=";
            doCheck = false;
          };

          validation = with pkgs; [
            actionlint
            ansible
            ansible-lint
            secretspec
            shellcheck
            tflint
          ];

          security = with pkgs; [
            conftest
            trivy
            zizmor
          ];

          formatters = with pkgs; [
            grafana-alloy
            nixfmt
            opentofu
            prettier
            ruff
            shfmt
            taplo
            treefmt
            yamlfmt
          ];

          utilities = with pkgs; [
            go-task
            jq
            python3
            yq-go
          ];
        in
        {
          ci = pkgs.mkShell {
            packages = validation ++ security ++ formatters ++ utilities;
          };

          default = pkgs.mkShell {
            INCUS_REMOTE = "hxlab";
            INCUS_PROJECT = "homelab";
            packages =
              validation
              ++ security
              ++ formatters
              ++ utilities
              ++ pkgs.lib.optionals pkgs.stdenv.hostPlatform.isLinux [
                incusos-flasher
                pkgs.incus.client
              ]
              ++ (with pkgs; [
                ansible-language-server
                bash-language-server
                nil
                openssl
                pre-commit
                pyright
                sops
                tofu-ls
                uv
                yaml-language-server
              ]);
          };
        }
      );
    };
}
