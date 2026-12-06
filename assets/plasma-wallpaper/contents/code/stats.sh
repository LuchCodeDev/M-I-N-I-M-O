#!/bin/sh
# Minimo — datos del sistema para el widget (CPU, RAM, disco, tarjeta gráfica, procesos, tiempo encendido)
# Uso: stats.sh <procesos 0|1> <gpu 0|1>
export LC_ALL=C
S="${MINIMO_SYS:-}"   # solo para pruebas; vacío en uso normal
head -n1 /proc/stat
# modelo del procesador, sin marcas ni frecuencia: «Intel Core i5-10300H», «AMD Ryzen 7 5800H»
cpu=$(sed -n 's/^model name[[:space:]]*:[[:space:]]*//p' "$S/proc/cpuinfo" 2>/dev/null | head -n1)
if [ -z "$cpu" ] && [ -z "$S" ] && command -v lscpu >/dev/null 2>&1; then
  cpu=$(lscpu 2>/dev/null | sed -n 's/^Model name:[[:space:]]*//p' | head -n1)
fi
cpu=$(printf '%s' "$cpu" | sed -e 's/([RrTt][Mm]\{0,1\})//g' -e 's/ CPU / /; s/ CPU$//' -e 's/ @.*//' \
      -e 's/ with Radeon.*//' -e 's/ [0-9]*-Core Processor.*//; s/ Processor$//' -e 's/  */ /g; s/^ //; s/ $//')
[ -n "$cpu" ] && echo "CPUNAME $cpu"
awk '{printf "UPTIME %d\n", $1}' "$S/proc/uptime" 2>/dev/null
grep -E '^(MemTotal|MemAvailable):' /proc/meminfo
df -kP "$HOME" | awk 'NR==2 {print "DISK", $2, $3}'

if [ "$1" = 1 ]; then
  cores=$(nproc 2>/dev/null || echo 1)
  env -u XDG_CONFIG_HOME HOME=/nonexistent top -bn2 -d0.6 -o %CPU -w 512 2>/dev/null |
    awk -v k="$cores" '/^ *PID/ {n++; next} n==2 && NF>=12 && $12!="top" {printf "PROC %.1f %s %s\n", $9/k, $10, $12; if (++c==5) exit}'
fi

[ "$2" = 1 ] || exit 0

# --- Tarjeta gráfica: siempre la dedicada si existe; si no, la integrada ---------
gpu_name() {  # $1 = ruta del dispositivo PCI, $2 = nombre de respaldo
  slot=$(basename "$(readlink -f "$1")")
  n=""
  if command -v lspci >/dev/null 2>&1; then
    n=$(lspci -mm -s "$slot" 2>/dev/null | awk -F'"' '{print $6}' | sed -n 's/.*\[\(.*\)\].*/\1/p' | sed 's#/.*##; s/ *$//')
  fi
  [ -n "$n" ] && echo "$n" || echo "$2"
}
asleep() { [ "$(cat "$1/power/runtime_status" 2>/dev/null)" = suspended ]; }   # no despertar la gráfica dormida

nv="" amd="" amdv=0 intel=""
for c in "$S"/sys/class/drm/card[0-9] "$S"/sys/class/drm/card[0-9][0-9]; do
  [ -r "$c/device/vendor" ] || continue
  case "$(cat "$c/device/vendor")" in
    0x10de) [ -z "$nv" ] && nv="$c" ;;
    0x1002) v=$(cat "$c/device/mem_info_vram_total" 2>/dev/null || echo 0)
            if [ "$v" -gt "$amdv" ] || [ -z "$amd" ]; then amd="$c"; amdv="$v"; fi ;;
    0x8086) [ -z "$intel" ] && intel="$c" ;;
  esac
done

if [ -n "$nv" ]; then
  name=$(gpu_name "$nv/device" "NVIDIA")
  if asleep "$nv/device"; then
    echo "GPU dedicada reposo 0 0 $name"
  elif command -v nvidia-smi >/dev/null 2>&1 &&
       q=$(nvidia-smi --query-gpu=memory.used,memory.total,name --format=csv,noheader,nounits 2>/dev/null | head -n1) && [ -n "$q" ]; then
    echo "$q" | awk -F', *' '{printf "GPU dedicada mem %.0f %.0f %s\n", $1*1048576, $2*1048576, $3}'
  else
    echo "GPU dedicada nodata 0 0 $name"
  fi
elif [ -n "$amd" ]; then
  # una AMD con 2 GB o más de VRAM propia es dedicada; con menos, es la gráfica integrada (APU)
  kind=integrada; [ "$amdv" -ge 2147483648 ] && kind=dedicada
  name=$(gpu_name "$amd/device" "AMD Radeon")
  if asleep "$amd/device"; then
    echo "GPU $kind reposo 0 0 $name"
  else
    u=$(cat "$amd/device/mem_info_vram_used" 2>/dev/null || echo 0)
    echo "GPU $kind mem $u $amdv $name"
  fi
elif [ -n "$intel" ]; then
  name=$(gpu_name "$intel/device" "Intel")
  cur=""; max=""
  for f in "$intel/gt_act_freq_mhz" "$intel/device/tile0/gt0/freq0/act_freq"; do [ -r "$f" ] && cur=$(cat "$f") && break; done
  for f in "$intel/gt_RP0_freq_mhz" "$intel/device/tile0/gt0/freq0/rp0_freq"; do [ -r "$f" ] && max=$(cat "$f") && break; done
  if [ -n "$cur" ] && [ -n "$max" ]; then echo "GPU integrada freq $cur $max $name"; else echo "GPU integrada nodata 0 0 $name"; fi
fi
