{
  description = "NixOS system configurations";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    dotfiles-bootstrap = {
      url = "git+https://gitlab.com/wd2nf8gqct/dotfiles.bootstrap.git";
      flake = false;
    };

    silentsddm = {
      url = "github:uiriansan/SilentSDDM";
      inputs.nixpkgs.follows = "nixpkgs";
    };

  };

  outputs = { self, nixpkgs, home-manager, dotfiles-bootstrap, silentsddm, ... }@inputs:
  let
    overlay = final: prev: {
      # afdko 5.0.1 exits non-zero autohinting Cantarell-VF.otf; ignore the failure
      cantarell-fonts = prev.cantarell-fonts.overrideAttrs (old: {
        postPatch = (old.postPatch or "") + ''
          substituteInPlace scripts/make-variable-font.py \
            --replace-fail 'subprocess.check_call(' 'subprocess.run('
        '';
      });
      # test_invalidate depends on the build host kernel's keyring behaviour and
      # fails on older kernels (EKEYREVOKED); udiskie is not in cache.nixos.org
      udiskie = prev.udiskie.overridePythonAttrs (old: {
        disabledTests = (old.disabledTests or [ ]) ++ [ "test_invalidate" ];
      });
      ffmpeg-lh         = final.callPackage ./pkgs/ffmpeg-lh.nix {};
      iriun-webcam      = final.callPackage ./pkgs/iriun-webcam.nix {};
      river-tag-watcher = final.callPackage ./pkgs/river-tag-watcher {};
      # The shim looks up CJK faces by static file name, and nixpkgs' default Noto CJK is variable
      jellyfin-mpv-shim = final.symlinkJoin {
        name = "jellyfin-mpv-shim-cjk-${prev.jellyfin-mpv-shim.version}";
        paths = [ prev.jellyfin-mpv-shim ];
        nativeBuildInputs = [ final.makeWrapper ];
        postBuild = ''
          wrapProgram $out/bin/jellyfin-mpv-shim \
            --prefix XDG_DATA_DIRS : ${final.noto-fonts-cjk-sans-static}/share
        '';
      };
    };
  in {
    nixosConfigurations.xiuhcoatl = nixpkgs.lib.nixosSystem {
      specialArgs = { inherit inputs; };
      modules = [
        { nixpkgs.overlays = [ overlay ]; nixpkgs.hostPlatform = "x86_64-linux"; }
        ./hosts/xiuhcoatl/configuration.nix
        ./modules/nixos/common.nix
        ./modules/nixos/nix.nix
        ./modules/nixos/sddm.nix
        silentsddm.nixosModules.default
        home-manager.nixosModules.home-manager
        {
          home-manager.useGlobalPkgs        = true;
          home-manager.useUserPackages      = true;
          home-manager.backupFileExtension  = "backup";
          home-manager.users.lqnw3c        = import ./home/lqnw3c.nix;
        }
      ];
    };

    nixosConfigurations.jorvik = nixpkgs.lib.nixosSystem {
      specialArgs = { inherit inputs; };
      modules = [
        { nixpkgs.overlays = [ overlay ]; nixpkgs.hostPlatform = "x86_64-linux"; }
        ./hosts/jorvik/configuration.nix
        ./modules/nixos/common.nix
        ./modules/nixos/nix.nix
        ./modules/nixos/sddm.nix
        silentsddm.nixosModules.default
        home-manager.nixosModules.home-manager
        {
          home-manager.useGlobalPkgs       = true;
          home-manager.useUserPackages     = true;
          home-manager.backupFileExtension = "backup";
          home-manager.users.bxxjs        = import ./home/bxxjs.nix;
        }
      ];
    };

    nixosConfigurations.bifrost = nixpkgs.lib.nixosSystem {
      specialArgs = { inherit inputs; };
      modules = [
        { nixpkgs.overlays = [ overlay ]; nixpkgs.hostPlatform = "x86_64-linux"; }
        ./hosts/bifrost/configuration.nix
        ./modules/nixos/common.nix
        ./modules/nixos/nix.nix
        ./modules/nixos/sddm.nix
        silentsddm.nixosModules.default
        home-manager.nixosModules.home-manager
        {
          home-manager.useGlobalPkgs       = true;
          home-manager.useUserPackages     = true;
          home-manager.backupFileExtension = "backup";
          home-manager.users.chdxn        = import ./home/chdxn.nix;
        }
      ];
    };


    nixosConfigurations.sleipnir = nixpkgs.lib.nixosSystem {
      specialArgs = { inherit inputs; };
      modules = [
        { nixpkgs.overlays = [ overlay ]; nixpkgs.hostPlatform = "x86_64-linux"; }
        ./hosts/sleipnir/configuration.nix
        ./modules/nixos/common.nix
        ./modules/nixos/nix.nix
        ./modules/nixos/noctalia-greeter.nix
        home-manager.nixosModules.home-manager
        {
          home-manager.useGlobalPkgs   = true;
          home-manager.useUserPackages = true;
          home-manager.users.x0xgo = import ./home/x0xgo.nix;
        }
      ];
    };

    nixosConfigurations.idavoll = nixpkgs.lib.nixosSystem {
      specialArgs = { inherit inputs; };
      modules = [
        { nixpkgs.overlays = [ overlay ]; nixpkgs.hostPlatform = "x86_64-linux"; }
        ./hosts/idavoll/configuration.nix
        ./modules/nixos/nix.nix
      ];
    };
  };
}
