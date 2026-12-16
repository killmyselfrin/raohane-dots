# NixOS and Home Manager

Valora exposes both NixOS and Home Manager modules. The NixOS module enables the system services and package set; Home Manager installs the immutable runtime, seeds mutable native settings and owns the user service.

```nix
{
  inputs.valora.url = "github:killmyselfrin/Velora";

  outputs = { nixpkgs, home-manager, valora, ... }: {
    nixosConfigurations.yourHost = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        valora.nixosModules.default
        home-manager.nixosModules.home-manager
        {
          programs.valora.enable = true;
          home-manager.users.yourName = {
            imports = [ valora.homeModules.default ];
            programs.valora.enable = true;
          };
        }
      ];
    };
  };
}
```

Merge this fragment into an existing flake with `nixpkgs` and `home-manager` inputs. Replace the example host and user names. See the [module definitions](../nix/) for available options.
