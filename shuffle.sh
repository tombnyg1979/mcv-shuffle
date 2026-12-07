#!/usr/bin/env bash
# shuffle.sh — play the mcv library in random order, sized for the machine it is on.
#
#   ./shuffle.sh <folder|all> <type>
#
# Profiles live in profiles.conf next to this file. Edit the numbers there.
# A video that is too heavy for the machine is converted, queued, or skipped.
set -euo pipefail

resolve_dir() {
  local source=$1
  local dir target
  while [[ -L $source ]]; do
    dir=$(cd -P -- "$(dirname -- "$source")" && pwd)
    target=$(readlink -- "$source")
    if [[ $target != /* ]]; then
      source=$dir/$target
    else
      source=$target
    fi
  done
  dir=$(cd -P -- "$(dirname -- "$source")" && pwd)
  printf '%s\n' "$dir"
}

SCRIPT_DIR=$(resolve_dir "${BASH_SOURCE[0]}")

DRY_RUN=0
DO_QUEUE=0
ALL_VERSIONS=0
VB_BASE=
VB_TAG=
VERSION_PICK=
HELP=0
FALLBACK=convert
DEVICE_FLAG=
FALLBACK_FLAG=
REQUESTED=
DEVICE_REASON=
ACTIVE_ID=
ACTIVE_DESC=
ACTIVE_KBPS=0
ACTIVE_10BIT=1
PLATFORM=linux
PLAYER=mpv
PLAY_KIND=
HINT_SHOWN=0
QUEUE_HINT=0
MEDIA_DIR=
CACHE_DIR=
QUEUE_FILE=
FOLDER=
TYPE=
SEARCH_ROOT=
SIG_HOSTNAME=
SIG_CPU=
SIG_PRODUCT=
SIG_ANDROID=0
SIG_MODEL=
BIN_FFPROBE=ffprobe
BIN_FFMPEG=ffmpeg
BIN_MPV=mpv
BIN_OPEN=termux-open
PLAN_ACTION=
PLAN_REASON=
PLAN_TARGET=
PROBE_CODEC=
PROBE_W=
PROBE_H=
PROBE_BR=0
PROBE_PIX=
PLAYLIST_FILE=

declare -ga FILES=()
declare -ga PLAYLIST=()
declare -ga EXTS=()
declare -ga PROFILE_IDS=()
declare -gA PROFILE_DESC=()
declare -gA PROFILE_MAX_KBPS=()
declare -gA PROFILE_10BIT=()
declare -gA PROFILE_CODEC=()
declare -gA ACTIVE_CODEC=()

usage() {
  cat <<'EOF'
Usage:
  shuffle.sh <folder|all> <type> [options]
  shuffle.sh --convert-queue [options]
  shuffle.sh --dry-run
  shuffle.sh --help

  folder    a subfolder of the media directory (one group or artist)
  all       every folder. This is a keyword, not a path.
  type      flac, mp3, music, webm, mp4, or video

music is every audio type (flac, mp3, ogg, opus, m4a, aac, wav, and a few more).
video is webm, mp4, and other common containers (mkv, avi, mov, mpeg, wmv, ...).
flac and mp3 play only that one type. webm and mp4 do the same for video.
Audio plays in mpv with no picture. Video plays in an mpv window.
On Termux, video is handed to an Android player with termux-open.

Options:
  --device NAME         e5500, e6540, child, pixel, generic, or an id you added
  --fallback POLICY     convert (default), queue, or skip
  --convert-queue       make cached H.264 copies of everything in the queue
  --all-versions        play every version of a title (default: one per title)
  --dry-run             print the detected machine, the profile, and the plan
  --help                show this help

One version per title: files named like 03GetBack4k.webm, 03GetBack1080.mp4 and
03GetBack720.mp4 (or an untagged legacy 03GetBack.mp4) are one title. Only the
tallest version this device's profile allows is played, then the next lower one.
webm and mp4 pick among their own type. Use --all-versions to turn this off.

Fallback, when a video is too heavy for this machine:
  convert   make a lighter H.264 copy now (can take several minutes) and play it
  queue     remember the file and keep going; run --convert-queue later
  skip      leave the file out and play the next one that fits

Environment:
  MCV_DIR              media directory (default: ~/mcv if it exists, else this script's folder)
  MCV_DEVICE           same as --device
  MCV_FALLBACK         same as --fallback
  MCV_CACHE            folder for converted files (default: ~/.cache/mcv-shuffle)
  MCV_QUEUE            queue file (default: ~/.cache/mcv-shuffle/convert-queue.txt)
  MCV_PROFILES         another profiles.conf
  MCV_ANDROID_VIDEO    set to mpv to use Termux:X11 instead of termux-open

Examples:
  ./shuffle.sh all music
  ./shuffle.sh all video
  ./shuffle.sh pallbearer webm
  ./shuffle.sh --device e5500 --fallback skip all video
  ./shuffle.sh --dry-run all video
  ./shuffle.sh --convert-queue
EOF
}

die() {
  echo "shuffle.sh: $*" >&2
  exit 2
}

fail() {
  echo "shuffle.sh: $*" >&2
  exit 1
}

trim() {
  local s=$1
  s=${s%$'\r'}
  s=${s#"${s%%[![:space:]]*}"}
  s=${s%"${s##*[![:space:]]}"}
  printf '%s' "$s"
}

lower() {
  printf '%s' "$1" | tr '[:upper:]' '[:lower:]'
}

codec_label() {
  case $1 in
    h264) printf 'H.264' ;;
    hevc) printf 'HEVC' ;;
    vp9) printf 'VP9' ;;
    vp8) printf 'VP8' ;;
    av1) printf 'AV1' ;;
    mpeg4) printf 'MPEG-4' ;;
    mpeg2video) printf 'MPEG-2' ;;
    *) printf '%s' "$1" ;;
  esac
}

have() {
  local cmd=$1
  if [[ $cmd == */* ]]; then
    [[ -x $cmd ]]
  else
    command -v -- "$cmd" >/dev/null 2>&1
  fi
}

install_hint() {
  if (( HINT_SHOWN )); then
    return 0
  fi
  HINT_SHOWN=1
  echo "Install the missing player and ffmpeg tools, then run this again." >&2
  if (( SIG_ANDROID == 1 )); then
    echo "On Termux:" >&2
    echo "  pkg install mpv ffmpeg" >&2
    echo "For video on the phone, install the Termux:API app and then:" >&2
    echo "  pkg install termux-api" >&2
    echo "Video is handed to an Android player with termux-open." >&2
    echo "Audio plays in Termux with mpv. Video inside mpv needs Termux:X11; set MCV_ANDROID_VIDEO=mpv if you have that." >&2
  elif [[ -r /etc/debian_version ]] || have apt-get; then
    echo "On Debian, Ubuntu, or Linux Mint:" >&2
    echo "  sudo apt install mpv ffmpeg" >&2
    echo "The ffmpeg package includes ffprobe." >&2
  else
    echo "Install mpv and ffmpeg with your package manager. The ffmpeg package includes ffprobe." >&2
  fi
}

load_profiles() {
  local file line lineno=0
  local id desc kbps ten h264 hevc vp9 vp8 av1 mpeg4 mpeg2 extra
  local bit c need
  PROFILE_IDS=()
  PROFILE_DESC=()
  PROFILE_MAX_KBPS=()
  PROFILE_10BIT=()
  PROFILE_CODEC=()

  if [[ -n ${MCV_PROFILES:-} ]]; then
    file=$MCV_PROFILES
  else
    file=$SCRIPT_DIR/profiles.conf
  fi
  if [[ ! -f $file ]]; then
    fail "cannot find profiles.conf at $file"
  fi

  while IFS= read -r line || [[ -n $line ]]; do
    lineno=$((lineno + 1))
    line=${line%$'\r'}
    [[ $line =~ ^[[:space:]]*# ]] && continue
    [[ $line =~ ^[[:space:]]*$ ]] && continue
    extra=
    IFS='|' read -r id desc kbps ten h264 hevc vp9 vp8 av1 mpeg4 mpeg2 extra <<<"$line"
    id=$(trim "$id")
    desc=$(trim "$desc")
    kbps=$(trim "$kbps")
    ten=$(trim "$ten")
    h264=$(trim "$h264")
    hevc=$(trim "$hevc")
    vp9=$(trim "$vp9")
    vp8=$(trim "$vp8")
    av1=$(trim "$av1")
    mpeg4=$(trim "$mpeg4")
    mpeg2=$(trim "$mpeg2")
    extra=$(trim "${extra:-}")
    if [[ -n $extra ]]; then
      fail "profiles.conf line $lineno has too many columns"
    fi
    if [[ -z $id || -z $mpeg2 ]]; then
      fail "profiles.conf line $lineno needs 11 columns separated by |"
    fi
    if [[ ! $id =~ ^[A-Za-z0-9_-]+$ ]]; then
      fail "profiles.conf line $lineno has a bad id '$id'"
    fi
    if [[ -n ${PROFILE_DESC[$id]+x} ]]; then
      fail "profiles.conf lists '$id' more than once"
    fi
    if [[ -z $desc ]]; then
      fail "profiles.conf line $lineno is missing a description"
    fi
    for c in "$kbps" "$h264" "$hevc" "$vp9" "$vp8" "$av1" "$mpeg4" "$mpeg2"; do
      if [[ ! $c =~ ^[0-9]+$ ]]; then
        fail "profiles.conf line $lineno has a non-number '$c'"
      fi
    done
    if (( h264 == 0 )); then
      fail "profiles.conf: $id needs an H.264 height above 0, because conversions are H.264"
    fi
    case ${ten,,} in
      yes|y|1) bit=1 ;;
      no|n|0) bit=0 ;;
      *) fail "profiles.conf line $lineno: the 10-bit column must be yes or no" ;;
    esac
    PROFILE_IDS+=("$id")
    PROFILE_DESC[$id]=$desc
    PROFILE_MAX_KBPS[$id]=$kbps
    PROFILE_10BIT[$id]=$bit
    PROFILE_CODEC["$id:h264"]=$h264
    PROFILE_CODEC["$id:hevc"]=$hevc
    PROFILE_CODEC["$id:vp9"]=$vp9
    PROFILE_CODEC["$id:vp8"]=$vp8
    PROFILE_CODEC["$id:av1"]=$av1
    PROFILE_CODEC["$id:mpeg4"]=$mpeg4
    PROFILE_CODEC["$id:mpeg2video"]=$mpeg2
  done <"$file"

  for need in e5500 e6540 child pixel generic; do
    if [[ -z ${PROFILE_DESC[$need]+x} ]]; then
      fail "profiles.conf is missing the '$need' profile"
    fi
  done
}

read_cpu_model() {
  local file=$1 line value
  if [[ -z $file || ! -r $file ]]; then
    printf '%s\n' unknown
    return 0
  fi
  line=$(grep -m1 -E '^(model name|Hardware)[[:space:]]*:' -- "$file" || true)
  if [[ -z $line ]]; then
    printf '%s\n' unknown
    return 0
  fi
  value=$(trim "${line#*:}")
  if [[ -z $value ]]; then
    printf '%s\n' unknown
    return 0
  fi
  printf '%s\n' "$value"
}

read_signals() {
  local cpu_file os
  if [[ -n ${MCV_DETECT_HOSTNAME+x} ]]; then
    SIG_HOSTNAME=$(trim "${MCV_DETECT_HOSTNAME:-unknown}")
  else
    SIG_HOSTNAME=$(hostname 2>/dev/null || true)
    SIG_HOSTNAME=$(trim "${SIG_HOSTNAME:-unknown}")
  fi
  if [[ -z $SIG_HOSTNAME ]]; then
    SIG_HOSTNAME=unknown
  fi

  if [[ -n ${MCV_DETECT_CPUINFO+x} ]]; then
    cpu_file=${MCV_DETECT_CPUINFO}
  else
    cpu_file=/proc/cpuinfo
  fi
  SIG_CPU=$(read_cpu_model "$cpu_file")

  if [[ -n ${MCV_DETECT_PRODUCT+x} ]]; then
    SIG_PRODUCT=$(trim "${MCV_DETECT_PRODUCT}")
  elif [[ -r /sys/class/dmi/id/product_name ]]; then
    SIG_PRODUCT=$(trim "$(< /sys/class/dmi/id/product_name)")
  else
    SIG_PRODUCT=
  fi
  case $SIG_PRODUCT in
    "To be filled by O.E.M."|"Default string"|"System Product Name")
      SIG_PRODUCT=
      ;;
  esac

  if [[ -n ${MCV_DETECT_ANDROID+x} ]]; then
    SIG_ANDROID=${MCV_DETECT_ANDROID:-0}
  else
    SIG_ANDROID=0
    os=$(uname -o 2>/dev/null || true)
    if [[ $os == *[Aa]ndroid* ]]; then
      SIG_ANDROID=1
    elif [[ -n ${TERMUX_VERSION:-} ]]; then
      SIG_ANDROID=1
    elif [[ ${PREFIX:-} == *com.termux* ]]; then
      SIG_ANDROID=1
    fi
  fi
  case $SIG_ANDROID in
    0|1) ;;
    *) die "MCV_DETECT_ANDROID must be 0 or 1" ;;
  esac

  if [[ -n ${MCV_DETECT_MODEL+x} ]]; then
    SIG_MODEL=$(trim "${MCV_DETECT_MODEL}")
  elif (( SIG_ANDROID == 1 )) && command -v getprop >/dev/null 2>&1; then
    SIG_MODEL=$(trim "$(getprop ro.product.model 2>/dev/null || true)")
  else
    SIG_MODEL=
  fi
}

choose_device() {
  local host product cpu model short
  host=$(lower "$SIG_HOSTNAME")
  product=$(lower "$SIG_PRODUCT")
  cpu=$(lower "$SIG_CPU")
  model=$(lower "$SIG_MODEL")
  short=${host%%.*}

  if [[ -n $REQUESTED ]]; then
    ACTIVE_ID=$REQUESTED
    if [[ -n $DEVICE_FLAG ]]; then
      DEVICE_REASON="override (--device)"
    else
      DEVICE_REASON="override (MCV_DEVICE)"
    fi
    return 0
  fi

  if (( SIG_ANDROID == 1 )); then
    if [[ $model == *pixel* ]]; then
      ACTIVE_ID=pixel
      DEVICE_REASON="Android/Termux, model ${SIG_MODEL}"
      return 0
    fi
    ACTIVE_ID=generic
    if [[ -n $SIG_MODEL ]]; then
      DEVICE_REASON="Android/Termux, model ${SIG_MODEL} is not a known Pixel"
    else
      DEVICE_REASON="Android/Termux, model unknown"
    fi
    return 0
  fi

  if [[ $product == *"latitude e5500"* || $product == *latitudee5500* ]]; then
    ACTIVE_ID=e5500
    DEVICE_REASON="DMI product name ${SIG_PRODUCT}"
    return 0
  fi
  if [[ $product == *"latitude e6540"* || $product == *latitudee6540* ]]; then
    ACTIVE_ID=e6540
    DEVICE_REASON="DMI product name ${SIG_PRODUCT}"
    return 0
  fi

  if [[ $short == goliath ]]; then
    ACTIVE_ID=e6540
    DEVICE_REASON="hostname ${SIG_HOSTNAME}"
    return 0
  fi
  if [[ $short == child ]]; then
    ACTIVE_ID=child
    DEVICE_REASON="hostname ${SIG_HOSTNAME}"
    return 0
  fi

  if [[ $product == *latitude* ]]; then
    if [[ $cpu == *"core 2"* || $cpu == *"core(tm)2"* || $cpu == *"core(tm) 2"* || $cpu == *core2duo* ]]; then
      ACTIVE_ID=e5500
      DEVICE_REASON="DMI product looks like a Latitude (${SIG_PRODUCT}) and cpuinfo is Core 2 (${SIG_CPU})"
      return 0
    fi
    if [[ $cpu =~ i[357]-[4][0-9]{3} ]]; then
      ACTIVE_ID=e6540
      DEVICE_REASON="DMI product looks like a Latitude (${SIG_PRODUCT}) and cpuinfo is 4th-gen Intel (${SIG_CPU})"
      return 0
    fi
  fi

  ACTIVE_ID=generic
  DEVICE_REASON="no known hostname, DMI product, or Android model"
}

activate_profile() {
  local id=$1 c
  if [[ -z ${PROFILE_DESC[$id]+x} ]]; then
    die "unknown device '$id'. Use one of: ${PROFILE_IDS[*]}"
  fi
  ACTIVE_ID=$id
  ACTIVE_DESC=${PROFILE_DESC[$id]}
  ACTIVE_KBPS=${PROFILE_MAX_KBPS[$id]}
  ACTIVE_10BIT=${PROFILE_10BIT[$id]}
  for c in h264 hevc vp9 vp8 av1 mpeg4 mpeg2video; do
    if [[ -z ${PROFILE_CODEC["$id:$c"]+x} ]]; then
      die "profile '$id' is missing a $c limit"
    fi
    ACTIVE_CODEC[$c]=${PROFILE_CODEC["$id:$c"]}
  done
}

set_platform_and_player() {
  if (( SIG_ANDROID == 1 )); then
    PLATFORM=android
  else
    PLATFORM=linux
  fi
  PLAYER=mpv
  if [[ $PLATFORM == android && ${PLAY_KIND:-} == video ]]; then
    if [[ ${MCV_ANDROID_VIDEO:-termux-open} == mpv ]]; then
      PLAYER=mpv
    else
      PLAYER=termux-open
    fi
  fi
}

resolve_media_dir() {
  if [[ -n ${MCV_DIR:-} ]]; then
    if [[ ! -d $MCV_DIR ]]; then
      fail "MCV_DIR is not a directory: $MCV_DIR"
    fi
    MEDIA_DIR=$(cd -- "$MCV_DIR" && pwd)
    return 0
  fi
  if [[ -d $HOME/mcv ]]; then
    MEDIA_DIR=$(cd -- "$HOME/mcv" && pwd)
    return 0
  fi
  MEDIA_DIR=$SCRIPT_DIR
}

resolve_cache_paths() {
  CACHE_DIR=${MCV_CACHE:-${XDG_CACHE_HOME:-$HOME/.cache}/mcv-shuffle}
  if [[ -n ${MCV_QUEUE:-} ]]; then
    QUEUE_FILE=$MCV_QUEUE
  else
    QUEUE_FILE=$CACHE_DIR/convert-queue.txt
  fi
}

set_folder() {
  FOLDER=$1
  if [[ $FOLDER == all ]]; then
    SEARCH_ROOT=$MEDIA_DIR
    return 0
  fi
  if [[ $FOLDER == */* || $FOLDER == . || $FOLDER == .. ]]; then
    die "pass a folder name inside the media directory, or 'all'. 'all' is a keyword, not a path."
  fi
  if [[ ! -d $MEDIA_DIR/$FOLDER ]]; then
    fail "no folder named '$FOLDER' in $MEDIA_DIR"
  fi
  SEARCH_ROOT=$MEDIA_DIR/$FOLDER
}

set_type() {
  TYPE=$1
  case $TYPE in
    flac)
      PLAY_KIND=audio
      EXTS=(flac)
      ;;
    mp3)
      PLAY_KIND=audio
      EXTS=(mp3)
      ;;
    music)
      PLAY_KIND=audio
      EXTS=(flac mp3 ogg opus m4a aac wav aiff wma ape)
      ;;
    webm)
      PLAY_KIND=video
      EXTS=(webm)
      ;;
    mp4)
      PLAY_KIND=video
      EXTS=(mp4 m4v)
      ;;
    video)
      PLAY_KIND=video
      EXTS=(webm mp4 m4v mkv avi mov mpg mpeg wmv ts m2ts ogv)
      ;;
    *)
      die "unknown type '$TYPE'. Use flac, mp3, music, webm, mp4, or video."
      ;;
  esac
}

collect_files() {
  local f base ext e matched
  FILES=()
  while IFS= read -r -d '' f; do
    case $f in
      "$CACHE_DIR"/*) continue ;;
    esac
    base=${f##*/}
    [[ $base == .* ]] && continue
    ext=${base##*.}
    [[ $base == "$ext" ]] && continue
    [[ $base == *.partial.* || $base == *.tmp ]] && continue
    ext=${ext,,}
    matched=0
    for e in "${EXTS[@]}"; do
      if [[ $ext == "$e" ]]; then
        matched=1
        break
      fi
    done
    if (( matched )); then
      FILES+=("$f")
    fi
  done < <(find "$SEARCH_ROOT" -type f ! -path '*/.*/*' -print0)
}

# Versions of one title share a base name and end in a resolution tag:
#   03GetBack4k.webm  03GetBack1080.mp4  03GetBack720.mp4
# A name with no tag (a legacy copy like 03GetBack.mp4) is its own base, so it
# is matched to tagged versions only when the base names are identical.
version_base() {
  local stem=$1
  if [[ $stem =~ ^(.+)(4k|1080|720|480|360)$ ]]; then
    VB_BASE=${BASH_REMATCH[1]}
    VB_TAG=${BASH_REMATCH[2]}
  else
    VB_BASE=$stem
    VB_TAG=
  fi
}

# From the files of one title (arguments), pick the single version to play:
# the tallest one this profile allows (H.264 mp4 wins a tie against other
# codecs), else the shortest one, which the fallback policy will then handle.
# Sets VERSION_PICK.
pick_version() {
  local f ext score low_score low_best=0 best_fit_score=-1 best_fit= low=
  VERSION_PICK=$1
  if (( $# < 2 )); then
    return 0
  fi
  for f in "$@"; do
    probe_video "$f" || continue
    ext=${f##*.}
    ext=${ext,,}
    score=$(( PROBE_H * 2 ))
    low_score=$(( PROBE_H * 2 + 1 ))
    if [[ $ext == mp4 || $ext == m4v ]]; then
      score=$(( score + 1 ))
      low_score=$(( PROBE_H * 2 ))
    fi
    if stream_rejection "$PROBE_CODEC" "$PROBE_W" "$PROBE_H" "$PROBE_BR" "$PROBE_PIX" >/dev/null; then
      if (( score > best_fit_score )); then
        best_fit_score=$score
        best_fit=$f
      fi
    elif [[ -z $low ]] || (( low_score < low_best )); then
      low_best=$low_score
      low=$f
    fi
  done
  if [[ -n $best_fit ]]; then
    VERSION_PICK=$best_fit
  elif [[ -n $low ]]; then
    VERSION_PICK=$low
  fi
}

# Keep one file per title. Skipped with --all-versions.
select_versions() {
  local f dir base stem key g
  local -a keys=() picked=() members=()
  local -A groups=()
  local sep=$'\x1f'
  for f in "${FILES[@]}"; do
    dir=${f%/*}
    base=${f##*/}
    stem=${base%.*}
    version_base "$stem"
    key="$dir/$VB_BASE"
    if [[ -z ${groups[$key]+x} ]]; then
      keys+=("$key")
      groups[$key]=$f
    else
      groups[$key]+="$sep$f"
    fi
  done
  for key in "${keys[@]}"; do
    g=${groups[$key]}
    IFS=$sep read -r -a members <<<"$g"
    pick_version "${members[@]}"
    picked+=("$VERSION_PICK")
    if (( DRY_RUN && ${#members[@]} > 1 )); then
      printf 'VERSION\t%s\t%s\tof %s\n' "$(relpath "$VERSION_PICK")" "$(relpath "${members[0]}")" "${#members[@]}"
    fi
  done
  FILES=("${picked[@]}")
}

shuffle_files() {
  local n=${#FILES[@]}
  local i j tmp item
  local -a shuffled=()
  if (( n < 2 )); then
    return 0
  fi
  if command -v shuf >/dev/null 2>&1; then
    while IFS= read -r -d '' item; do
      shuffled+=("$item")
    done < <(printf '%s\0' "${FILES[@]}" | shuf -z)
    if ((${#shuffled[@]} == n)); then
      FILES=("${shuffled[@]}")
      return 0
    fi
  fi
  for ((i = n - 1; i > 0; i--)); do
    j=$((RANDOM % (i + 1)))
    tmp=${FILES[i]}
    FILES[i]=${FILES[j]}
    FILES[j]=$tmp
  done
}

relpath() {
  local file=$1
  case $file in
    "$MEDIA_DIR"/*)
      printf '%s\n' "${file#"$MEDIA_DIR"/}"
      ;;
    *)
      printf '%s\n' "$file"
      ;;
  esac
}

# Returns 0 when the stream fits the active profile.
# On rejection, prints one reason line and returns 1.
stream_rejection() {
  local codec=$1 w=$2 h=$3 br=$4 pix=$5
  local limit max_w kbps label
  label=$(codec_label "$codec")
  if [[ -z ${ACTIVE_CODEC[$codec]+x} ]]; then
    printf '%s is not allowed on %s\n' "$label" "$ACTIVE_ID"
    return 1
  fi
  limit=${ACTIVE_CODEC[$codec]}
  if (( limit == 0 )); then
    printf '%s is not allowed on %s\n' "$label" "$ACTIVE_ID"
    return 1
  fi
  if (( h > limit )); then
    printf '%s %sx%s is taller than %s on %s\n' "$label" "$w" "$h" "$limit" "$ACTIVE_ID"
    return 1
  fi
  max_w=$(( (limit * 16 + 8) / 9 ))
  if (( w > max_w + 16 )); then
    printf '%s %sx%s is wider than %s on %s\n' "$label" "$w" "$h" "$max_w" "$ACTIVE_ID"
    return 1
  fi
  if (( ACTIVE_10BIT == 0 )) && [[ $pix == *10le || $pix == *10be || $pix == *12le || $pix == *12be || $pix == p010* ]]; then
    printf '%s %sx%s is 10-bit or 12-bit, which %s will not play\n' "$label" "$w" "$h" "$ACTIVE_ID"
    return 1
  fi
  if (( ACTIVE_KBPS > 0 && br > 0 )); then
    kbps=$((br / 1000))
    if (( kbps > ACTIVE_KBPS )); then
      printf '%s %sx%s is %s kbps, above the %s kbps limit on %s\n' \
        "$label" "$w" "$h" "$kbps" "$ACTIVE_KBPS" "$ACTIVE_ID"
      return 1
    fi
  fi
  return 0
}

probe_video() {
  local file=$1 csv br_fmt
  PROBE_CODEC=
  PROBE_W=
  PROBE_H=
  PROBE_BR=0
  PROBE_PIX=
  if ! csv=$("$BIN_FFPROBE" -v error -select_streams v:0 \
    -show_entries stream=codec_name,width,height,bit_rate,pix_fmt \
    -of csv=p=0:s=, -- "$file" 2>/dev/null); then
    return 1
  fi
  IFS=',' read -r PROBE_CODEC PROBE_W PROBE_H PROBE_BR PROBE_PIX <<<"$csv"
  if [[ -z ${PROBE_CODEC:-} || ! ${PROBE_W:-} =~ ^[0-9]+$ || ! ${PROBE_H:-} =~ ^[0-9]+$ ]]; then
    return 1
  fi
  if [[ ${PROBE_BR:-} == "N/A" || -z ${PROBE_BR:-} || ! $PROBE_BR =~ ^[0-9]+$ || $PROBE_BR == 0 ]]; then
    br_fmt=$("$BIN_FFPROBE" -v error -show_entries format=bit_rate -of csv=p=0 -- "$file" 2>/dev/null || true)
    if [[ $br_fmt =~ ^[0-9]+$ && $br_fmt != 0 ]]; then
      PROBE_BR=$br_fmt
    else
      PROBE_BR=0
    fi
  fi
  if [[ -z ${PROBE_PIX:-} ]]; then
    PROBE_PIX=unknown
  fi
  return 0
}

cache_file_for() {
  local file=$1 mtime size key
  mtime=$(stat -c %Y -- "$file")
  size=$(stat -c %s -- "$file")
  if have sha256sum; then
    key=$(printf '%s' "${file}|${size}|${mtime}|${ACTIVE_ID}|${ACTIVE_CODEC[h264]}|${ACTIVE_10BIT}|${ACTIVE_KBPS}" | sha256sum)
    key=${key%% *}
  else
    key=$(printf '%s' "${file}|${size}|${mtime}|${ACTIVE_ID}|${ACTIVE_CODEC[h264]}" | cksum)
    key=${key%% *}
  fi
  printf '%s\n' "$CACHE_DIR/${key}.mp4"
}

assess_file() {
  local file=$1 reason cache
  PLAN_TARGET=$file
  if [[ $PLAY_KIND == audio ]]; then
    PLAN_ACTION=play
    PLAN_REASON=audio
    return 0
  fi
  if ! probe_video "$file"; then
    PLAN_ACTION=skip
    PLAN_REASON="no readable video stream"
    PLAN_TARGET=
    return 0
  fi
  if reason=$(stream_rejection "$PROBE_CODEC" "$PROBE_W" "$PROBE_H" "$PROBE_BR" "$PROBE_PIX"); then
    PLAN_ACTION=play
    PLAN_REASON="${PROBE_CODEC} ${PROBE_W}x${PROBE_H} fits ${ACTIVE_ID}"
    PLAN_TARGET=$file
    return 0
  fi
  cache=$(cache_file_for "$file")
  if [[ -s $cache ]]; then
    PLAN_ACTION=cached
    PLAN_TARGET=$cache
    PLAN_REASON="$reason; using cached copy"
    return 0
  fi
  case $FALLBACK in
    convert)
      PLAN_ACTION=convert
      PLAN_TARGET=$cache
      PLAN_REASON=$reason
      ;;
    queue)
      PLAN_ACTION=queue
      PLAN_TARGET=$file
      PLAN_REASON=$reason
      ;;
    skip)
      PLAN_ACTION=skip
      PLAN_TARGET=
      PLAN_REASON=$reason
      ;;
  esac
}

convert_file() {
  local src=$1 dest=$2
  local max_h max_w tmp vf preset crf profile level has_audio audio_index
  local -a map_args audio_args rate_args ff_cmd
  if ! have "$BIN_FFMPEG"; then
    echo "ffmpeg is missing, so $(relpath "$src") cannot be converted." >&2
    install_hint
    return 1
  fi
  max_h=${ACTIVE_CODEC[h264]}
  max_w=$(( (max_h * 16 + 8) / 9 ))
  mkdir -p -- "$CACHE_DIR"
  tmp=$(mktemp --suffix=.mp4 "$CACHE_DIR/part.XXXXXX")
  vf="scale=w='min(${max_w},iw)':h='min(${max_h},ih)':force_original_aspect_ratio=decrease,scale=trunc(iw/2)*2:trunc(ih/2)*2"
  if [[ $ACTIVE_ID == e5500 ]]; then
    preset=ultrafast
    crf=28
    profile=main
    level=3.1
    # 720p30 stays inside H.264 level 3.1 and is kind to a Core 2.
    rate_args=(-r 30)
  else
    preset=veryfast
    crf=23
    profile=high
    rate_args=()
    if (( max_h <= 720 )); then
      level=3.1
    elif (( max_h <= 1080 )); then
      level=4.0
    elif (( max_h <= 1440 )); then
      level=5.0
    else
      level=5.1
    fi
  fi
  echo "Converting $(relpath "$src")"
  echo "Making an H.264 copy up to ${max_w}x${max_h}. This can take several minutes. ffmpeg progress follows."
  has_audio=0
  audio_index=$("$BIN_FFPROBE" -v error -select_streams a:0 -show_entries stream=index -of csv=p=0 -- "$src" 2>/dev/null || true)
  if [[ -n $audio_index ]]; then
    has_audio=1
  fi
  if (( has_audio )); then
    map_args=(-map 0:v:0 -map 0:a:0)
    audio_args=(-c:a aac -b:a 160k -ac 2)
  else
    map_args=(-map 0:v:0)
    audio_args=(-an)
  fi
  ff_cmd=(
    "$BIN_FFMPEG" -y -nostdin -hide_banner -stats -i "$src"
    "${map_args[@]}"
    -vf "$vf"
    -c:v libx264 -preset "$preset" -crf "$crf" -profile:v "$profile" -level:v "$level"
  )
  if ((${#rate_args[@]})); then
    ff_cmd+=("${rate_args[@]}")
  fi
  ff_cmd+=(-pix_fmt yuv420p "${audio_args[@]}" -movflags +faststart "$tmp")
  if ! "${ff_cmd[@]}"; then
    rm -f -- "$tmp"
    echo "ffmpeg failed on $(relpath "$src")." >&2
    return 1
  fi
  if [[ ! -s $tmp ]]; then
    rm -f -- "$tmp"
    echo "ffmpeg wrote an empty file for $(relpath "$src")." >&2
    return 1
  fi
  mv -f -- "$tmp" "$dest"
  echo "Saved a lighter copy for next time."
}

queue_add() {
  local file=$1
  mkdir -p -- "$(dirname -- "$QUEUE_FILE")"
  touch -- "$QUEUE_FILE"
  if grep -Fxq -- "$file" "$QUEUE_FILE"; then
    echo "Already queued: $(relpath "$file")"
    return 0
  fi
  printf '%s\n' "$file" >>"$QUEUE_FILE"
  echo "Queued for later: $(relpath "$file")"
  if (( QUEUE_HINT == 0 )); then
    echo "Run ./shuffle.sh --convert-queue when you want those lighter copies made."
    QUEUE_HINT=1
  fi
}

run_convert_queue() {
  local line file dest n=0 total converted=0 failed=0 dropped=0 cached=0
  local -a items=() keep=()
  local -A seen=()
  if [[ ! -f $QUEUE_FILE ]]; then
    echo "The queue is empty."
    echo "QUEUE=$QUEUE_FILE"
    return 0
  fi
  while IFS= read -r line || [[ -n $line ]]; do
    line=${line%$'\r'}
    [[ -z $line || $line == \#* ]] && continue
    items+=("$line")
  done <"$QUEUE_FILE"
  total=${#items[@]}
  if (( total == 0 )); then
    echo "The queue is empty."
    echo "QUEUE=$QUEUE_FILE"
    return 0
  fi
  for file in "${items[@]}"; do
    n=$((n + 1))
    if [[ -n ${seen[$file]+x} ]]; then
      continue
    fi
    seen[$file]=1
    if [[ ! -f $file ]]; then
      echo "[$n/$total] Missing, dropping from the queue: $file"
      dropped=$((dropped + 1))
      continue
    fi
    dest=$(cache_file_for "$file")
    if [[ -s $dest ]]; then
      echo "[$n/$total] Already cached: $(basename -- "$file")"
      cached=$((cached + 1))
      continue
    fi
    if (( DRY_RUN )); then
      printf 'QUEUE_ITEM\tconvert\t%s\t%s\n' "$file" "$dest"
      keep+=("$file")
      continue
    fi
    echo "[$n/$total] $(basename -- "$file")"
    if convert_file "$file" "$dest"; then
      converted=$((converted + 1))
    else
      failed=$((failed + 1))
      keep+=("$file")
    fi
  done
  if (( DRY_RUN )); then
    echo "Dry run: the queue file was left as it is ($total listed)."
    return 0
  fi
  if ((${#keep[@]} == 0)); then
    rm -f -- "$QUEUE_FILE"
  else
    printf '%s\n' "${keep[@]}" >"$QUEUE_FILE"
  fi
  echo "Queue done. Converted $converted, already cached $cached, failed $failed, missing $dropped."
}

print_header() {
  local product_show=${SIG_PRODUCT:-unreadable}
  cat <<EOF
Dry run. Nothing will be played, converted, or queued.

Machine
  hostname: $SIG_HOSTNAME
  cpu: $SIG_CPU
  product: $product_show
  android: $SIG_ANDROID${SIG_MODEL:+, model $SIG_MODEL}

Chosen device: $ACTIVE_ID
Why: $DEVICE_REASON
Profile: $ACTIVE_DESC
Fallback: $FALLBACK
Platform: $PLATFORM
Player: $PLAYER
Media: $MEDIA_DIR
Cache: $CACHE_DIR
Queue: $QUEUE_FILE
Limits (max height in pixels, 0 means refused):
  h264=${ACTIVE_CODEC[h264]} hevc=${ACTIVE_CODEC[hevc]} vp9=${ACTIVE_CODEC[vp9]} vp8=${ACTIVE_CODEC[vp8]} av1=${ACTIVE_CODEC[av1]} mpeg4=${ACTIVE_CODEC[mpeg4]} mpeg2=${ACTIVE_CODEC[mpeg2video]}
  max bitrate: ${ACTIVE_KBPS} kbps (0 means no cap)
  10-bit allowed: $ACTIVE_10BIT

DEVICE=$ACTIVE_ID
REASON=$DEVICE_REASON
FALLBACK=$FALLBACK
PLATFORM=$PLATFORM
PLAYER=$PLAYER
HOSTNAME=$SIG_HOSTNAME
CPU=$SIG_CPU
PRODUCT=$SIG_PRODUCT
ANDROID=$SIG_ANDROID
MODEL=$SIG_MODEL
PROFILE=$ACTIVE_DESC
MAX_KBPS=$ACTIVE_KBPS
TENBIT=$ACTIVE_10BIT
LIMITS=h264:${ACTIVE_CODEC[h264]},hevc:${ACTIVE_CODEC[hevc]},vp9:${ACTIVE_CODEC[vp9]},vp8:${ACTIVE_CODEC[vp8]},av1:${ACTIVE_CODEC[av1]},mpeg4:${ACTIVE_CODEC[mpeg4]},mpeg2:${ACTIVE_CODEC[mpeg2video]}
MEDIA=$MEDIA_DIR
CACHE=$CACHE_DIR
QUEUE=$QUEUE_FILE
EOF
}

print_plan() {
  local rel
  rel=$(relpath "$1")
  printf 'PLAN\t%s\t%s\t%s\n' "$PLAN_ACTION" "$rel" "$PLAN_REASON"
}

write_playlist() {
  local list=$1 p
  : >"$list"
  for p in "${PLAYLIST[@]}"; do
    case $p in
      *$'\n'*)
        echo "Skipping a file whose name contains a newline." >&2
        continue
        ;;
    esac
    printf '%s\n' "$p" >>"$list"
  done
}

play_termux() {
  local p ans count i=0
  if ! have "$BIN_OPEN"; then
    echo "termux-open is missing, so video cannot be handed to an Android player." >&2
    install_hint
    return 1
  fi
  count=${#PLAYLIST[@]}
  for p in "${PLAYLIST[@]}"; do
    i=$((i + 1))
    echo "Opening $i of $count in an Android player: $(basename -- "$p")"
    "$BIN_OPEN" "$p"
    if (( i < count )); then
      echo "Press Enter for the next video, or q then Enter to stop."
      if ! IFS= read -r ans; then
        echo "No more input. Stopping."
        break
      fi
      if [[ $ans == q || $ans == Q ]]; then
        echo "Stopping."
        break
      fi
    fi
  done
}

play_playlist() {
  local list=$1 rc
  local -a args
  if ((${#PLAYLIST[@]} == 0)); then
    echo "Nothing to play."
    return 0
  fi
  if [[ $PLAYER == termux-open ]]; then
    play_termux
    return 0
  fi
  if ! have "$BIN_MPV"; then
    echo "mpv is missing, so nothing can be played." >&2
    install_hint
    return 1
  fi
  write_playlist "$list"
  if [[ $PLAY_KIND == audio ]]; then
    echo "Starting mpv (audio) with ${#PLAYLIST[@]} file(s). q quits."
    args=(--no-video --playlist="$list")
  else
    echo "Starting mpv with ${#PLAYLIST[@]} file(s). q quits."
    args=(--playlist="$list")
  fi
  set +e
  "$BIN_MPV" "${args[@]}"
  rc=$?
  set -e
  if (( rc != 0 )); then
    echo "mpv stopped with status $rc." >&2
  fi
  return 0
}

cleanup() {
  if [[ -n ${PLAYLIST_FILE:-} ]]; then
    rm -f -- "$PLAYLIST_FILE"
  fi
}

parse_args() {
  local -a positional=()
  DEVICE_FLAG=
  FALLBACK_FLAG=
  while [[ $# -gt 0 ]]; do
    case $1 in
      -h|--help)
        HELP=1
        shift
        ;;
      --dry-run)
        DRY_RUN=1
        shift
        ;;
      --convert-queue)
        DO_QUEUE=1
        shift
        ;;
      --all-versions)
        ALL_VERSIONS=1
        shift
        ;;
      --device)
        if [[ $# -lt 2 ]]; then
          die "--device needs a name (e5500, e6540, child, pixel, or generic)"
        fi
        DEVICE_FLAG=$2
        shift 2
        ;;
      --device=*)
        DEVICE_FLAG=${1#--device=}
        shift
        ;;
      --fallback)
        if [[ $# -lt 2 ]]; then
          die "--fallback needs convert, queue, or skip"
        fi
        FALLBACK_FLAG=$2
        shift 2
        ;;
      --fallback=*)
        FALLBACK_FLAG=${1#--fallback=}
        shift
        ;;
      --)
        shift
        positional+=("$@")
        break
        ;;
      -*)
        die "unknown option '$1'. Try --help."
        ;;
      *)
        positional+=("$1")
        shift
        ;;
    esac
  done
  if ((${#positional[@]})); then
    POSITIONAL=("${positional[@]}")
  else
    POSITIONAL=()
  fi
  if [[ -n ${FALLBACK_FLAG} ]]; then
    FALLBACK=$FALLBACK_FLAG
  elif [[ -n ${MCV_FALLBACK:-} ]]; then
    FALLBACK=$MCV_FALLBACK
  else
    FALLBACK=convert
  fi
  case $FALLBACK in
    convert|queue|skip) ;;
    *) die "fallback must be convert, queue, or skip (got '$FALLBACK')" ;;
  esac
}

declare -ga POSITIONAL=()

main() {
  local f play_n=0 conv_n=0 queue_n=0 skip_n=0 cache_n=0
  trap cleanup EXIT
  parse_args "$@"
  if (( HELP )); then
    usage
    exit 0
  fi
  BIN_FFPROBE=${MCV_FFPROBE:-ffprobe}
  BIN_FFMPEG=${MCV_FFMPEG:-ffmpeg}
  BIN_MPV=${MCV_MPV:-mpv}
  BIN_OPEN=${MCV_TERMUX_OPEN:-termux-open}

  if [[ -n $DEVICE_FLAG ]]; then
    REQUESTED=$DEVICE_FLAG
  elif [[ -n ${MCV_DEVICE:-} ]]; then
    REQUESTED=$MCV_DEVICE
  else
    REQUESTED=
  fi

  load_profiles
  read_signals
  choose_device
  activate_profile "$ACTIVE_ID"
  resolve_media_dir
  resolve_cache_paths
  set_platform_and_player

  if (( DO_QUEUE )); then
    if ((${#POSITIONAL[@]} > 0)); then
      die "--convert-queue does not take a folder or a type"
    fi
    if (( DRY_RUN )); then
      print_header
    else
      echo "Device $ACTIVE_ID ($DEVICE_REASON)."
      echo "Converting the queue for this profile: $ACTIVE_DESC"
    fi
    if (( DRY_RUN == 0 )) && ! have "$BIN_FFMPEG"; then
      echo "ffmpeg is missing, so the queue cannot be converted." >&2
      install_hint
      exit 1
    fi
    run_convert_queue
    exit 0
  fi

  if ((${#POSITIONAL[@]} == 0)); then
    if (( DRY_RUN )); then
      print_header
      echo "No folder or type given, so no files were listed."
      exit 0
    fi
    die "need a folder (or all) and a type. Try --help."
  fi
  if ((${#POSITIONAL[@]} != 2)); then
    die "expected <folder|all> <type>. Try --help."
  fi

  set_folder "${POSITIONAL[0]}"
  set_type "${POSITIONAL[1]}"
  set_platform_and_player

  if (( DRY_RUN )); then
    print_header
    echo "FOLDER=$FOLDER"
    echo "TYPE=$TYPE"
    echo "KIND=$PLAY_KIND"
  else
    echo "Device $ACTIVE_ID ($DEVICE_REASON)."
    echo "Profile: $ACTIVE_DESC"
    echo "Fallback: $FALLBACK. Player: $PLAYER."
  fi

  if [[ $PLAY_KIND == video ]] && ! have "$BIN_FFPROBE"; then
    echo "ffprobe is missing, so video files cannot be checked against this machine." >&2
    install_hint
    exit 1
  fi

  collect_files
  if [[ $PLAY_KIND == video && $ALL_VERSIONS == 0 ]] && ((${#FILES[@]} > 1)); then
    select_versions
  fi
  if ((${#FILES[@]} == 0)); then
    echo "No $TYPE files under $SEARCH_ROOT."
    if (( DRY_RUN )); then
      echo "COUNT=0"
      echo "SUMMARY play=0 cached=0 convert=0 queue=0 skip=0"
    fi
    exit 0
  fi
  shuffle_files

  if (( DRY_RUN )); then
    echo "COUNT=${#FILES[@]}"
  else
    echo "Shuffled ${#FILES[@]} file(s) from $SEARCH_ROOT."
  fi

  PLAYLIST=()
  for f in "${FILES[@]}"; do
    assess_file "$f"
    if (( DRY_RUN )); then
      print_plan "$f"
    fi
    case $PLAN_ACTION in
      play)
        play_n=$((play_n + 1))
        if (( DRY_RUN == 0 )); then
          PLAYLIST+=("$PLAN_TARGET")
        fi
        ;;
      cached)
        cache_n=$((cache_n + 1))
        if (( DRY_RUN == 0 )); then
          PLAYLIST+=("$PLAN_TARGET")
        fi
        ;;
      convert)
        conv_n=$((conv_n + 1))
        if (( DRY_RUN == 0 )); then
          if convert_file "$f" "$PLAN_TARGET"; then
            PLAYLIST+=("$PLAN_TARGET")
          fi
        fi
        ;;
      queue)
        queue_n=$((queue_n + 1))
        if (( DRY_RUN == 0 )); then
          queue_add "$f"
        fi
        ;;
      skip)
        skip_n=$((skip_n + 1))
        if (( DRY_RUN == 0 )); then
          echo "Skipping $(relpath "$f"): $PLAN_REASON"
        fi
        ;;
      *)
        fail "internal: unknown plan '$PLAN_ACTION'"
        ;;
    esac
  done

  echo "SUMMARY play=$play_n cached=$cache_n convert=$conv_n queue=$queue_n skip=$skip_n"
  if (( DRY_RUN )); then
    exit 0
  fi
  if ((${#PLAYLIST[@]} == 0)); then
    echo "Nothing to play with these settings."
    exit 0
  fi
  PLAYLIST_FILE=$(mktemp)
  play_playlist "$PLAYLIST_FILE"
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
  main "$@"
fi
