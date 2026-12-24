# ── Boot, kernel, initrd ──────────────────────────────────────────────────────
{ pkgs, lib, ... }:
{
  # systemd-boot: simpler than GRUB and gives you the generation menu for free.
  boot.loader.systemd-boot = {
    enable = true;
    # Don't let 40 generations of kernels fill the 1G ESP.
    configurationLimit = 15;
    # Stops a stray keypress at the menu from silently booting an old kernel.
    editor = false;
  };
  boot.loader.efi.canTouchEfiVariables = true;

  # LTS kernel. The NVIDIA module often fails to build on the newest kernel.
  boot.kernelPackages = lib.mkDefault pkgs.linuxPackages;

  # (systemd initrd is now the only option upstream, so no toggle needed.)

  # Quiet, flicker-free boot into the Hyprland greeter.
  boot.kernelParams = [ "quiet" "splash" "rd.udev.log_level=3" ];
  boot.consoleLogLevel = 0;
  boot.plymouth.enable = true;

  # Compressed RAM swap, used before the 16G disk swap partition (priority 5
  # vs -2). Faster than going to disk with 14G of RAM.
  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 50;
  };

  # Let a burst of compilation swap rather than OOM-kill your editor.
  boot.kernel.sysctl = {
    # zram (priority 5) is used before the disk swap partition (priority -2).
    "vm.swappiness" = 180; # sensible when the first swap is RAM-backed (zram)
    "vm.watermark_boost_factor" = 0;
    "vm.watermark_scale_factor" = 125;
    "vm.page-cluster" = 0;
  };

  # Userspace OOM killer — kills the runaway tab/compiler before the machine
  # locks up for two minutes. Much better desktop behaviour than the kernel's.
  systemd.oomd = {
    enable = true;
    enableRootSlice = true;
    enableUserSlices = true;
  };
}
