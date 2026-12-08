#!/bin/sh
# Read-only inventory collection on CX204Y-24GT-M-S
echo "### DATE"; date -u
echo "### UNAME"; uname -a
echo "### PROC_VERSION"; cat /proc/version
echo "### CPUINFO"; cat /proc/cpuinfo
echo "### MEMINFO"; head -5 /proc/meminfo
echo "### CMDLINE"; cat /proc/cmdline
echo "### UPTIME"; uptime
echo "### OS_RELEASE"; cat /etc/os-release
echo "### SONIC_VERSION"; cat /etc/sonic/sonic_version.yml 2>/dev/null
echo "### MANUFACTURER"; cat /etc/sonic/manufacturer.json 2>/dev/null
echo "### OEM"; cat /etc/sonic/OEM 2>/dev/null
echo "### DPKG"; dpkg -l 2>/dev/null
echo "### DPKG_STATUS_SAI"; dpkg -l 2>/dev/null | grep -Ei 'sai|marvell|cpss|syncd|sonic-platform|linux-image'
echo "### APT_SOURCES"; cat /etc/apt/sources.list 2>/dev/null; ls /etc/apt/sources.list.d 2>/dev/null; cat /etc/apt/sources.list.d/* 2>/dev/null
echo "### PIP"; pip list 2>/dev/null | head -100
echo "### PYTHON"; python3 --version 2>&1; python --version 2>&1
echo "### GCC"; gcc --version 2>&1 | head -2; ld --version 2>&1 | head -2
echo "### LSB_RELEASE"; cat /etc/debian_version 2>/dev/null
echo "### LSBLK"; lsblk -o NAME,SIZE,TYPE,FSTYPE,LABEL,UUID,MOUNTPOINT 2>/dev/null
echo "### BLKID"; sudo blkid 2>/dev/null
echo "### FDISK"; sudo fdisk -l /dev/mmcblk0 2>/dev/null
echo "### DF"; df -h 2>/dev/null
echo "### MOUNT"; mount 2>/dev/null
echo "### MTD"; cat /proc/mtd 2>/dev/null
echo "### MMC_INFO"; cat /sys/block/mmcblk0/device/manufacturer /sys/block/mmcblk0/device/name /sys/block/mmcblk0/device/csd /sys/block/mmcblk0/device/fwrev 2>/dev/null
echo "### MMC_BOOT"; ls -la /dev/mmcblk0boot* 2>/dev/null
echo "### DOCKER_IMAGES"; docker images --digests 2>/dev/null
echo "### DOCKER_PS"; docker ps -a 2>/dev/null
echo "### DOCKER_INFO"; docker info 2>/dev/null
echo "### DOCKER_INSPECT"; docker inspect $(docker ps -aq 2>/dev/null) 2>/dev/null | head -300
echo "### NET_LINK"; ip -d link show 2>/dev/null
echo "### IP_ADDR"; ip addr show 2>/dev/null
echo "### ROUTE"; ip route show 2>/dev/null
echo "### BRIDGE"; bridge link show 2>/dev/null; bridge vlan show 2>/dev/null | head -60
echo "### ETHTOOL"; for i in $(ls /sys/class/net); do echo "--- $i"; ethtool -i $i 2>/dev/null; done
echo "### SYS_CLASS_NET"; ls -la /sys/class/net 2>/dev/null
echo "### PCI"; lspci -vv 2>/dev/null
echo "### USB"; lsusb -t 2>/dev/null; lsusb 2>/dev/null
echo "### PLATFORM_DEVICES"; ls /sys/bus/platform/devices 2>/dev/null
echo "### I2C_DEV"; ls /sys/class/i2c-dev 2>/dev/null; for b in $(ls /sys/class/i2c-dev 2>/dev/null | sed 's/i2c-//'); do echo "--- bus $b"; sudo i2cdetect -y $b 2>/dev/null; done
echo "### SENSORS"; which sensors 2>/dev/null && sensors 2>/dev/null
echo "### THERMAL"; for z in /sys/class/thermal/thermal_zone*; do echo "$z: $(cat $z/type 2>/dev/null) $(cat $z/temp 2>/dev/null)"; done 2>/dev/null
echo "### HWMON"; grep -H . /sys/class/hwmon/hwmon*/name 2>/dev/null; for h in /sys/class/hwmon/hwmon*; do echo "--- $h"; grep -H . $h/*input* $h/*label* 2>/dev/null; done
echo "### Eeprom"; ls /sys/bus/i2c/devices/*/eeprom 2>/dev/null; for e in /sys/bus/i2c/devices/*/eeprom; do echo "--- $e"; sudo hexdump -C $e 2>/dev/null | head -8; done
echo "### SFP"; ls /sys/class/net/*/device 2>/dev/null; for p in /sys/class/net/*/; do n=$(basename $p); echo "--- $n"; cat $p/device/uevent 2>/dev/null | head -5; done
echo "### PORT_CONFIG"; find /usr/share/sonic/device/arm64-asterfusion_cx204y_24gt_c-r0 -maxdepth 3 -type f 2>/dev/null | head -50
echo "### PLATFORM_PKG_FILES"; dpkg -L sonic-platform-asterfusion-x204y-24gt 2>/dev/null
echo "### SYSTEMD_PLATFORM"; systemctl list-unit-files 2>/dev/null | grep -Ei 'x204|platform|sensors|pmon|syncd|swss|bgp' | head -40
echo "### SYS_MODULE_SRCVERSION"; for m in /sys/module/*; do s=$(cat $m/srcversion 2>/dev/null); [ -n "$s" ] && echo "$(basename $m) $s"; done 2>/dev/null | head -80
echo "### LSMOD"; lsmod 2>/dev/null
echo "### MODINFO_EXTRA"; for k in /lib/modules/5.10.34-103/extra/*.ko; do echo "--- $k"; modinfo $k 2>/dev/null; done
echo "### MODVER magic"; cat /lib/modules/5.10.34-103/extra/*.ko 2>/dev/null | strings | grep -m5 'vermagic='
echo "### PROC_CONFIG"; ls -la /proc/config.gz 2>/dev/null
echo "### FW_ENV"; cat /etc/fw_env.config 2>/dev/null; ls /usr/sbin/fw_printenv /usr/bin/fw_printenv 2>/dev/null
echo "### ENV"; env 2>/dev/null
echo "### CRON"; ls -la /etc/cron* 2>/dev/null; cat /etc/crontab 2>/dev/null
echo "### SONIC_SERVICES"; systemctl list-units --type=service --all 2>/dev/null | head -80
echo "### DONE"; date -u
