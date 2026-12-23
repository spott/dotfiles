{pkgs, ...}: {
  imports = [
    ./packages/docker.nix
    ./packages/iac.nix
    ./packages/shell.nix
    ./packages/extra.nix
    ./packages/development.nix
    ./packages/ai.nix
    ./pi
    ./packages/gui.nix
    ./packages/images.nix

    ./nix/claude-code.nix
    ./nix/direnv.nix
    ./nix/git.nix
    ./nix/fzf.nix
    ./nix/bat.nix
    ./nix/tmux.nix
    ./nix/ssh.nix
    ./nix/menubar-stats.nix
    ./nvim

    ./1Password
    ./ghostty

    ./zsh
    ./nix/vscode.nix
  ];

  # Home Manager needs a bit of information about you and the
  # paths it should manage.
  home.username = "spott";
  home.homeDirectory = "/Users/spott";
  home.stateVersion = "24.11";
  programs.home-manager.enable = true;

  # herdr TUI multiplexer, Normandy only. Kept out of packages/ai.nix because
  # that module also feeds devbox (iac's orchard image), which runs
  # herdr-core (`hc`) as a headless service instead.
  home.packages = [
    pkgs.unstable.herdr
    # Needed by the Herdr desktop app (the herdr-app cask in normandy-darwin.nix).
    (pkgs.callPackage ./packages/herdr-core.nix {})
  ];

  # Written directly because home-manager release-26.05 has no programs.herdr
  # module. Makes `herdr --remote` run plain ssh against ~/.ssh/config, without
  # herdr's generated wrapper config (keepalives, private control socket).
  xdg.configFile."herdr/config.toml".source = (pkgs.formats.toml {}).generate "herdr-config.toml" {
    remote.manage_ssh_config = false;
  };
}
