#!/usr/bin/env bash
# Generate tiny clips and check device detection plus each fallback.
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "$0")/.." && pwd)
SH=$ROOT/shuffle.sh
INSTALL=$ROOT/install.sh
CHECKS=0

bad() {
  echo "FAIL: $*" >&2
  if [[ -n ${LAST_OUT:-} ]]; then
    printf '%s\n' "$LAST_OUT" >&2
  fi
  exit 1
}

ok() {
  CHECKS=$((CHECKS + 1))
}

expect_rc() {
  local want=$1
  if [[ ${LAST_RC:-} -ne $want ]]; then
    bad "exit $LAST_RC, wanted $want"
  fi
  ok
}

expect_line() {
  local line=$1
  if ! grep -Fxq -- "$line" <<<"${LAST_OUT:-}"; then
    bad "missing line: $line"
  fi
  ok
}

expect_has() {
  local text=$1
  if ! grep -Fq -- "$text" <<<"${LAST_OUT:-}"; then
    bad "missing text: $text"
  fi
  ok
}

expect_lacks() {
  local text=$1
  if grep -Fq -- "$text" <<<"${LAST_OUT:-}"; then
    bad "unexpected text: $text"
  fi
  ok
}

expect_action() {
  local file=$1 want=$2 got
  got=$(awk -F '\t' -v p="$file" '$1 == "PLAN" && $3 == p { print $2; exit }' <<<"${LAST_OUT:-}")
  if [[ $got != "$want" ]]; then
    bad "$file: wanted $want, got '${got:-<none>}'"
  fi
  ok
}

# Run shuffle.sh with an isolated cache. Extra env assignments go first:
#   run env MCV_DEVICE=child "$SH" --dry-run
run() {
  set +e
  LAST_OUT=$(
    env -u MCV_DEVICE -u MCV_FALLBACK -u MCV_PROFILES \
      -u MCV_DETECT_HOSTNAME -u MCV_DETECT_PRODUCT -u MCV_DETECT_CPUINFO \
      -u MCV_DETECT_ANDROID -u MCV_DETECT_MODEL \
      -u MCV_FFPROBE -u MCV_FFMPEG -u MCV_MPV -u MCV_TERMUX_OPEN \
      -u MCV_ANDROID_VIDEO \
      MCV_DIR="$MEDIA" MCV_CACHE="$CACHE" MCV_QUEUE="$QUEUE" \
      "$@" 2>&1
  )
  LAST_RC=$?
  set -e
}

echo "shellcheck"
shellcheck "$SH" "$INSTALL" "$ROOT/tests/run-tests.sh"
ok

echo "unit: profile decisions"
# Checked on its own above; the path is not a shellcheck constant.
# shellcheck disable=SC1090,SC1091
source "$SH"
load_profiles
activate_profile e5500

reason=$(stream_rejection h264 320 240 400000 yuv420p || true)
[[ -z $reason ]] || bad "320x240 h264 should fit e5500: $reason"
ok
reason=$(stream_rejection h264 1920 1080 400000 yuv420p || true)
[[ $reason == "H.264 1920x1080 is taller than 720 on e5500" ]] || bad "height: $reason"
ok
reason=$(stream_rejection h264 1920 720 400000 yuv420p || true)
[[ $reason == "H.264 1920x720 is wider than 1280 on e5500" ]] || bad "width: $reason"
ok
reason=$(stream_rejection hevc 640 360 400000 yuv420p || true)
[[ $reason == "HEVC is not allowed on e5500" ]] || bad "hevc: $reason"
ok
reason=$(stream_rejection vp9 320 240 400000 yuv420p || true)
[[ $reason == "VP9 is not allowed on e5500" ]] || bad "vp9: $reason"
ok
reason=$(stream_rejection av1 320 240 400000 yuv420p || true)
[[ $reason == "AV1 is not allowed on e5500" ]] || bad "av1: $reason"
ok
reason=$(stream_rejection vp8 320 240 400000 yuv420p || true)
[[ -z $reason ]] || bad "vp8 320x240 should fit e5500: $reason"
ok
reason=$(stream_rejection vp8 1280 720 400000 yuv420p || true)
[[ $reason == "VP8 1280x720 is taller than 480 on e5500" ]] || bad "vp8 tall: $reason"
ok
reason=$(stream_rejection mpeg4 640 480 400000 yuv420p || true)
[[ -z $reason ]] || bad "mpeg4 should fit e5500: $reason"
ok
reason=$(stream_rejection ffv1 320 240 400000 yuv420p || true)
[[ $reason == "ffv1 is not allowed on e5500" ]] || bad "ffv1: $reason"
ok
reason=$(stream_rejection h264 640 360 9000000 yuv420p || true)
[[ $reason == "H.264 640x360 is 9000 kbps, above the 8000 kbps limit on e5500" ]] || bad "bitrate: $reason"
ok
reason=$(stream_rejection h264 640 360 400000 yuv420p10le || true)
[[ $reason == "H.264 640x360 is 10-bit or 12-bit, which e5500 will not play" ]] || bad "10-bit: $reason"
ok

activate_profile e6540
reason=$(stream_rejection h264 1920 1080 400000 yuv420p || true)
[[ -z $reason ]] || bad "1080p h264 should fit e6540: $reason"
ok
reason=$(stream_rejection h264 3840 2160 400000 yuv420p || true)
[[ $reason == "H.264 3840x2160 is taller than 1080 on e6540" ]] || bad "4k e6540: $reason"
ok
reason=$(stream_rejection hevc 640 360 400000 yuv420p || true)
[[ -z $reason ]] || bad "hevc should fit e6540: $reason"
ok
reason=$(stream_rejection av1 1280 720 400000 yuv420p || true)
[[ $reason == "AV1 1280x720 is taller than 480 on e6540" ]] || bad "av1 e6540: $reason"
ok
reason=$(stream_rejection h264 640 360 400000 yuv420p10le || true)
[[ -z $reason ]] || bad "10-bit should fit e6540: $reason"
ok

activate_profile child
reason=$(stream_rejection av1 1280 720 400000 yuv420p || true)
[[ -z $reason ]] || bad "720p av1 should fit child: $reason"
ok
reason=$(stream_rejection h264 3840 2160 400000 yuv420p || true)
[[ $reason == "H.264 3840x2160 is taller than 1440 on child" ]] || bad "4k child: $reason"
ok

activate_profile pixel
reason=$(stream_rejection av1 3840 2160 80000000 yuv420p || true)
[[ -z $reason ]] || bad "4k av1 should fit pixel: $reason"
ok

activate_profile generic
reason=$(stream_rejection hevc 640 360 400000 yuv420p || true)
[[ $reason == "HEVC is not allowed on generic" ]] || bad "generic hevc: $reason"
ok
reason=$(stream_rejection vp9 1280 720 400000 yuv420p || true)
[[ -z $reason ]] || bad "720p vp9 should fit generic: $reason"
ok
reason=$(stream_rejection vp9 1920 1080 400000 yuv420p || true)
[[ $reason == "VP9 1920x1080 is taller than 720 on generic" ]] || bad "generic vp9: $reason"
ok

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
MEDIA=$TMP/media
CACHE=$TMP/cache
QUEUE=$TMP/queue.txt
HEAVY=$TMP/heavy
mkdir -p "$MEDIA/band" "$MEDIA/other" "$MEDIA/all" "$HEAVY" "$CACHE"

gen() {
  local size=$1 codec=$2 dest=$3
  case $codec in
    h264)
      ffmpeg -y -loglevel error -f lavfi -i "testsrc=size=${size}:rate=10" -frames:v 2 \
        -c:v libx264 -preset ultrafast -pix_fmt yuv420p -an "$dest"
      ;;
    hevc)
      ffmpeg -y -loglevel error -f lavfi -i "testsrc=size=${size}:rate=10" -frames:v 2 \
        -c:v libx265 -preset ultrafast -x265-params log-level=error -pix_fmt yuv420p -an "$dest"
      ;;
    vp9)
      ffmpeg -y -loglevel error -f lavfi -i "testsrc=size=${size}:rate=10" -frames:v 2 \
        -c:v libvpx-vp9 -deadline realtime -cpu-used 8 -b:v 200k -pix_fmt yuv420p -an "$dest"
      ;;
    av1)
      ffmpeg -y -loglevel error -f lavfi -i "testsrc=size=${size}:rate=10" -frames:v 2 \
        -c:v libsvtav1 -preset 12 -svtav1-params log-level=0 -pix_fmt yuv420p -an "$dest"
      ;;
    *)
      bad "unknown generator codec $codec"
      ;;
  esac
}

echo "generating clips"
gen 320x240 h264 "$MEDIA/band/ok.h264.mp4"
cp -f "$MEDIA/band/ok.h264.mp4" "$MEDIA/band/spaced name.mp4"
cp -f "$MEDIA/band/ok.h264.mp4" "$MEDIA/other/ok.h264.mp4"
cp -f "$MEDIA/band/ok.h264.mp4" "$MEDIA/all/decoy.mp4"
gen 1920x1080 h264 "$MEDIA/band/hd.h264.mp4"
cp -f "$MEDIA/band/hd.h264.mp4" "$HEAVY/only.mp4"
gen 3840x2160 h264 "$MEDIA/band/uhd.h264.mp4"
gen 640x360 hevc "$MEDIA/band/tiny.hevc.mp4"
gen 1280x720 vp9 "$MEDIA/band/hd.vp9.webm"
gen 1280x720 av1 "$MEDIA/band/hd.av1.mp4"
ffmpeg -y -loglevel error -f lavfi -i "sine=frequency=440:duration=0.3" -c:a flac "$MEDIA/band/tone.flac"
ffmpeg -y -loglevel error -f lavfi -i "sine=frequency=440:duration=0.3" -c:a libmp3lame -q:a 9 "$MEDIA/band/tone.mp3"
cp -f "$MEDIA/band/tone.mp3" "$MEDIA/other/tone.mp3"
cp -f "$MEDIA/band/tone.mp3" "$MEDIA/band/spaced tone.mp3"

echo "help and usage errors"
run "$SH" --help
expect_rc 0
expect_has "MCV_DIR"
expect_has "all music"
run "$INSTALL" --help
expect_rc 0
expect_has "git pull"
run "$SH" --not-a-flag
expect_rc 2
run "$SH" only-one-arg
expect_rc 2
run "$SH" missing-folder music
expect_rc 1
expect_has "no folder named"
run "$SH" ../outside music
expect_rc 2

echo "this machine, with no override"
run "$SH" --dry-run
expect_rc 0
expect_line "DEVICE=generic"
expect_line "PLATFORM=linux"
expect_line "ANDROID=0"
expect_line "FALLBACK=convert"
expect_has "No folder or type given"

echo "detection signals"
run env MCV_DETECT_PRODUCT="Latitude E5500" MCV_DETECT_HOSTNAME=child "$SH" --dry-run
expect_rc 0
expect_line "DEVICE=e5500"
expect_line "REASON=DMI product name Latitude E5500"
expect_line "LIMITS=h264:720,hevc:0,vp9:0,vp8:480,av1:0,mpeg4:720,mpeg2:720"
expect_line "TENBIT=0"

run env MCV_DETECT_PRODUCT="" MCV_DETECT_HOSTNAME=Goliath "$SH" --dry-run
expect_rc 0
expect_line "DEVICE=e6540"
expect_line "REASON=hostname Goliath"
expect_line "LIMITS=h264:1080,hevc:1080,vp9:1080,vp8:1080,av1:480,mpeg4:1080,mpeg2:1080"

run env MCV_DETECT_PRODUCT="" MCV_DETECT_HOSTNAME=child.local "$SH" --dry-run
expect_rc 0
expect_line "DEVICE=child"
expect_line "REASON=hostname child.local"

run env MCV_DETECT_ANDROID=1 MCV_DETECT_MODEL="Pixel 6 Pro" MCV_DETECT_PRODUCT="ignored" \
  "$SH" --dry-run
expect_rc 0
expect_line "DEVICE=pixel"
expect_line "PLATFORM=android"
expect_line "ANDROID=1"
expect_line "MODEL=Pixel 6 Pro"
expect_has "Android/Termux, model Pixel 6 Pro"

run env MCV_DETECT_ANDROID=1 MCV_DETECT_MODEL="SM-G991B" MCV_DETECT_PRODUCT="" \
  "$SH" --dry-run
expect_rc 0
expect_line "DEVICE=generic"
expect_line "PLATFORM=android"
expect_has "not a known Pixel"

printf 'model name\t: Intel(R) Core(TM)2 Duo CPU P8700 @ 2.53GHz\n' >"$TMP/cpu-core2.txt"
run env MCV_DETECT_PRODUCT="Latitude E5410" MCV_DETECT_HOSTNAME=laptop \
  MCV_DETECT_CPUINFO="$TMP/cpu-core2.txt" "$SH" --dry-run
expect_rc 0
expect_line "DEVICE=e5500"
expect_has "cpuinfo is Core 2"

printf 'model name\t: Intel(R) Core(TM) i7-4810MQ CPU @ 2.80GHz\n' >"$TMP/cpu-4th.txt"
run env MCV_DETECT_PRODUCT="Latitude E6440" MCV_DETECT_HOSTNAME=laptop \
  MCV_DETECT_CPUINFO="$TMP/cpu-4th.txt" "$SH" --dry-run
expect_rc 0
expect_line "DEVICE=e6540"
expect_has "4th-gen Intel"

printf 'model name\t: Intel(R) Core(TM) i7-7600U CPU @ 2.80GHz\n' >"$TMP/cpu-7th.txt"
run env MCV_DETECT_PRODUCT="Latitude E7470" MCV_DETECT_HOSTNAME=laptop \
  MCV_DETECT_CPUINFO="$TMP/cpu-7th.txt" "$SH" --dry-run
expect_rc 0
expect_line "DEVICE=generic"

run env MCV_DETECT_HOSTNAME=Goliath MCV_DETECT_PRODUCT="" \
  "$SH" --device e5500 --dry-run
expect_rc 0
expect_line "DEVICE=e5500"
expect_line "REASON=override (--device)"

run env MCV_DEVICE=child MCV_DETECT_HOSTNAME=other MCV_DETECT_PRODUCT="" \
  "$SH" --dry-run
expect_rc 0
expect_line "DEVICE=child"
expect_line "REASON=override (MCV_DEVICE)"

run env MCV_DEVICE=child "$SH" --device pixel --dry-run
expect_rc 0
expect_line "DEVICE=pixel"
expect_line "REASON=override (--device)"

echo "e5500 fallbacks on generated files"
run "$SH" --device e5500 --fallback convert --dry-run all video
expect_rc 0
expect_line "FALLBACK=convert"
expect_line "PLAYER=mpv"
expect_line "COUNT=9"
expect_line "SUMMARY play=4 cached=0 convert=5 queue=0 skip=0"
expect_action "band/ok.h264.mp4" play
expect_action "band/spaced name.mp4" play
expect_action "other/ok.h264.mp4" play
expect_action "all/decoy.mp4" play
expect_action "band/hd.h264.mp4" convert
expect_action "band/uhd.h264.mp4" convert
expect_action "band/tiny.hevc.mp4" convert
expect_action "band/hd.vp9.webm" convert
expect_action "band/hd.av1.mp4" convert
expect_has "H.264 1920x1080 is taller than 720 on e5500"
expect_has "HEVC is not allowed on e5500"
expect_has "VP9 is not allowed on e5500"
expect_has "AV1 is not allowed on e5500"
[[ ! -e $QUEUE ]] || bad "dry-run convert wrote the queue"
ok
[[ -z $(find "$CACHE" -type f -print -quit) ]] || bad "dry-run convert wrote a cache file"
ok

run "$SH" --device e5500 --fallback queue --dry-run all video
expect_rc 0
expect_line "SUMMARY play=4 cached=0 convert=0 queue=5 skip=0"
expect_action "band/hd.h264.mp4" queue
expect_action "band/tiny.hevc.mp4" queue
expect_action "band/ok.h264.mp4" play
[[ ! -e $QUEUE ]] || bad "dry-run queue wrote the queue file"
ok

run "$SH" --device e5500 --fallback skip --dry-run all video
expect_rc 0
expect_line "SUMMARY play=4 cached=0 convert=0 queue=0 skip=5"
expect_action "band/hd.h264.mp4" skip
expect_action "band/uhd.h264.mp4" skip
expect_action "band/hd.vp9.webm" skip
expect_action "band/ok.h264.mp4" play

echo "other profiles on the same files"
run "$SH" --device e6540 --fallback skip --dry-run all video
expect_rc 0
expect_line "SUMMARY play=7 cached=0 convert=0 queue=0 skip=2"
expect_action "band/hd.h264.mp4" play
expect_action "band/tiny.hevc.mp4" play
expect_action "band/hd.vp9.webm" play
expect_action "band/hd.av1.mp4" skip
expect_action "band/uhd.h264.mp4" skip

run "$SH" --device child --fallback skip --dry-run all video
expect_rc 0
expect_line "SUMMARY play=8 cached=0 convert=0 queue=0 skip=1"
expect_action "band/hd.av1.mp4" play
expect_action "band/uhd.h264.mp4" skip
expect_action "band/hd.h264.mp4" play

run "$SH" --device pixel --fallback skip --dry-run all video
expect_rc 0
expect_line "SUMMARY play=9 cached=0 convert=0 queue=0 skip=0"
expect_action "band/uhd.h264.mp4" play
expect_action "band/hd.av1.mp4" play

run "$SH" --device generic --fallback skip --dry-run all video
expect_rc 0
expect_line "SUMMARY play=6 cached=0 convert=0 queue=0 skip=3"
expect_action "band/hd.h264.mp4" play
expect_action "band/hd.vp9.webm" play
expect_action "band/tiny.hevc.mp4" skip
expect_action "band/hd.av1.mp4" skip
expect_action "band/uhd.h264.mp4" skip

run env MCV_DETECT_ANDROID=1 MCV_DETECT_MODEL="Pixel 6 Pro" \
  "$SH" --fallback skip --dry-run all video
expect_rc 0
expect_line "DEVICE=pixel"
expect_line "PLAYER=termux-open"
expect_line "PLATFORM=android"
expect_action "band/ok.h264.mp4" play

echo "type and folder filters"
run "$SH" --dry-run all music
expect_rc 0
expect_line "KIND=audio"
expect_line "COUNT=4"
expect_line "SUMMARY play=4 cached=0 convert=0 queue=0 skip=0"
expect_action "band/tone.flac" play
expect_action "band/tone.mp3" play
expect_action "band/spaced tone.mp3" play
expect_action "other/tone.mp3" play
if awk -F '\t' '$1 == "PLAN" && $3 ~ /\.(mp4|webm)$/ { found=1 } END { exit (found ? 0 : 1) }' <<<"${LAST_OUT:-}"; then
  bad "music mode listed a video"
fi
ok

run "$SH" --dry-run all flac
expect_rc 0
expect_line "COUNT=1"
expect_action "band/tone.flac" play

run "$SH" --dry-run band mp3
expect_rc 0
expect_line "COUNT=2"
expect_action "band/tone.mp3" play
expect_action "band/spaced tone.mp3" play
expect_lacks "other/tone.mp3"

run "$SH" --device e5500 --fallback convert --dry-run all webm
expect_rc 0
expect_line "COUNT=1"
expect_action "band/hd.vp9.webm" convert

run "$SH" --device e6540 --fallback skip --dry-run all mp4
expect_rc 0
expect_line "COUNT=8"
expect_lacks "band/hd.vp9.webm"
expect_lacks "tone.flac"

echo "profiles.conf is what the decisions use"
sed -E 's/^e5500 \|.*/e5500 | edited for test | 8000 | no | 1080 | 0 | 0 | 480 | 0 | 720 | 720/' \
  "$ROOT/profiles.conf" >"$TMP/profiles.conf"
run env MCV_PROFILES="$TMP/profiles.conf" \
  "$SH" --device e5500 --fallback skip --dry-run all video
expect_rc 0
expect_line "LIMITS=h264:1080,hevc:0,vp9:0,vp8:480,av1:0,mpeg4:720,mpeg2:720"
expect_action "band/hd.h264.mp4" play
expect_action "band/uhd.h264.mp4" skip
expect_action "band/tiny.hevc.mp4" skip

echo "missing tools"
run env MCV_FFPROBE=ffprobe-not-installed "$SH" --device e5500 --dry-run all video
expect_rc 1
expect_has "sudo apt install mpv ffmpeg"
expect_has "ffprobe is missing"
expect_line "DEVICE=e5500"

run env MCV_DETECT_ANDROID=1 MCV_DETECT_MODEL="Pixel 6 Pro" MCV_FFPROBE=ffprobe-not-installed \
  "$SH" --dry-run all video
expect_rc 1
expect_has "pkg install mpv ffmpeg"
expect_has "pkg install termux-api"
expect_line "DEVICE=pixel"

run env MCV_FFPROBE=ffprobe-not-installed "$SH" --dry-run all music
expect_rc 0
expect_line "KIND=audio"
expect_action "band/tone.flac" play

echo "real convert, queue, and cache reuse"
STUB=$TMP/mpv-stub
STUB_LOG=$TMP/mpv-stub.log
cat >"$STUB" <<EOF
#!/bin/sh
printf '%s\n' "\$@" > "$STUB_LOG"
playlist=
for a in "\$@"; do
  case \$a in
    --playlist=*) playlist=\${a#--playlist=} ;;
  esac
done
if [ -n "\$playlist" ]; then
  printf '%s\n' --PLAYLIST-- >> "$STUB_LOG"
  cat "\$playlist" >> "$STUB_LOG"
fi
exit 0
EOF
chmod +x "$STUB"

HEAVY_CACHE=$TMP/heavy-cache
HEAVY_QUEUE=$TMP/heavy-queue.txt
MEDIA=$HEAVY
CACHE=$HEAVY_CACHE
QUEUE=$HEAVY_QUEUE

run env MCV_MPV="$STUB" "$SH" --device e5500 --fallback queue all video
expect_rc 0
expect_has "Queued for later: only.mp4"
[[ -f $HEAVY_QUEUE ]] || bad "queue file was not written"
ok
grep -Fxq "$HEAVY/only.mp4" "$HEAVY_QUEUE" || bad "queue is missing the source path"
ok
[[ ! -e $STUB_LOG ]] || bad "queue mode started mpv"
ok

run "$SH" --device e5500 --convert-queue
expect_rc 0
expect_has "Queue done."
expect_has "Converted 1"
[[ ! -e $HEAVY_QUEUE ]] || bad "queue file should be removed after a successful convert"
ok
cache_mp4=$(find "$HEAVY_CACHE" -name '*.mp4' ! -name 'part.*' -type f -print -quit)
[[ -n $cache_mp4 && -s $cache_mp4 ]] || bad "converted file missing"
ok
probed=$(ffprobe -v error -select_streams v:0 -show_entries stream=codec_name,height -of csv=p=0:s=, "$cache_mp4")
[[ $probed == "h264,720" ]] || bad "cache probe got '$probed', wanted h264,720"
ok

run "$SH" --device e5500 --fallback skip --dry-run all video
expect_rc 0
expect_action "only.mp4" cached
expect_line "SUMMARY play=0 cached=1 convert=0 queue=0 skip=0"
expect_has "using cached copy"

rm -f "$STUB_LOG"
run env MCV_MPV="$STUB" "$SH" --device e5500 --fallback skip all video
expect_rc 0
expect_has "Starting mpv"
[[ -f $STUB_LOG ]] || bad "mpv stub was not called"
ok
grep -q -- '--PLAYLIST--' "$STUB_LOG" || bad "stub did not see a playlist"
ok
grep -Fq -- "$cache_mp4" "$STUB_LOG" || bad "playlist did not contain the cached file"
ok
grep -Fq -- "$HEAVY/only.mp4" "$STUB_LOG" && bad "playlist played the original heavy file"
ok
grep -q -- '--no-video' "$STUB_LOG" && bad "video mode passed --no-video"
ok

echo "audio playback uses mpv --no-video"
MEDIA=$TMP/media
CACHE=$TMP/cache-audio
QUEUE=$TMP/queue-audio.txt
rm -f "$STUB_LOG"
run env MCV_MPV="$STUB" "$SH" all music
expect_rc 0
expect_has "Starting mpv (audio)"
grep -q -- '--no-video' "$STUB_LOG" || bad "audio mode did not pass --no-video"
ok
grep -Fq -- "spaced tone.mp3" "$STUB_LOG" || bad "playlist dropped the spaced filename"
ok
grep -Fq -- "tone.flac" "$STUB_LOG" || bad "playlist dropped the flac"
ok

echo "phone video stops on q and uses termux-open"
OPEN_STUB=$TMP/open-stub
OPEN_LOG=$TMP/open-stub.log
cat >"$OPEN_STUB" <<EOF
#!/bin/sh
printf '%s\n' "\$@" >> "$OPEN_LOG"
exit 0
EOF
chmod +x "$OPEN_STUB"
: >"$OPEN_LOG"
set +e
LAST_OUT=$(
  printf 'q\n' | env -u MCV_DEVICE -u MCV_FALLBACK -u MCV_PROFILES \
    -u MCV_DETECT_HOSTNAME -u MCV_DETECT_PRODUCT -u MCV_DETECT_CPUINFO \
    -u MCV_FFPROBE -u MCV_FFMPEG -u MCV_MPV \
    MCV_DIR="$MEDIA" MCV_CACHE="$CACHE" MCV_QUEUE="$QUEUE" \
    MCV_DETECT_ANDROID=1 MCV_DETECT_MODEL="Pixel 6 Pro" \
    MCV_TERMUX_OPEN="$OPEN_STUB" \
    "$SH" --fallback skip all video 2>&1
)
LAST_RC=$?
set -e
expect_rc 0
expect_has "Opening 1 of"
expect_has "Stopping."
opens=$(grep -c . "$OPEN_LOG" || true)
[[ $opens -eq 1 ]] || bad "termux-open ran $opens times, wanted 1"
ok

echo "missing mpv prints the apt hint"
run env MCV_MPV=mpv-not-installed "$SH" all flac
expect_rc 1
expect_has "mpv is missing"
expect_has "sudo apt install mpv ffmpeg"

echo "install.sh links and copies"
HOME_DIR=$TMP/home
mkdir -p "$HOME_DIR"
run_install() {
  set +e
  LAST_OUT=$(HOME="$HOME_DIR" "$INSTALL" "$@" 2>&1)
  LAST_RC=$?
  set -e
}
run_install --dir "$HOME_DIR/mcv"
expect_rc 0
[[ -L $HOME_DIR/mcv/shuffle.sh ]] || bad "shuffle.sh was not linked"
ok
[[ -L $HOME_DIR/mcv/profiles.conf ]] || bad "profiles.conf was not linked"
ok
[[ $(readlink "$HOME_DIR/mcv/shuffle.sh") == "$SH" ]] || bad "link target is wrong"
ok

run_install --copy --dir "$HOME_DIR/mcv-copy"
expect_rc 0
[[ -f $HOME_DIR/mcv-copy/shuffle.sh && ! -L $HOME_DIR/mcv-copy/shuffle.sh ]] || bad "copy mode did not write a regular file"
ok
[[ -x $HOME_DIR/mcv-copy/shuffle.sh ]] || bad "copied shuffle.sh is not executable"
ok
grep -q 'Latitude E5500' "$HOME_DIR/mcv-copy/profiles.conf" || bad "copied profiles.conf is missing the E5500 line"
ok

echo "OK $CHECKS checks"
