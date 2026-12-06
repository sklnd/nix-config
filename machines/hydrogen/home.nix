_: {
  home = {
    username = "chris";
    homeDirectory = "/home/chris";
  };

  services.rex.enable = true;
  programs.rex.config = builtins.readFile ../../config/rex/init.lua;
  systemd.user.services.rex.Service.Environment = ["SSH_AUTH_SOCK=%t/quail-ssh-agent.sock"];
}
