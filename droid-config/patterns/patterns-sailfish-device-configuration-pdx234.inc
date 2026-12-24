# Feel free to disable non-critical HA parts during devel by commenting lines out
# Generated in hadk by executing: rpm/dhd/helpers/add_new_device.sh

%package -n patterns-sailfish-device-configuration-pdx234
Summary: Jolla Configuration pdx234
Requires: patterns-sailfish-device-configuration-common-pdx234
Requires: patterns-sailfish-device-adaptation-pdx234

# For devices with cellular modem. Those without one, please comment out:
Requires: patterns-sailfish-cellular-apps

# Early stages of porting benefit from these:
Requires: patterns-sailfish-device-tools

Requires: sailfish-content-graphics-z%{icon_res}
# Settings > Look and feel > Display scaling offers 1.5 to 2.5; each needs its icon set
# (2.25 uses the 2.5 one).
Requires: sailfish-content-graphics-default-z1.5
Requires: sailfish-content-graphics-closed-z1.5
Requires: sailfish-content-graphics-default-z1.75
Requires: sailfish-content-graphics-closed-z1.75
Requires: sailfish-content-graphics-default-z2.0
Requires: sailfish-content-graphics-closed-z2.0
Requires: sailfish-content-graphics-default-z2.5
Requires: sailfish-content-graphics-closed-z2.5

# For multi-SIM devices
#Requires: jolla-settings-networking-multisim

# For devices which support NFC
Requires: jolla-settings-system-nfc
Requires: nfcd-dbuslog-plugin
Requires: nfcd-mce-plugin

# Introduced starting Sailfish OS 2.0.4.x:
# 3rd party accounts like Twitter, VK, cloud services, etc
Requires: jolla-settings-accounts-extensions-3rd-party-all

# Introduced starting Sailfish OS 2.1.1.26
# Required for Jolla Store Access
Requires: patterns-sailfish-consumer-generic

# For Mozilla location services (online)
Requires: geoclue-provider-mlsdb

# Devices with 2G or more memory should also include this booster
# to improve camera startup times and the like
#Requires: mapplauncherd-booster-silica-qt5-media

%description -n patterns-sailfish-device-configuration-pdx234
Pattern with packages for pdx234 configurations

%files -n patterns-sailfish-device-configuration-pdx234
