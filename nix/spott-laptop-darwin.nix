# Spott-Laptop-only nix-darwin settings. Shared macOS settings live in
# ./nixdarwin.nix.
{...}: {
  # No local Linux builder on the laptop. (Its VM image also can't be built on
  # a fresh machine without an existing aarch64-linux builder.)
  nix-rosetta-builder.enable = false;

  homebrew.casks = [
    "obsidian"
    "raycast"
    "windows-app"
    "ghostty"
    "dash"
    "firefox"
    "quicklook-json"
    "qlmarkdown"
  ];
}
