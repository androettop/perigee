#!/usr/bin/env bash
# hardware.sh: the brand and name of the processor and of each GPU.
#   cpu|brand|name
#   gpu|card|brand|name
# The brand is a key of Theme.brands, or empty if it is not a known one.
# HC_ROOT is prepended to /sys and /proc, to simulate hardware.
root=${HC_ROOT:-}
shopt -s nullglob
value() { local x=; [ -r "$1" ] && IFS= read -r x 2>/dev/null < "$1"; printf '%s' "$x"; }

cpu() {
  local info=$root/proc/cpuinfo tree=$root/proc/device-tree brand= name= vendor machine
  [ -r "$info" ] || info=/proc/cpuinfo
  vendor=$(sed -nE '/^vendor_id/ { s/.*: *//; p; q }' "$info")
  if [ -n "$vendor" ]; then
    # "13th Gen Intel(R) Core(TM) i7-13700K", "Intel(R) Xeon(R) CPU E5-2680 v4 @ 2.40GHz",
    # "AMD Ryzen 7 7840HS w/ Radeon 780M Graphics", "AMD Ryzen 9 5950X 16-Core Processor"
    name=$(sed -nE '/^model name/ {
      s/^[^:]*: *//; s/\((R|TM)\)/ /gI; s/ +/ /g; s/ (with|w\/) .*//; s/ ?@.*//; s/, .*//
      s/ ([0-9]+|[A-Z][a-z]+)-Core.*//; s/ Processor.*//; s/ Radeon .*//; s/ CPU( |$)/\1/
      s/^[0-9]+th Gen //; s/^(AMD|Intel) //; s/ -/-/g; s/ +$//; p; q }' "$info")
    case $vendor in AuthenticAMD) brand=amd ;; GenuineIntel) brand=intel ;; esac
    case $name in Ryzen*) brand=ryzen ;; QEMU*) brand=qemu name="Virtual CPU" ;; esac
  else # ARM: cpuinfo says who designed the cores, and the device tree which machine it is
    [ ! -r "$tree/compatible" ] || machine=$(tr '\0' '\n' < "$tree/compatible")
    case $(sed -nE '/^CPU implementer/ { s/.*: *//; p; q }' "$info") in
      0x41) brand=arm ;; 0x4e) brand=nvidia ;; 0x51) brand=snapdragon ;; 0x61) brand=apple ;;
    esac
    case ${machine:-} in
      *apple,t8103*) name=M1 ;; *apple,t6000*) name="M1 Pro" ;; *apple,t6001*) name="M1 Max" ;; *apple,t6002*) name="M1 Ultra" ;;
      *apple,t8112*) name=M2 ;; *apple,t6020*) name="M2 Pro" ;; *apple,t6021*) name="M2 Max" ;; *apple,t6022*) name="M2 Ultra" ;;
      *raspberrypi,*) brand=raspberry name=$(tr -d '\0' < "$tree/model" | sed -E 's/^Raspberry //; s/ (Model|Rev) .*//') ;;
      *qcom,*) brand=snapdragon ;;
    esac
    [ -n "$name" ] || [ -n "$root" ] || name=$(LC_ALL=C lscpu | sed -nE '/^Model name/ { s/.*: *//; s/^-$//; p; q }')
  fi
  echo "cpu|$brand|$name"
}

# What pci.ids calls a device: "Navi 22 [Radeon RX 6700/6700 XT/6750 XT]" is a Radeon RX 6700
pci_name() {
  awk -v v="${1#0x}" -v i="${2#0x}" '
    /^[0-9a-f]/ { ours = $1 == v } ours && /^\t[0-9a-f]/ && $1 == i { sub(/^\t[0-9a-f]+ +/, ""); print; exit }' /usr/share/hwdata/pci.ids 2>/dev/null |
    sed -E 's/.*\[(.*)\].*/\1/; s/ ?\/.*//; s/^(Intel|AMD|NVIDIA) //; s/^GeForce //; s/ (Series|Graphics|Graphics Adapter|Adapter)$//'
}

gpu() { # its folder in /sys/class/drm
  local d=$1/device brand= name= vendor id slot driver
  vendor=$(value "$d/vendor") id=$(value "$d/device")
  slot=$(sed -n 's/^PCI_SLOT_NAME=//p' "$d/uevent" 2>/dev/null) driver=$(sed -n 's/^DRIVER=//p' "$d/uevent" 2>/dev/null)
  case $vendor in
    0x1002)
      brand=amd name=$(pci_name "$vendor" "$id")
      case $name in *Radeon*|*FirePro*|*Instinct*|*Custom*) ;; *) name=Radeon ;; esac ;; # only a code name
    0x10de)
      brand=nvidia name=$(sed -nE 's/^Model:\s*(NVIDIA )?(GeForce )?//; T; s/ GPU$//; p' "$root/proc/driver/nvidia/gpus/$slot/information" 2>/dev/null)
      [ -n "$name" ] || name=$(pci_name "$vendor" "$id") ;;
    0x8086) brand=intel name=$(pci_name "$vendor" "$id") ;;
    0x15ad) brand=vmware name=VMware ;;
    0x80ee) brand=virtualbox name=VirtualBox ;;
    0x1af4|0x1b36|0x1234) brand=qemu name=QEMU ;;
    0x1414) brand=microsoft name=Hyper-V ;;
    0x*) name=$(pci_name "$vendor" "$id") ;;
    *)
      case $driver in
        asahi) brand=apple name=Apple ;; msm*|adreno) brand=qualcomm name=Adreno ;;
        v3d) brand=raspberry name=VideoCore ;; panfrost|panthor|lima) brand=arm name=Mali ;;
      esac ;;
  esac
  echo "gpu|${1##*/}|$brand|$name"
}

cpu
for card in "$root"/sys/class/drm/card[0-9]; do gpu "$card"; done
