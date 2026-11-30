{
  description = "A custom lil flake/nix channel with all of my packages and nixos modules";

  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";
  };

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f system);
    in
    {
      packages = forAllSystems (
        system:
        import ./pkgs {
          pkgs = import nixpkgs { inherit system; };
        }
      );

      checks = forAllSystems (system: self.packages.${system});

      modules = {
        hostrr = ./modules/hostrr;
        picoshare = ./modules/picoshare;
        syncyomi = ./modules/syncyomi;
      };

      hm-modules = {
        diffnav = ./hm-modules/diffnav;
        cookiecutter = ./hm-modules/cookiecutter;
        hm-utils = ./hm-modules/hm-utils;
        ringboard = ./hm-modules/ringboard;
        xdg-custom-mime-types = ./hm-modules/xdg-custom-mime-types;
        zsh-patina = ./hm-modules/zsh-patina;
        zsh-powerlevel10k = ./hm-modules/zsh-powerlevel10k;
        zsh-utils = ./hm-modules/zsh-utils;
      };
    };
}
