### AnyKernel3 Ramdisk Mod Script
## osm0sis @ xda-developers

### AnyKernel setup
# global properties
properties() { '
kernel.string=FloppyKernel v2.0.0 for Exynos 2100 devices by @Flopster101
do.devicecheck=1
do.modules=0
do.systemless=1
do.cleanup=1
do.cleanuponabort=0
device.name1=r9s
device.name2=o1s
device.name3=p3s
device.name4=t2s
supported.versions=11.0-17.0
supported.patchlevels=
supported.vendorpatchlevels=
'; } # end properties


### AnyKernel install
## boot files attributes
boot_attributes() {
set_perm_recursive 0 0 755 644 $RAMDISK/*;
set_perm_recursive 0 0 750 750 $RAMDISK/init* $RAMDISK/sbin;
} # end attributes

# boot shell variables
BLOCK=/dev/block/by-name/boot;
IS_SLOT_DEVICE=0;
RAMDISK_COMPRESSION=auto;
PATCH_VBMETA_FLAG=auto;

# import functions/variables and setup patching - see for reference (DO NOT REMOVE)
. tools/ak3-core.sh;

# Helper logging functions for structured format
printed_blank=0
print_blank_once() {
  if [ "$printed_blank" -eq 0 ]; then
    ui_print " "
    printed_blank=1
  fi
}
log_rom()  { print_blank_once; ui_print "[ROM] $1"; }
log_feat() { print_blank_once; ui_print "[FK]  $1"; }
log_part() { print_blank_once; ui_print "[DTB] $1"; }
log_warn() { print_blank_once; ui_print "[!]   $1"; }

# Unified package support
ak3_device="$(getprop ro.product.vendor.device 2>/dev/null | tr -d '\r \n')";
[ -z "$ak3_device" ] && ak3_device="$(getprop ro.product.device 2>/dev/null | tr -d '\r \n')";
[ -z "$ak3_device" ] && ak3_device="$(getprop ro.build.product 2>/dev/null | tr -d '\r \n')";
if [ -z "$ak3_device" ]; then
  ak3_device="$(file_getprop /default.prop ro.product.vendor.device 2>/dev/null | tr -d '\r \n')";
  [ -z "$ak3_device" ] && ak3_device="$(file_getprop /default.prop ro.product.device 2>/dev/null | tr -d '\r \n')";
  [ -z "$ak3_device" ] && ak3_device="$(file_getprop /system/build.prop ro.product.vendor.device 2>/dev/null | tr -d '\r \n')";
  [ -z "$ak3_device" ] && ak3_device="$(file_getprop /system/build.prop ro.product.device 2>/dev/null | tr -d '\r \n')";
  [ -z "$ak3_device" ] && ak3_device="$(file_getprop /vendor/build.prop ro.product.vendor.device 2>/dev/null | tr -d '\r \n')";
fi
ak3_device="$(echo "$ak3_device" | tr '[:upper:]' '[:lower:]')";

case "$ak3_device" in
  *r9s*)
    log_part "Selecting r9s DTBO";
    if [ -f "$AKHOME/dtbo_r9s.img" ]; then
      cp -f "$AKHOME/dtbo_r9s.img" "$AKHOME/dtbo.img";
    else
      abort "r9s device detected but dtbo_r9s.img not present in zip. Aborting...";
    fi;
    ;;
  *o1s*)
    log_part "Selecting o1s DTBO";
    if [ -f "$AKHOME/dtbo_o1s.img" ]; then
      cp -f "$AKHOME/dtbo_o1s.img" "$AKHOME/dtbo.img";
    else
      abort "o1s device detected but dtbo_o1s.img not present in zip. Aborting...";
    fi;
    ;;
  *p3s*)
    log_part "Selecting p3s DTBO";
    if [ -f "$AKHOME/dtbo_p3s.img" ]; then
      cp -f "$AKHOME/dtbo_p3s.img" "$AKHOME/dtbo.img";
    else
      abort "p3s device detected but dtbo_p3s.img not present in zip. Aborting...";
    fi;
    ;;
  *t2s*)
    log_part "Selecting t2s DTBO";
    if [ -f "$AKHOME/dtbo_t2s.img" ]; then
      cp -f "$AKHOME/dtbo_t2s.img" "$AKHOME/dtbo.img";
    else
      abort "t2s device detected but dtbo_t2s.img not present in zip. Aborting...";
    fi;
    ;;
  *)
    log_warn "Unknown device codename: $ak3_device, skipping DTBO selection";
    ;;
esac;

# Keep legacy aliases used by check_bpf_spoofing
feature_ok()   { log_feat "$1"; }
feature_info() { log_feat "$1"; }
feature_warn() { log_warn "$1"; }

FK_FEAT=/cache/fk_feat
FK_DEF=/vendor/etc/fkdef
FK_VAL=""
FK_SRC=""

fk_cache_has() {
  [ "$cache_mounted" = "1" ] && [ -f "$FK_FEAT" ] && grep -q "$1" "$FK_FEAT" 2>/dev/null
}

fk_def_has() {
  [ -f "$FK_DEF" ] && grep -q "$1" "$FK_DEF" 2>/dev/null
}

fk_resolve_num() {
  local key="$1" v=""
  if [ "$cache_mounted" = "1" ] && [ -f "$FK_FEAT" ]; then
    v=$(grep -o "${key}=[0-9]*" "$FK_FEAT" 2>/dev/null | head -n1 | cut -d= -f2)
    if [ -n "$v" ]; then FK_VAL="$v"; FK_SRC="fk_feat"; return 0; fi
  fi
  if [ -f "$FK_DEF" ]; then
    v=$(grep -o "${key}=[0-9]*" "$FK_DEF" 2>/dev/null | head -n1 | cut -d= -f2)
    if [ -n "$v" ]; then FK_VAL="$v"; FK_SRC="fkdef"; return 0; fi
  fi
  return 1
}

fk_resolve_flag() {
  local key="$1" bare_def="$2" v=""
  if [ "$cache_mounted" = "1" ] && [ -f "$FK_FEAT" ] && grep -q "$key" "$FK_FEAT" 2>/dev/null; then
    v=$(grep -o "${key}=[0-9]*" "$FK_FEAT" 2>/dev/null | head -n1 | cut -d= -f2)
    if [ -n "$v" ]; then FK_VAL="$v"; else FK_VAL="$bare_def"; fi
    FK_SRC="fk_feat"
    return 0
  fi
  if [ -f "$FK_DEF" ] && grep -q "$key" "$FK_DEF" 2>/dev/null; then
    v=$(grep -o "${key}=[0-9]*" "$FK_DEF" 2>/dev/null | head -n1 | cut -d= -f2)
    if [ -n "$v" ]; then FK_VAL="$v"; else FK_VAL="$bare_def"; fi
    FK_SRC="fkdef"
    return 0
  fi
  return 1
}

fk_resolve_str() {
  local key="$1" v=""
  if [ "$cache_mounted" = "1" ] && [ -f "$FK_FEAT" ]; then
    v=$(grep "^${key}=" "$FK_FEAT" 2>/dev/null | head -n1 | cut -d= -f2)
    if [ -n "$v" ]; then FK_VAL="$v"; FK_SRC="fk_feat"; return 0; fi
  fi
  if [ -f "$FK_DEF" ]; then
    v=$(grep "^${key}=" "$FK_DEF" 2>/dev/null | head -n1 | cut -d= -f2)
    if [ -n "$v" ]; then FK_VAL="$v"; FK_SRC="fkdef"; return 0; fi
  fi
  return 1
}

fk_tag() { [ "$FK_SRC" = "fkdef" ] && echo " (fkdef)" || echo ""; }

apply_bpf_spoof() {
  local mode=$1
  local hex_0="756e616d655f6270665f73706f6f663d30"
  local hex_1="756e616d655f6270665f73706f6f663d31"
  local hex_2="756e616d655f6270665f73706f6f663d32"
  local target_hex="$hex_0"

  case "$mode" in
    1) target_hex="$hex_1" ;;
    2) target_hex="$hex_2" ;;
    *) target_hex="$hex_0" ;;
  esac

  [ -f "$AKHOME/Image" ] || return 0

  $BIN/magiskboot hexpatch "$AKHOME/Image" "$hex_0" "$target_hex" >/dev/null 2>&1
  $BIN/magiskboot hexpatch "$AKHOME/Image" "$hex_1" "$target_hex" >/dev/null 2>&1
  $BIN/magiskboot hexpatch "$AKHOME/Image" "$hex_2" "$target_hex" >/dev/null 2>&1
}

apply_mass_storage_hack() {
  local mode=$1
  local hex_0="6d6173735f73746f726167655f6861636b3d30"
  local hex_1="6d6173735f73746f726167655f6861636b3d31"
  local target_hex="$hex_0"

  case "$mode" in
    1) target_hex="$hex_1" ;;
    *) target_hex="$hex_0" ;;
  esac

  [ -f "$AKHOME/Image" ] || return 0

  $BIN/magiskboot hexpatch "$AKHOME/Image" "$hex_0" "$target_hex" >/dev/null 2>&1
  $BIN/magiskboot hexpatch "$AKHOME/Image" "$hex_1" "$target_hex" >/dev/null 2>&1
}

apply_selinux_mode() {
  local mode=$1
  local hex_0="73656c696e75785f6d6f64653d30"
  local hex_1="73656c696e75785f6d6f64653d31"
  local hex_2="73656c696e75785f6d6f64653d32"
  local target_hex="$hex_0"

  case "$mode" in
    1) target_hex="$hex_1" ;;
    2) target_hex="$hex_2" ;;
    *) target_hex="$hex_0" ;;
  esac

  [ -f "$AKHOME/Image" ] || return 0

  $BIN/magiskboot hexpatch "$AKHOME/Image" "$hex_0" "$target_hex" >/dev/null 2>&1
  $BIN/magiskboot hexpatch "$AKHOME/Image" "$hex_1" "$target_hex" >/dev/null 2>&1
  $BIN/magiskboot hexpatch "$AKHOME/Image" "$hex_2" "$target_hex" >/dev/null 2>&1
}

apply_aosp_mode() {
  local mode=$1
  local hex_0="616f73705f6d6f64653d30"
  local hex_1="616f73705f6d6f64653d31"

  [ "$mode" = "1" ] || return 0
  [ -f "$AKHOME/Image" ] || return 0

  $BIN/magiskboot hexpatch "$AKHOME/Image" "$hex_0" "$hex_1" >/dev/null 2>&1
}

apply_usb_aoffload_disable() {
  local mode=$1
  local hex_0="7573625f616f66666c6f61645f64697361626c653d30"
  local hex_1="7573625f616f66666c6f61645f64697361626c653d31"

  [ "$mode" = "1" ] || return 0
  [ -f "$AKHOME/Image" ] || return 0

  $BIN/magiskboot hexpatch "$AKHOME/Image" "$hex_0" "$hex_1" >/dev/null 2>&1
}

check_usb_aoffload_support() {
  if fk_resolve_num "usb_aoffload_disable"; then
    val="$FK_VAL"
    log_rom "USB Audio Offload: override (usb_aoffload_disable=$val$(fk_tag))"
    apply_usb_aoffload_disable "$val"
    return 0
  fi

  local lib_audioproxy=""
  if [ -f /vendor/lib64/libaudioproxy.so ]; then
    lib_audioproxy="/vendor/lib64/libaudioproxy.so"
  elif [ -f /vendor/lib/libaudioproxy.so ]; then
    lib_audioproxy="/vendor/lib/libaudioproxy.so"
  fi

  if [ -n "$lib_audioproxy" ] && strings "$lib_audioproxy" 2>/dev/null | grep -q "audio_hw_proxy_usb"; then
    log_rom "USB Audio Offload: HAL support detected (libaudioproxy)"
    return 0
  fi

  # Check other names just in case
  local f
  for f in /vendor/lib64/*audio*.so /vendor/lib/*audio*.so /vendor/lib64/hw/audio.primary.*.so /odm/lib64/*audio*.so; do
    if [ -f "$f" ] && strings "$f" 2>/dev/null | grep -q "audio_hw_proxy_usb"; then
      log_rom "USB Audio Offload: HAL support detected ($(basename "$f"))"
      return 0
    fi
  done

  log_rom "USB Audio Offload: unsupported by HAL"
  apply_usb_aoffload_disable 1
  if [ $? -eq 0 ]; then
    log_feat "usb_aoffload_disable: patched (0 -> 1)"
  else
    log_warn "usb_aoffload_disable: hex patch failed!"
  fi
}

configure_aosp_nodrm() {
  local aosp="$1"
  local mode color_path
  local display_lib="/vendor/lib64/libexynosdisplay.so"
  local composer="/vendor/bin/hw/android.hardware.composer.hwc3-service.slsi"
  local hex_prefix="616f73705f6e6f64726d3d3"

  if fk_resolve_flag "aosp_nodrm" 1; then
    mode="$FK_VAL"
    case "$mode" in
      0|1) ;;
      *) log_warn "aosp_nodrm must be 0 or 1"; return 0 ;;
    esac
    log_rom "AOSP display: override (aosp_nodrm=$mode$(fk_tag))"
  elif [ "$aosp" = "1" ]; then
    if [ ! -f "$composer" ] || [ ! -r "$display_lib" ] ||
       ! strings "$composer" 2>/dev/null | grep -Fxq 'libexynosdisplay.so'; then
      log_rom "AOSP display: SLSI composer unavailable for detection"
      return 0
    fi

    color_path=$(strings "$display_lib" 2>/dev/null | awk '
      $0 == "/dev/dri/card0" { drm = 1 }
      /ExynosDisplayFbInterface17setColorTransform/ { fbdev = 1 }
      $0 == "libdisplaycolor_default.so" || /dqe_fd property id is abnormal/ { dqe = 1 }
      END {
        if (dqe) print "drm"
        else if (drm && fbdev) print "fbdev"
      }')
    case "$color_path" in
      drm) mode=0; log_rom "AOSP display: DRM color interface detected" ;;
      fbdev) mode=1; log_rom "AOSP display: legacy SLSI composer detected" ;;
      *) log_rom "AOSP display: unrecognized SLSI composer"; return 0 ;;
    esac
  else
    return 0
  fi

  local target="${hex_prefix}${mode}"
  local source="${hex_prefix}$((1 - mode))"
  if "$BIN/magiskboot" hexpatch "$AKHOME/Image" "$source" "$target" >/dev/null 2>&1 ||
     "$BIN/magiskboot" hexpatch "$AKHOME/Image" "$target" "$target" >/dev/null 2>&1; then
    log_feat "AOSP display: aosp_nodrm=$mode"
  else
    log_warn "Kernel does not support aosp_nodrm"
  fi
}

detect_aosp_mode() {
  if fk_resolve_num "aosp_mode"; then
    val="$FK_VAL"
    log_rom "Vendor type: override (aosp_mode=$val$(fk_tag))"
    apply_aosp_mode "$val"
    configure_aosp_nodrm "$val"
    if [ "$val" -eq 1 ]; then
      check_usb_aoffload_support
    fi
    return 0
  fi

  if ! grep -q ' /vendor ' /proc/mounts 2>/dev/null; then
    mount -o ro /vendor 2>/dev/null || mount -o ro /dev/block/mapper/vendor /vendor 2>/dev/null
  fi

  fallback_oneui=0
  if [ ! -f /vendor/build.prop ]; then
    fallback_oneui=1
  else
    vendor_src=$(grep ' /vendor ' /proc/mounts 2>/dev/null | tail -n1 | awk '{print $1}')
    case "$vendor_src" in
      /dev/block/*) ;;
      *) fallback_oneui=1 ;;
    esac
  fi

  if [ "$fallback_oneui" -eq 1 ]; then
    log_rom "Vendor type: OneUI or stock-based"
    configure_aosp_nodrm 0
    return 0
  fi

  oneui_vendor=0
  if [ -d /vendor/overlay/ConnectivityOverlay ] || [ -d /vendor/overlay/TetheringOverlay ] || [ -d /vendor/saiv ]; then
    oneui_vendor=1
  else
    for overlay_dir in /vendor/overlay_99*; do
      if [ -d "$overlay_dir" ]; then
        oneui_vendor=1
        break
      fi
    done
  fi

  if [ "$oneui_vendor" -eq 1 ]; then
    log_rom "Vendor type: OneUI or stock-based"
    configure_aosp_nodrm 0
  else
    log_rom "Vendor type: AOSP"
    apply_aosp_mode 1
    check_usb_aoffload_support
    configure_aosp_nodrm 1
  fi
}

apply_init_protection() {
  local mode=$1
  local hex_0="696e69745f70726f74656374696f6e3d30"
  local hex_1="696e69745f70726f74656374696f6e3d31"
  local target_hex="$hex_1"

  case "$mode" in
    0) target_hex="$hex_0" ;;
    *) target_hex="$hex_1" ;;
  esac

  [ -f "$AKHOME/Image" ] || return 0

  $BIN/magiskboot hexpatch "$AKHOME/Image" "$hex_0" "$target_hex" >/dev/null 2>&1
  $BIN/magiskboot hexpatch "$AKHOME/Image" "$hex_1" "$target_hex" >/dev/null 2>&1
}

apply_usb_sl_disable() {
  local mode=$1
  local hex_0="7573625f736c5f64697361626c653d30"
  local hex_1="7573625f736c5f64697361626c653d31"
  local target_hex="$hex_0"

  case "$mode" in
    1) target_hex="$hex_1" ;;
    *) target_hex="$hex_0" ;;
  esac

  [ -f "$AKHOME/Image" ] || return 0

  $BIN/magiskboot hexpatch "$AKHOME/Image" "$hex_0" "$target_hex" >/dev/null 2>&1
  $BIN/magiskboot hexpatch "$AKHOME/Image" "$hex_1" "$target_hex" >/dev/null 2>&1
}

apply_init_debug() {
  local mode=$1
  local hex_0="696e69745f64656275673d30"
  local hex_1="696e69745f64656275673d31"
  local target_hex="$hex_0"

  case "$mode" in
    1) target_hex="$hex_1" ;;
    *) target_hex="$hex_0" ;;
  esac

  [ -f "$AKHOME/Image" ] || return 0

  $BIN/magiskboot hexpatch "$AKHOME/Image" "$hex_0" "$target_hex" >/dev/null 2>&1
  $BIN/magiskboot hexpatch "$AKHOME/Image" "$hex_1" "$target_hex" >/dev/null 2>&1
}

apply_dma_buf_env() {
  local mode=$1
  local hex_0="646d615f6275665f656e763d30"
  local hex_1="646d615f6275665f656e763d31"
  local target_hex="$hex_0"

  case "$mode" in
    1) target_hex="$hex_1" ;;
    *) target_hex="$hex_0" ;;
  esac

  [ -f "$AKHOME/Image" ] || return 0

  $BIN/magiskboot hexpatch "$AKHOME/Image" "$hex_0" "$target_hex" >/dev/null 2>&1
  $BIN/magiskboot hexpatch "$AKHOME/Image" "$hex_1" "$target_hex" >/dev/null 2>&1
}

apply_panel_legacy_mode() {
  local mode=$1
  local hex_0="70616e656c5f6c65676163795f6d6f64653d30"
  local hex_1="70616e656c5f6c65676163795f6d6f64653d31"
  local target_hex="$hex_0"

  case "$mode" in
    1) target_hex="$hex_1" ;;
    *) target_hex="$hex_0" ;;
  esac

  [ -f "$AKHOME/Image" ] || return 0

  $BIN/magiskboot hexpatch "$AKHOME/Image" "$hex_0" "$target_hex" >/dev/null 2>&1
  $BIN/magiskboot hexpatch "$AKHOME/Image" "$hex_1" "$target_hex" >/dev/null 2>&1
}

apply_default_sbwc_mode() {
  local mode=$1
  local hex_0="64656661756c745f736277635f6d6f64653d30"
  local hex_1="64656661756c745f736277635f6d6f64653d31"
  local hex_2="64656661756c745f736277635f6d6f64653d32"
  local target_hex="$hex_0"

  case "$mode" in
    1) target_hex="$hex_1" ;;
    2) target_hex="$hex_2" ;;
    *) target_hex="$hex_0" ;;
  esac

  [ -f "$AKHOME/Image" ] || return 0

  $BIN/magiskboot hexpatch "$AKHOME/Image" "$hex_0" "$target_hex" >/dev/null 2>&1
  $BIN/magiskboot hexpatch "$AKHOME/Image" "$hex_1" "$target_hex" >/dev/null 2>&1
  $BIN/magiskboot hexpatch "$AKHOME/Image" "$hex_2" "$target_hex" >/dev/null 2>&1
}

apply_superfloppy() {
  local mode=$1
  local new_hex mode_name

  # Hex values for superfloppy (hardcoded)
  # 0: superfloppy=0 -> 7375706572666c6f7070793d30
  # 1: superfloppy=1 -> 7375706572666c6f7070793d31
  # 2: superfloppy=2 -> 7375706572666c6f7070793d32
  # 3: superfloppy=3 -> 7375706572666c6f7070793d33

  case "$mode" in
    1) new_hex="7375706572666c6f7070793d31"; mode_name="Enabler (2.951 GHz)" ;;
    2) new_hex="7375706572666c6f7070793d32"; mode_name="MegaFloppy (3.003 GHz)" ;;
    3) new_hex="7375706572666c6f7070793d33"; mode_name="UltraFloppy (3.207 GHz)" ;;
    *) return 1 ;;
  esac

  [ -f "$AKHOME/Image" ] || return 0

  log_feat "Unlocked mode: setting superfloppy=$mode ($mode_name)"

  patch_success=0
  for old_val in 0 1 2 3; do
    case "$old_val" in
      0) old_hex="7375706572666c6f7070793d30" ;;
      1) old_hex="7375706572666c6f7070793d31" ;;
      2) old_hex="7375706572666c6f7070793d32" ;;
      3) old_hex="7375706572666c6f7070793d33" ;;
    esac

    [ "$old_val" = "$mode" ] && continue

    $BIN/magiskboot hexpatch "$AKHOME/Image" "$old_hex" "$new_hex" 2>/dev/null
    if [ $? -eq 0 ]; then
      log_feat "superfloppy: patched ($old_val -> $mode)"
      patch_success=1
      break
    fi
  done

  if [ "$patch_success" -eq 0 ]; then
    if hexdump -C "$AKHOME/Image" 2>/dev/null | grep -qi "$new_hex" 2>/dev/null; then
      log_feat "superfloppy: already set to $mode"
    else
      log_warn "superfloppy: hex patch failed! Aborting installation."
      exit 1
    fi
  fi
}

mali_driver_exists() {
  local target=$1
  local vb_tmp="$AKHOME/.vb_check"
  local found=1
  local cpio_f
  local rc

  [ -f "$AKHOME/vendor_boot.img" ] || return 0

  rm -rf "$vb_tmp"
  mkdir -p "$vb_tmp"
  (cd "$vb_tmp" && $BIN/magiskboot unpack "$AKHOME/vendor_boot.img" >/dev/null 2>&1)
  rc=$?
  if [ "$rc" -eq 0 ] || [ "$rc" -eq 3 ]; then
    for cpio_f in "$vb_tmp"/ramdisk.cpio* "$vb_tmp"/vendor_ramdisk/*.cpio*; do
      [ -f "$cpio_f" ] || continue
      $BIN/magiskboot decompress "$cpio_f" "${cpio_f}.raw" >/dev/null 2>&1 && mv -f "${cpio_f}.raw" "$cpio_f"
      if $BIN/magiskboot cpio "$cpio_f" "exists lib/modules/mali_kbase_${target}.ko" >/dev/null 2>&1; then
        found=0
        break
      fi
    done
  else
    found=0
  fi
  rm -rf "$vb_tmp"
  return $found
}

apply_mali_version() {
  local target=$1
  local new_hex mode_name

  case "$target" in
    r38p0) new_hex="6d616c692e76657273696f6e3d7233387030"; mode_name="r38p0" ;;
    r38p1) new_hex="6d616c692e76657273696f6e3d7233387031"; mode_name="r38p1" ;;
    r44p1) new_hex="6d616c692e76657273696f6e3d7234347031"; mode_name="r44p1" ;;
    r49p1) new_hex="6d616c692e76657273696f6e3d7234397031"; mode_name="r49p1" ;;
    r54p1) new_hex="6d616c692e76657273696f6e3d7235347031"; mode_name="r54p1" ;;
    r54p3) new_hex="6d616c692e76657273696f6e3d7235347033"; mode_name="r54p3" ;;
    *) return 1 ;;
  esac

  [ -f "$AKHOME/Image" ] || return 0

  log_feat "Mali version: restoring $mode_name"

  patch_success=0
  for old_val in r38p0 r38p1 r44p1 r49p1 r54p1 r54p3; do
    [ "$old_val" = "$target" ] && continue

    case "$old_val" in
      r38p0) old_hex="6d616c692e76657273696f6e3d7233387030" ;;
      r38p1) old_hex="6d616c692e76657273696f6e3d7233387031" ;;
      r44p1) old_hex="6d616c692e76657273696f6e3d7234347031" ;;
      r49p1) old_hex="6d616c692e76657273696f6e3d7234397031" ;;
      r54p1) old_hex="6d616c692e76657273696f6e3d7235347031" ;;
      r54p3) old_hex="6d616c692e76657273696f6e3d7235347033" ;;
    esac

    $BIN/magiskboot hexpatch "$AKHOME/Image" "$old_hex" "$new_hex" 2>/dev/null
    if [ $? -eq 0 ]; then
      log_feat "mali.version: patched ($old_val -> $target)"
      patch_success=1
      break
    fi
  done

  if [ "$patch_success" -eq 0 ]; then
    new_bin=$(echo "$new_hex" | xxd -r -p 2>/dev/null)
    if [ -n "$new_bin" ] && grep -qF "$new_bin" "$AKHOME/Image" 2>/dev/null; then
      log_feat "mali.version: already set to $mode_name"
    else
      log_warn "mali.version: hex patch failed! Aborting installation."
      exit 1
    fi
  fi
}

check_bpf_spoofing() {
  if [ ! -f "$AKHOME/bpf_spoof.conf" ]; then
    return 0
  fi

  if fk_cache_has "uname_bpf_spoof" || fk_def_has "uname_bpf_spoof"; then
    log_feat "BPF spoof: already set in fk_feat/fkdef, skipping detection"
    return 0
  fi

  best_len=0
  best_line_num=99999999
  best_entry=""
  best_action=""
  best_mode=""
  best_message=""
  best_index=99999999

  cfg_index=0
  while IFS= read -r entry || [ -n "$entry" ]; do
    cfg_index=$((cfg_index + 1))
    entry="$(echo "$entry" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
    [ -z "$entry" ] && continue
    case "$entry" in \#*) continue ;; esac
    scope="$(echo "$entry" | cut -d'~' -f1 | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
    pattern_raw="$(echo "$entry" | cut -d'~' -f2 | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
    action="$(echo "$entry" | cut -d'~' -f3 | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
    mode="$(echo "$entry" | cut -d'~' -f4 | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
    message="$(echo "$entry" | cut -d'~' -f5- | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"

    if [ -z "$scope" ] || [ -z "$pattern_raw" ] || [ -z "$action" ] || [ -z "$mode" ]; then
      feature_warn "Malformed bpf_spoof.conf entry (skipping): $entry"
      continue
    fi

    case "$pattern_raw" in
      re:*) pattern="${pattern_raw#re:}"; grep_opts="-E" ;;
      ire:*) pattern="${pattern_raw#ire:}"; grep_opts="-Ei" ;;
      if:*) pattern="${pattern_raw#if:}"; grep_opts="-Fi" ;;
      *) pattern="$pattern_raw"; grep_opts="-F" ;;
    esac

    scope_lc="$(echo "$scope" | tr '[:upper:]' '[:lower:]')"
    case "$scope_lc" in
      vendor) targets="/vendor/build.prop" ;;
      system) targets="/system/build.prop /system_root/system/build.prop" ;;
      both) targets="/vendor/build.prop /system/build.prop /system_root/system/build.prop" ;;
      /*) targets="$scope" ;;
      *) targets="$scope" ;;
    esac

    for file_check in $targets; do
      if [ -f "$file_check" ]; then
        match_info=$(grep $grep_opts -n -- "$pattern" "$file_check" 2>/dev/null | head -n1)
        if [ -n "$match_info" ]; then
          match_line=$(echo "$match_info" | cut -d: -f1)
          plen=$(printf "%s" "$pattern" | wc -c)
          if [ "$plen" -gt "$best_len" ] || { [ "$plen" -eq "$best_len" ] && [ "$match_line" -lt "$best_line_num" ]; } || { [ "$plen" -eq "$best_len" ] && [ "$match_line" -eq "$best_line_num" ] && [ "$cfg_index" -lt "$best_index" ] 2>/dev/null; }; then
            best_len=$plen
            best_line_num=$match_line
            best_entry="$entry"
            best_action="$action"
            best_mode="$mode"
            best_message="$message"
            best_index=$cfg_index
          fi
        fi
      fi
    done
  done < "$AKHOME/bpf_spoof.conf"

  if [ -n "$best_entry" ]; then
    if [ "$best_action" = "auto" ]; then
      # Gate auto uname spoofing on One UI version
      oneui_ver=""
      for _bp in /system/system/build.prop /system/build.prop; do
        if [ -f "$_bp" ]; then
          _v=$(grep -m1 '^ro\.build\.version\.oneui=' "$_bp" 2>/dev/null | cut -d= -f2 | tr -d '[:space:]')
          if [ -n "$_v" ]; then
            oneui_ver="$_v"
            break
          fi
        fi
      done

      if [ -z "$oneui_ver" ]; then
        # Property not present - not a One UI ROM, skip
        :
      elif [ "$oneui_ver" -ge 80500 ] 2>/dev/null; then
        log_feat "$best_message"
        log_feat "BPF spoof: auto-enabled for One UI 8.5+ (ver=$oneui_ver, mode $best_mode)"
        apply_bpf_spoof "$best_mode"
      fi
      # oneui_ver <= 80000 (or any other lower value): skip
    else
      log_feat "$best_message"
      log_warn "BPF spoof: manual enable recommended (mode $best_mode)"
    fi
  fi
}

mount -o ro /system_root 2>/dev/null || mount -o ro /dev/block/mapper/system /system_root 2>/dev/null

# Check if /cache is mounted, try to mount if not
cache_mounted=0;
if mountpoint -q /cache 2>/dev/null; then
  cache_mounted=1;
else
  if mount /cache 2>/dev/null; then
    cache_mounted=1;
  fi
fi

# Check for feature flags in /cache/fk_feat and /vendor/etc/fkdef
if ! grep -q ' /vendor ' /proc/mounts 2>/dev/null; then
  mount -o ro /vendor 2>/dev/null || mount -o ro /dev/block/mapper/vendor /vendor 2>/dev/null
fi

if [ -f "$FK_DEF" ]; then
  log_rom "ROM defaults: $FK_DEF detected"
fi

mali_version=""
if fk_resolve_flag "uname_bpf_spoof" 1; then
  val="$FK_VAL"
  log_feat "BPF spoof: mode $val$(fk_tag)"
  apply_bpf_spoof "$val"
fi

if fk_resolve_flag "mass_storage_hack" 1; then
  val="$FK_VAL"
  if [ "$val" = "1" ]; then
    log_feat "Mass storage hack: enabled$(fk_tag)"
  else
    log_feat "Mass storage hack: disabled$(fk_tag)"
  fi
  apply_mass_storage_hack "$val"
fi

if fk_resolve_num "selinux_mode"; then
  val="$FK_VAL"
  case "$val" in
    1)
      log_feat "SELinux mode: always enforcing$(fk_tag)"
      apply_selinux_mode "$val"
      ;;
    2)
      log_feat "SELinux mode: always permissive$(fk_tag)"
      apply_selinux_mode "$val"
      ;;
  esac
fi

if fk_resolve_num "init_protection"; then
  val="$FK_VAL"
  case "$val" in
    0)
      log_feat "Init protection: disabled$(fk_tag)"
      apply_init_protection "$val"
      ;;
    1)
      apply_init_protection "$val"
      ;;
  esac
fi

if fk_resolve_num "usb_sl_disable"; then
  val="$FK_VAL"
  case "$val" in
    1)
      log_feat "USB SL Disable: override$(fk_tag)"
      apply_usb_sl_disable "$val"
      ;;
    0)
      apply_usb_sl_disable "$val"
      ;;
  esac
fi

if fk_resolve_flag "init_debug" 1; then
  val="$FK_VAL"
  case "$val" in
    1)
      log_feat "InitDebug: enabled$(fk_tag)"
      apply_init_debug "$val"
      ;;
    0)
      apply_init_debug "$val"
      ;;
  esac
fi

if fk_resolve_flag "panel_legacy_mode" 1; then
  val="$FK_VAL"
  case "$val" in
    1)
      log_feat "Panel legacy mode: enabled$(fk_tag)"
      apply_panel_legacy_mode "$val"
      ;;
    0)
      apply_panel_legacy_mode "$val"
      ;;
  esac
fi

if fk_resolve_flag "dma_buf_env" 1; then
  val="$FK_VAL"
  case "$val" in
    1)
      log_feat "DMA-BUF env: enabled$(fk_tag)"
      apply_dma_buf_env "$val"
      ;;
    0)
      log_feat "DMA-BUF env: disabled$(fk_tag)"
      apply_dma_buf_env "$val"
      ;;
  esac
fi

if fk_resolve_num "default_sbwc_mode"; then
  val="$FK_VAL"
  case "$val" in
    1)
      log_feat "SBWC mode: SBWC disabled, SBWCL enabled$(fk_tag)"
      apply_default_sbwc_mode "$val"
      ;;
    2)
      log_feat "SBWC mode: SBWC/SBWCL disabled$(fk_tag)"
      apply_default_sbwc_mode "$val"
      ;;
    0)
      apply_default_sbwc_mode "$val"
      ;;
  esac
fi

superfloppy_mode=-1
if fk_resolve_num "superfloppy"; then
  superfloppy_mode="$FK_VAL"
  if [ "$superfloppy_mode" != "1" ] && [ "$superfloppy_mode" != "2" ] && [ "$superfloppy_mode" != "3" ]; then
    superfloppy_mode=-1
  fi
fi

if [ "$superfloppy_mode" -ge 1 ] && [ "$superfloppy_mode" -le 3 ]; then
  log_feat "Unlocked mode: enabled (mode $superfloppy_mode)"
  apply_superfloppy "$superfloppy_mode"
else
  log_feat "Unlocked mode: disabled"
fi

if fk_resolve_str "mali.version"; then
  mali_version="$FK_VAL"
fi

# Restore mali.version if saved in /cache/fk_feat or /vendor/etc/fkdef
if [ -n "$mali_version" ]; then
  if ! mali_driver_exists "$mali_version"; then
    log_warn "Mali version: $mali_version not found in vendor_boot, falling back to r38p1"
    mali_version="r38p1"
  fi
  apply_mali_version "$mali_version"
fi

# Detect ROM type and patch aosp_mode accordingly
detect_aosp_mode

# Run BPF spoof detection
check_bpf_spoofing

# boot install
split_boot; # use split_boot to skip ramdisk unpack, e.g. for devices with init_boot ramdisk

flash_boot; # use flash_boot to skip ramdisk repack, e.g. for devices with init_boot ramdisk
## end boot install

flash_generic vendor_boot;
flash_dtbo;
