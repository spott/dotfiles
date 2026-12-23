# Normandy-only nix-darwin settings: home-network services and the sandbox users.
# Shared macOS settings live in ./nixdarwin.nix.
{...}: {
  imports = [
    ./sandbox/darwin.nix
  ];

  # Sandbox user configuration
  sandbox = {
    enable = true;
    primaryUser = "spott";
    users = [
      {
        name = "ai";
        # Add your SSH public key from 1Password here:
        # sshPublicKey = "ssh-ed25519 AAAA...";
        sshPublicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEeWZXJFqGzNZhGbODh6ucaqimqE8AKYowtQ2kpzAnAh";
      }
    ];
  };

  environment.etc."resolver/sc.spott.us" = {
    text = ''
      nameserver 10.42.10.2
    '';
    #mode = "0644";
  };

  # Home x86_64-linux builder (with kvm). Merged with the shared nixbuild.net
  # entries in ./nixdarwin.nix.
  nix.buildMachines = [
    {
      hostName = "10.42.0.107";
      supportedFeatures = ["kvm"];
      maxJobs = 10;
      protocol = "ssh-ng";
      speedFactor = 2;
      sshUser = "spott";
      sshKey = "/Users/spott/.ssh/spott.sc.spott.us.pub";
      system = "x86_64-linux";
    }
  ];

  homebrew.casks = [
    "zotero"
    "windows-app"
    "viscosity"
    "raycast"
    "quicklook-json"
    "qlstephen"
    "qlmarkdown"
    "qlcolorcode"
    "orbstack"
    "orcaslicer"
    "obsidian"
    "kicad"
    "macwhisper"
    "key-codes"
    "iina"
    "gnucash"
    "ghostty"
    "herdr-app"
    "firefox"
    "discord"
    "diffusionbee"
    "dash"
    "anki"
  ];
}
