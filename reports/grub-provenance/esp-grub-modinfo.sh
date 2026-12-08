#!/bin/bash

# User-controllable options
grub_modinfo_target_cpu=arm64
grub_modinfo_platform=efi
grub_disk_cache_stats=0
grub_boot_time_stats=0
grub_have_font_source=0

# Autodetected config
grub_have_asm_uscore=0
grub_bss_start_symbol=""
grub_end_symbol=""

# Build environment
grub_target_cc='aarch64-onie-linux-gnu-gcc'
grub_target_cc_version='aarch64-onie-linux-gnu-gcc (crosstool-NG 1.24.0 - ONIE-2023.05-dirty) 8.3.0'
grub_target_cflags=' -Os -Wall -W -Wshadow -Wpointer-arith -Wundef -Wchar-subscripts -Wcomment -Wdeprecated-declarations -Wdisabled-optimization -Wdiv-by-zero -Wfloat-equal -Wformat-extra-args -Wformat-security -Wformat-y2k -Wimplicit -Wimplicit-function-declaration -Wimplicit-int -Wmain -Wmissing-braces -Wmissing-format-attribute -Wmultichar -Wparentheses -Wreturn-type -Wsequence-point -Wshadow -Wsign-compare -Wswitch -Wtrigraphs -Wunknown-pragmas -Wunused -Wunused-function -Wunused-label -Wunused-parameter -Wunused-value  -Wunused-variable -Wwrite-strings -Wnested-externs -Wstrict-prototypes -g -Wredundant-decls -Wmissing-prototypes -Wmissing-declarations -Wcast-align  -Wextra -Wattributes -Wendif-labels -Winit-self -Wint-to-pointer-cast -Winvalid-pch -Wmissing-field-initializers -Wnonnull -Woverflow -Wvla -Wpointer-to-int-cast -Wstrict-aliasing -Wvariadic-macros -Wvolatile-register-var -Wpointer-sign -Wmissing-include-dirs -Wmissing-prototypes -Wmissing-declarations -Wformat=2 -freg-struct-return -mgeneral-regs-only -fno-dwarf2-cfi-asm -fno-asynchronous-unwind-tables -fno-unwind-tables -fno-stack-protector -Wtrampolines -Werror'
grub_target_cppflags=' -Wall -W  -DGRUB_MACHINE_EFI=1 -DGRUB_MACHINE=ARM64_EFI -nostdinc -isystem /home/laiwenqi/work/marvell_src/onie/build/x-tools/armv8a-g8.3.0-lnx4.19.67-glibc-2.29/install/aarch64-onie-linux-gnu/lib/gcc/aarch64-onie-linux-gnu/8.3.0/include -I$(top_srcdir)/include -I$(top_builddir)/include'
grub_target_ccasflags=' -g  -mgeneral-regs-only'
grub_target_ldflags=' -Wl,--build-id=none'
grub_cflags='-Os --sysroot=/home/laiwenqi/work/marvell_src/onie/build/user/armv8a-g8.3.0-lnx4.19.67-glibc-2.29/dev-sysroot'
grub_cppflags='--sysroot=/home/laiwenqi/work/marvell_src/onie/build/user/armv8a-g8.3.0-lnx4.19.67-glibc-2.29/dev-sysroot -D_FILE_OFFSET_BITS=64'
grub_ccasflags='-Os --sysroot=/home/laiwenqi/work/marvell_src/onie/build/user/armv8a-g8.3.0-lnx4.19.67-glibc-2.29/dev-sysroot'
grub_ldflags='--sysroot=/home/laiwenqi/work/marvell_src/onie/build/user/armv8a-g8.3.0-lnx4.19.67-glibc-2.29/dev-sysroot'
grub_target_strip='aarch64-onie-linux-gnu-strip'
grub_target_nm='aarch64-onie-linux-gnu-nm'
grub_target_ranlib='aarch64-onie-linux-gnu-ranlib'
grub_target_objconf=''
grub_target_obj2elf=''
grub_target_img_base_ldopt='-Wl,-Ttext'
grub_target_img_ldflags='@TARGET_IMG_BASE_LDFLAGS@'

# Version
grub_version="2.04"
grub_package="grub"
grub_package_string="GRUB 2.04"
grub_package_version="2.04"
grub_package_name="GRUB"
grub_package_bugreport="bug-grub@gnu.org"
