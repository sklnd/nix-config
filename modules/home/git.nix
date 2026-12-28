{
  lib,
  pkgs,
  ...
}: {
  programs = {
    jujutsu = {
      enable = true;
      settings = {
        user = {
          name = "Chris Skalenda";
          email = lib.mkDefault "chris@skalenda.org";
        };
        ui = {
          default-command = "log";
          editor = "nvim";
          diff-formatter = [
            "difft"
            "--color=always"
            "$left"
            "$right"
          ];
        };
        git = {
          write-change-id-header = true;
        };
        signing = {
          backend = "ssh";
          behavior = "drop";
          key = lib.mkDefault "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQC2BJ5FQhlSs6sJ5i4u2gwMkqnXXNT/tyF81qGQ0zACw7FJwLeIqb4ldp4gpc6Kaa9xGp58xpEGR7u3bE9xYc7MBCX+Dq7j3JmAxacD7CVRoz6j7wx973s3CN5fHy4UFzznxSlmqhDGPLWUb1eiY2sU1W70Lg6XhC6py95TtrWyaT2UvIy1pB4c2N/6GWsYiHhMkuRHcnVcHYQWKLx0xqrBwKsF3QieJbi88MK7EKqEwLnz15qR08CHissEAr0AEpj8OR7UBLU9xpswAfnOnFE/hNhAWaufq1rIE2gYtVEHreIyot1UL9G5YDugklF4fUznX3QQ/P8JUgWX8OaXgqO/lWGhW6F4rXK2yWHXqAtArX9SfgLVYwxrbH/t+mt0eb59HV4+iTHkeIHbg9c2CJg9XTQR+jQZDMdrZ3fmI0LnFwlLtNdctyuzT06UIm1G7+BUVkJBCu/2UpmquCRG4Y69bxaAqRl9GjvBMfVThXNQ4ZjG7UnoCCa56emznvmBnN15BVeI1DkCr7BcB/C93kw5RsI9YA2Bg44WaXQxU3B5SboikC1tCkVP8pGqKICn0KyUcpZy/J7BERl/17HHYKgZbxwgtCT+eHo3AYYBQRs3Jp2yM+kzzT4NtDtpuf1ysjSHVASFFTYHQF0FMpDX186A9nvvKacKFg0lTK+1OFj4AQ==";
        };
        # Ignore Linux srt temporary mount points
        snapshot.auto-track = lib.mkIf pkgs.stdenv.hostPlatform.isLinux ''
          ~root-glob:"{.bashrc,.bash_profile,.zshrc,.zprofile,.profile,.gitconfig,.gitmodules,.ripgreprc,.mcp.json,.vscode,.idea,.claude/commands,.claude/agents}"
        '';
        revsets.git-sign-on-push = "~signed() & mine()";
        remotes.origin = {
          auto-track-created-bookmarks = "*";
        };
        aliases = {
          sync = [
            "git"
            "fetch"
            "--all-remoates"
          ];
          tug = [
            "bookmark"
            "move"
            "--from"
            "heads(::@- & bookmarks())"
            "--to"
            "@-"
          ];
        };
      };
    };

    git = {
      enable = true;
      lfs.enable = true;
      settings = {
        user = {
          name = "Chris Skalenda";
          email = lib.mkDefault "chris@skalenda.org";
        };
        alias = {
          "co" = "checkout";
        };
        "user" = {
          signingkey = "/Users/chris/.ssh/2021-ecdsa";
        };
        "core" = {
          editor = "vim";
          autocrlf = false;
        };
        "push" = {
          default = "current";
        };
        "color" = {
          "status" = {
            added = "green bold";
            changed = "red bold strike";
            untracked = "cyan";
            branch = "yellow black bold ul";
          };
        };
        "pull" = {
          ff = "only";
        };
        "init" = {
          defaultBranch = "main";
        };
        "gpg" = {
          format = "ssh";
        };
      };
      ignores = [
        # Macos
        ".DS_Store"

        # Windows
        "Thumbs.db"
        "ehthumbs.db"
        "Desktop.ini"

        # Local files
        "mise.local.toml"
        ".mise.local.toml"
        ".envrc.local"

        # Misc
        "*.log"

        # Node
        "node_modules/"

        # Python
        ".__pycache__/"
        "*.pyc"
        "*.pyo"

        # VIM
        "*.swp"
        "*.swo"

        # Compiled files
        "*.out"
        "*.class"
        "*.exe"
        "*.dll"
        "*.o"
        "*.so"
      ];
    };
  };
}
