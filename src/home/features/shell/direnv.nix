{
  programs.direnv = {
    enable = true;
    enableFishIntegration = true;

    nix-direnv.enable = true;

    config.global = {
      warn_timeout = 0;
      hide_env_diff = true;
    };
  };
}
