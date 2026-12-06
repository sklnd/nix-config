{
  lib,
  pkgs,
  config,
  ...
}: let
  cfg = config.sk.home.sshAgent;
  p10kJjStatus = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/sklnd/p10k-jj-status/8b6ed3b5da6fc67c1af094510972a32788686c9e/p10k-jj-status.plugin.zsh";
    hash = "sha256-rsJgBU72vKol7iUiDy3QkIZghLej1kBla3/2uTRQ8Uk=";
  };
in {
  options.sk.home.sshAgent = {
    enable = lib.mkEnableOption "using a custom SSH agent socket";

    socketPath = lib.mkOption {
      type = lib.types.str;
      default =
        if pkgs.stdenv.hostPlatform.isLinux
        then "$XDG_RUNTIME_DIR/keyguard-ssh-agent.sock"
        else "${config.home.homeDirectory}/.keyguard/ssh-agent.sock";
      description = "Path to the SSH agent socket exported as SSH_AUTH_SOCK.";
    };
  };

  config = {
    home = {
      file.".p10k.zsh".text = builtins.readFile ../../config/zsh/p10k.zsh;
      packages = with pkgs; [
        zsh-powerlevel10k
      ];
    };

    programs = {
      zsh = {
        enable = true;
        dotDir = "${config.xdg.configHome}/zsh";
        initContent = lib.mkMerge [
          (lib.mkBefore ''
            # Powerlevel10k Zsh theme
            source ${pkgs.zsh-powerlevel10k}/share/zsh-powerlevel10k/powerlevel10k.zsh-theme
            source ${p10kJjStatus}
          '')
          (lib.mkOrder 550 (builtins.readFile ../../config/zsh/zshrc))
          (lib.mkOrder 1000 (lib.optionalString cfg.enable ''
            export SSH_AUTH_SOCK="${cfg.socketPath}"
          ''))
        ];
        oh-my-zsh = {
          enable = true;
          plugins = [
            "git"
            "scd"
            "dotenv"
          ];
        };
      };
    };
  };
}
