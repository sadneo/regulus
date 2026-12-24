# Local LLM server on an AMD GPU (ROCm), on 127.0.0.1:23785. The GPU drivers
# themselves are hardware and live in src/machines/babel/os.nix.
{
  config,
  lib,
  pkgs,
  ...
}:

{
  options.regulus.llama-cpp.enable = lib.mkEnableOption "the llama.cpp server (ROCm)";

  config = lib.mkIf config.regulus.llama-cpp.enable {
    # Let aidan free the GPU without a password.
    security.sudo.extraRules = [
      {
        groups = [ "wheel" ];
        commands = [
          {
            command = "/run/current-system/sw/bin/systemctl stop llama-cpp";
            options = [ "NOPASSWD" ];
          }
          {
            command = "/run/current-system/sw/bin/systemctl start llama-cpp";
            options = [ "NOPASSWD" ];
          }
        ];
      }
    ];

    services.llama-cpp = {
      enable = true;
      package = pkgs.llama-cpp-rocm;

      openFirewall = false;

      settings = {
        host = "127.0.0.1";
        port = 23785;

        models-dir = "/var/lib/llama-cpp/models";

        # Avoid the ROCm mmap-backed tensor-upload hang (llama.cpp issue #19482).
        # `--no-mmap` was replaced by `--load-mode`; `none` loads without mmap.
        load-mode = "none";

        ctx-size = 16384;
        parallel = 1;
        models-max = 1;

        # GPU offload. 99 usually means "all layers" for normal models.
        n-gpu-layers = 99;

        flash-attn = "on";

        # Similar to OLLAMA_KV_CACHE_TYPE=q8_0.
        # Remove these first if startup fails.
        cache-type-k = "q8_0";
        cache-type-v = "q8_0";

        batch-size = 512;
        ubatch-size = 512;
      };
    };

    # ROCm device access. This matters because llama.cpp needs /dev/kfd and /dev/dri.
    systemd.services.llama-cpp.serviceConfig = {
      SupplementaryGroups = [
        "render"
        "video"
      ];
    };

    environment.systemPackages = with pkgs; [
      llama-cpp-rocm
    ];
  };
}
