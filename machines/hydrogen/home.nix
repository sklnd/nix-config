_: {
  home = {
    username = "chris";
    homeDirectory = "/home/chris";
  };

  services.rex.enable = true;
  programs.rex.config = builtins.readFile ../../config/rex/init.lua;
}
