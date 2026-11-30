{
  services = {
    earlyoom = {
      enable = true;
      enableNotifications = true;
    };
    cpupower-gui.enable = true;
    thermald.enable = true;
    fstrim.enable = true;

    power-profiles-daemon.enable = false;
    tlp = {
      enable = true;
      settings = {
        CPU_BOOST_ON_BAT = 0;
        CPU_SCALING_GOVERNOR_ON_BATTERY = "powersave";
        START_CHARGE_THRESH_BAT0 = 80;
        STOP_CHARGE_THRESH_BAT0 = 90;
        RUNTIME_PM_ON_BAT = "auto";
      };
    };
  };
}
