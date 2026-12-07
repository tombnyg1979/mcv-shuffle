# Sample output

Terminal output from `shuffle.sh`, captured on this machine and pasted below without edits. Lines that are not inside a code block are notes about the run. Anything simulated or stubbed is named in those notes.

This host is not one of Tomas's machines. Its hostname is `cursor`, the CPU line is a Xeon, and `/sys/class/dmi/id/product_name` cannot be read, so the product line says `unreadable`. Cache and library paths were pointed at `/tmp/mcv-samples` with `MCV_DIR`, `MCV_CACHE`, and `MCV_QUEUE`. Other `MCV_*` variables were unset. Test clips are a few frames or a fraction of a second long.

## What was simulated or stubbed

- Pixel / Termux: this host is Linux. `MCV_DETECT_ANDROID=1` and `MCV_DETECT_MODEL=Pixel 6 Pro` were set so the script would take the Android path. The profile was still forced with `--device pixel`.
- Goliath: `goliath` is a hostname, not a profile id. `--device goliath` is the real rejection from the script. A second run set only `MCV_DETECT_HOSTNAME=Goliath`. The CPU and the missing DMI product on that run are this machine's real values.
- `termux-open`: not installed here. `MCV_TERMUX_OPEN` pointed at a stub that prints `termux-open stub received:` and exits 0. The lines before that are from `shuffle.sh`.
- `mpv`: not installed here. Nothing was substituted for it. The convert runs and the flac run stop on the script's own install hint. Exit status of those three runs is 1.
- Dry runs and the handoff exited 0. `--device goliath` exited 2.

A file that fits the profile is reported with codec and size. The measured bitrate is printed in the verdict when it is over that profile's cap.

ffmpeg's progress update ends with a carriage return. That byte is kept in the conversion logs below, so the next status message begins on the same row, the way it did in the terminal.

## 1. Device detection

### e5500

```
MCV_DIR=/tmp/mcv-samples/empty MCV_CACHE=/tmp/mcv-samples/cache-empty MCV_QUEUE=/tmp/mcv-samples/q-empty.txt ./shuffle.sh --device e5500 --dry-run
```

```
Dry run. Nothing will be played, converted, or queued.

Machine
  hostname: cursor
  cpu: Intel(R) Xeon(R) Processor
  product: unreadable
  android: 0

Chosen device: e5500
Why: override (--device)
Profile: Dell Latitude E5500, Core 2 era, no modern hardware decode
Fallback: convert
Platform: linux
Player: mpv
Media: /tmp/mcv-samples/empty
Cache: /tmp/mcv-samples/cache-empty
Queue: /tmp/mcv-samples/q-empty.txt
Limits (max height in pixels, 0 means refused):
  h264=720 hevc=0 vp9=0 vp8=480 av1=0 mpeg4=720 mpeg2=720
  max bitrate: 8000 kbps (0 means no cap)
  10-bit allowed: 0

DEVICE=e5500
REASON=override (--device)
FALLBACK=convert
PLATFORM=linux
PLAYER=mpv
HOSTNAME=cursor
CPU=Intel(R) Xeon(R) Processor
PRODUCT=
ANDROID=0
MODEL=
PROFILE=Dell Latitude E5500, Core 2 era, no modern hardware decode
MAX_KBPS=8000
TENBIT=0
LIMITS=h264:720,hevc:0,vp9:0,vp8:480,av1:0,mpeg4:720,mpeg2:720
MEDIA=/tmp/mcv-samples/empty
CACHE=/tmp/mcv-samples/cache-empty
QUEUE=/tmp/mcv-samples/q-empty.txt
No folder or type given, so no files were listed.
```

### e6540

```
MCV_DIR=/tmp/mcv-samples/empty MCV_CACHE=/tmp/mcv-samples/cache-empty MCV_QUEUE=/tmp/mcv-samples/q-empty.txt ./shuffle.sh --device e6540 --dry-run
```

```
Dry run. Nothing will be played, converted, or queued.

Machine
  hostname: cursor
  cpu: Intel(R) Xeon(R) Processor
  product: unreadable
  android: 0

Chosen device: e6540
Why: override (--device)
Profile: Dell Latitude E6540 (hostname Goliath), 4th-gen Intel
Fallback: convert
Platform: linux
Player: mpv
Media: /tmp/mcv-samples/empty
Cache: /tmp/mcv-samples/cache-empty
Queue: /tmp/mcv-samples/q-empty.txt
Limits (max height in pixels, 0 means refused):
  h264=1080 hevc=1080 vp9=1080 vp8=1080 av1=480 mpeg4=1080 mpeg2=1080
  max bitrate: 20000 kbps (0 means no cap)
  10-bit allowed: 1

DEVICE=e6540
REASON=override (--device)
FALLBACK=convert
PLATFORM=linux
PLAYER=mpv
HOSTNAME=cursor
CPU=Intel(R) Xeon(R) Processor
PRODUCT=
ANDROID=0
MODEL=
PROFILE=Dell Latitude E6540 (hostname Goliath), 4th-gen Intel
MAX_KBPS=20000
TENBIT=1
LIMITS=h264:1080,hevc:1080,vp9:1080,vp8:1080,av1:480,mpeg4:1080,mpeg2:1080
MEDIA=/tmp/mcv-samples/empty
CACHE=/tmp/mcv-samples/cache-empty
QUEUE=/tmp/mcv-samples/q-empty.txt
No folder or type given, so no files were listed.
```

### pixel, with Termux simulated

`MCV_DETECT_ANDROID` and `MCV_DETECT_MODEL` are simulated. The folder `all video` was passed so the player line is the video player. The media directory was empty.

```
MCV_DETECT_ANDROID=1 MCV_DETECT_MODEL='Pixel 6 Pro' MCV_DIR=/tmp/mcv-samples/empty MCV_CACHE=/tmp/mcv-samples/cache-empty MCV_QUEUE=/tmp/mcv-samples/q-empty.txt ./shuffle.sh --device pixel --dry-run all video
```

```
Dry run. Nothing will be played, converted, or queued.

Machine
  hostname: cursor
  cpu: Intel(R) Xeon(R) Processor
  product: unreadable
  android: 1, model Pixel 6 Pro

Chosen device: pixel
Why: override (--device)
Profile: Pixel phone under Termux, hardware decode up to 4K
Fallback: convert
Platform: android
Player: termux-open
Media: /tmp/mcv-samples/empty
Cache: /tmp/mcv-samples/cache-empty
Queue: /tmp/mcv-samples/q-empty.txt
Limits (max height in pixels, 0 means refused):
  h264=2160 hevc=2160 vp9=2160 vp8=2160 av1=2160 mpeg4=1080 mpeg2=1080
  max bitrate: 0 kbps (0 means no cap)
  10-bit allowed: 1

DEVICE=pixel
REASON=override (--device)
FALLBACK=convert
PLATFORM=android
PLAYER=termux-open
HOSTNAME=cursor
CPU=Intel(R) Xeon(R) Processor
PRODUCT=
ANDROID=1
MODEL=Pixel 6 Pro
PROFILE=Pixel phone under Termux, hardware decode up to 4K
MAX_KBPS=0
TENBIT=1
LIMITS=h264:2160,hevc:2160,vp9:2160,vp8:2160,av1:2160,mpeg4:1080,mpeg2:1080
MEDIA=/tmp/mcv-samples/empty
CACHE=/tmp/mcv-samples/cache-empty
QUEUE=/tmp/mcv-samples/q-empty.txt
FOLDER=all
TYPE=video
KIND=video
No video files under /tmp/mcv-samples/empty.
COUNT=0
SUMMARY play=0 cached=0 convert=0 queue=0 skip=0
```

### goliath

`--device goliath` is not a profile. This is the script's real reply:

```
MCV_DIR=/tmp/mcv-samples/empty MCV_CACHE=/tmp/mcv-samples/cache-empty MCV_QUEUE=/tmp/mcv-samples/q-empty.txt ./shuffle.sh --device goliath --dry-run
```

```
shuffle.sh: unknown device 'goliath'. Use one of: e5500 e6540 child pixel generic
```

The same machine, with only the hostname forced to `Goliath`. That signal selects the E6540 profile.

```
MCV_DETECT_HOSTNAME=Goliath MCV_DIR=/tmp/mcv-samples/empty MCV_CACHE=/tmp/mcv-samples/cache-empty MCV_QUEUE=/tmp/mcv-samples/q-empty.txt ./shuffle.sh --dry-run
```

```
Dry run. Nothing will be played, converted, or queued.

Machine
  hostname: Goliath
  cpu: Intel(R) Xeon(R) Processor
  product: unreadable
  android: 0

Chosen device: e6540
Why: hostname Goliath
Profile: Dell Latitude E6540 (hostname Goliath), 4th-gen Intel
Fallback: convert
Platform: linux
Player: mpv
Media: /tmp/mcv-samples/empty
Cache: /tmp/mcv-samples/cache-empty
Queue: /tmp/mcv-samples/q-empty.txt
Limits (max height in pixels, 0 means refused):
  h264=1080 hevc=1080 vp9=1080 vp8=1080 av1=480 mpeg4=1080 mpeg2=1080
  max bitrate: 20000 kbps (0 means no cap)
  10-bit allowed: 1

DEVICE=e6540
REASON=hostname Goliath
FALLBACK=convert
PLATFORM=linux
PLAYER=mpv
HOSTNAME=Goliath
CPU=Intel(R) Xeon(R) Processor
PRODUCT=
ANDROID=0
MODEL=
PROFILE=Dell Latitude E6540 (hostname Goliath), 4th-gen Intel
MAX_KBPS=20000
TENBIT=1
LIMITS=h264:1080,hevc:1080,vp9:1080,vp8:1080,av1:480,mpeg4:1080,mpeg2:1080
MEDIA=/tmp/mcv-samples/empty
CACHE=/tmp/mcv-samples/cache-empty
QUEUE=/tmp/mcv-samples/q-empty.txt
No folder or type given, so no files were listed.
```

### child

```
MCV_DIR=/tmp/mcv-samples/empty MCV_CACHE=/tmp/mcv-samples/cache-empty MCV_QUEUE=/tmp/mcv-samples/q-empty.txt ./shuffle.sh --device child --dry-run
```

```
Dry run. Nothing will be played, converted, or queued.

Machine
  hostname: cursor
  cpu: Intel(R) Xeon(R) Processor
  product: unreadable
  android: 0

Chosen device: child
Why: override (--device)
Profile: child, specs unknown, treated as a mid-range machine
Fallback: convert
Platform: linux
Player: mpv
Media: /tmp/mcv-samples/empty
Cache: /tmp/mcv-samples/cache-empty
Queue: /tmp/mcv-samples/q-empty.txt
Limits (max height in pixels, 0 means refused):
  h264=1440 hevc=1080 vp9=1080 vp8=1080 av1=720 mpeg4=1080 mpeg2=1080
  max bitrate: 25000 kbps (0 means no cap)
  10-bit allowed: 1

DEVICE=child
REASON=override (--device)
FALLBACK=convert
PLATFORM=linux
PLAYER=mpv
HOSTNAME=cursor
CPU=Intel(R) Xeon(R) Processor
PRODUCT=
ANDROID=0
MODEL=
PROFILE=child, specs unknown, treated as a mid-range machine
MAX_KBPS=25000
TENBIT=1
LIMITS=h264:1440,hevc:1080,vp9:1080,vp8:1080,av1:720,mpeg4:1080,mpeg2:1080
MEDIA=/tmp/mcv-samples/empty
CACHE=/tmp/mcv-samples/cache-empty
QUEUE=/tmp/mcv-samples/q-empty.txt
No folder or type given, so no files were listed.
```

### generic

```
MCV_DIR=/tmp/mcv-samples/empty MCV_CACHE=/tmp/mcv-samples/cache-empty MCV_QUEUE=/tmp/mcv-samples/q-empty.txt ./shuffle.sh --device generic --dry-run
```

```
Dry run. Nothing will be played, converted, or queued.

Machine
  hostname: cursor
  cpu: Intel(R) Xeon(R) Processor
  product: unreadable
  android: 0

Chosen device: generic
Why: override (--device)
Profile: any other machine, conservative 1080p H.264
Fallback: convert
Platform: linux
Player: mpv
Media: /tmp/mcv-samples/empty
Cache: /tmp/mcv-samples/cache-empty
Queue: /tmp/mcv-samples/q-empty.txt
Limits (max height in pixels, 0 means refused):
  h264=1080 hevc=0 vp9=720 vp8=1080 av1=0 mpeg4=1080 mpeg2=1080
  max bitrate: 12000 kbps (0 means no cap)
  10-bit allowed: 1

DEVICE=generic
REASON=override (--device)
FALLBACK=convert
PLATFORM=linux
PLAYER=mpv
HOSTNAME=cursor
CPU=Intel(R) Xeon(R) Processor
PRODUCT=
ANDROID=0
MODEL=
PROFILE=any other machine, conservative 1080p H.264
MAX_KBPS=12000
TENBIT=1
LIMITS=h264:1080,hevc:0,vp9:720,vp8:1080,av1:0,mpeg4:1080,mpeg2:1080
MEDIA=/tmp/mcv-samples/empty
CACHE=/tmp/mcv-samples/cache-empty
QUEUE=/tmp/mcv-samples/q-empty.txt
No folder or type given, so no files were listed.
```

## 2. Probe verdicts

Both clips are 320x240 H.264, two frames or 0.4 seconds. `--device e5500`, dry run, so nothing was converted.

The small clip fits. The verdict has the codec and the size. This path does not print the measured bitrate.

```
MCV_DIR=/tmp/mcv-samples/one-small MCV_CACHE=/tmp/mcv-samples/cache-probe-fit MCV_QUEUE=/tmp/mcv-samples/q-probe-fit.txt ./shuffle.sh --device e5500 --dry-run all mp4
```

```
Dry run. Nothing will be played, converted, or queued.

Machine
  hostname: cursor
  cpu: Intel(R) Xeon(R) Processor
  product: unreadable
  android: 0

Chosen device: e5500
Why: override (--device)
Profile: Dell Latitude E5500, Core 2 era, no modern hardware decode
Fallback: convert
Platform: linux
Player: mpv
Media: /tmp/mcv-samples/one-small
Cache: /tmp/mcv-samples/cache-probe-fit
Queue: /tmp/mcv-samples/q-probe-fit.txt
Limits (max height in pixels, 0 means refused):
  h264=720 hevc=0 vp9=0 vp8=480 av1=0 mpeg4=720 mpeg2=720
  max bitrate: 8000 kbps (0 means no cap)
  10-bit allowed: 0

DEVICE=e5500
REASON=override (--device)
FALLBACK=convert
PLATFORM=linux
PLAYER=mpv
HOSTNAME=cursor
CPU=Intel(R) Xeon(R) Processor
PRODUCT=
ANDROID=0
MODEL=
PROFILE=Dell Latitude E5500, Core 2 era, no modern hardware decode
MAX_KBPS=8000
TENBIT=0
LIMITS=h264:720,hevc:0,vp9:0,vp8:480,av1:0,mpeg4:720,mpeg2:720
MEDIA=/tmp/mcv-samples/one-small
CACHE=/tmp/mcv-samples/cache-probe-fit
QUEUE=/tmp/mcv-samples/q-probe-fit.txt
FOLDER=all
TYPE=mp4
KIND=video
COUNT=1
PLAN	play	band/small.h264.mp4	h264 320x240 fits e5500
SUMMARY play=1 cached=0 convert=0 queue=0 skip=0
```

The noisy clip is over the E5500 bitrate cap (8000 kbps). Codec, size, bitrate, and the verdict are all on the `PLAN` line.

```
MCV_DIR=/tmp/mcv-samples/one-rate MCV_CACHE=/tmp/mcv-samples/cache-probe-rate MCV_QUEUE=/tmp/mcv-samples/q-probe-rate.txt ./shuffle.sh --device e5500 --dry-run all mp4
```

```
Dry run. Nothing will be played, converted, or queued.

Machine
  hostname: cursor
  cpu: Intel(R) Xeon(R) Processor
  product: unreadable
  android: 0

Chosen device: e5500
Why: override (--device)
Profile: Dell Latitude E5500, Core 2 era, no modern hardware decode
Fallback: convert
Platform: linux
Player: mpv
Media: /tmp/mcv-samples/one-rate
Cache: /tmp/mcv-samples/cache-probe-rate
Queue: /tmp/mcv-samples/q-probe-rate.txt
Limits (max height in pixels, 0 means refused):
  h264=720 hevc=0 vp9=0 vp8=480 av1=0 mpeg4=720 mpeg2=720
  max bitrate: 8000 kbps (0 means no cap)
  10-bit allowed: 0

DEVICE=e5500
REASON=override (--device)
FALLBACK=convert
PLATFORM=linux
PLAYER=mpv
HOSTNAME=cursor
CPU=Intel(R) Xeon(R) Processor
PRODUCT=
ANDROID=0
MODEL=
PROFILE=Dell Latitude E5500, Core 2 era, no modern hardware decode
MAX_KBPS=8000
TENBIT=0
LIMITS=h264:720,hevc:0,vp9:0,vp8:480,av1:0,mpeg4:720,mpeg2:720
MEDIA=/tmp/mcv-samples/one-rate
CACHE=/tmp/mcv-samples/cache-probe-rate
QUEUE=/tmp/mcv-samples/q-probe-rate.txt
FOLDER=all
TYPE=mp4
KIND=video
COUNT=1
PLAN	convert	band/highrate.h264.mp4	H.264 320x240 is 22192 kbps, above the 8000 kbps limit on e5500
SUMMARY play=0 cached=0 convert=1 queue=0 skip=0
```

## 3. Conversion progress

Real `shuffle.sh` run, default policy `convert`, `--device e5500`. The source is two frames of 1920x1080 H.264 (`band/hd.h264.mp4`). `mpv` is not installed here, and it was not stubbed. The run exits 1 after the copy is saved.

```
MCV_DIR=/tmp/mcv-samples/convert MCV_CACHE=/tmp/mcv-samples/cache-convert MCV_QUEUE=/tmp/mcv-samples/q-convert.txt ./shuffle.sh --device e5500 all mp4
```

```
Device e5500 (override (--device)).
Profile: Dell Latitude E5500, Core 2 era, no modern hardware decode
Fallback: convert. Player: mpv.
Shuffled 1 file(s) from /tmp/mcv-samples/convert.
Converting band/hd.h264.mp4
Making an H.264 copy up to 1280x720. This can take several minutes. ffmpeg progress follows.
Input #0, mov,mp4,m4a,3gp,3g2,mj2, from '/tmp/mcv-samples/convert/band/hd.h264.mp4':
  Metadata:
    major_brand     : isom
    minor_version   : 512
    compatible_brands: isomiso2avc1mp41
    encoder         : Lavf60.16.100
  Duration: 00:00:00.20, start: 0.000000, bitrate: 1319 kb/s
  Stream #0:0[0x1](und): Video: h264 (Constrained Baseline) (avc1 / 0x31637661), yuv420p(progressive), 1920x1080 [SAR 1:1 DAR 16:9], 1285 kb/s, 10 fps, 10 tbr, 10240 tbn (default)
    Metadata:
      handler_name    : VideoHandler
      vendor_id       : [0][0][0][0]
      encoder         : Lavc60.31.102 libx264
Stream mapping:
  Stream #0:0 -> #0:0 (h264 (native) -> h264 (libx264))
[libx264 @ 0x5635c2722880] using SAR=1/1
[libx264 @ 0x5635c2722880] using cpu capabilities: MMX2 SSE2Fast SSSE3 SSE4.2 AVX FMA3 BMI2 AVX2 AVX512
[libx264 @ 0x5635c2722880] profile Constrained Baseline, level 3.1, 4:2:0, 8-bit
[libx264 @ 0x5635c2722880] 264 - core 164 r3108 31e19f9 - H.264/MPEG-4 AVC codec - Copyleft 2003-2023 - http://www.videolan.org/x264.html - options: cabac=0 ref=1 deblock=0:0:0 analyse=0:0 me=dia subme=0 psy=1 psy_rd=1.00:0.00 mixed_ref=0 me_range=16 chroma_me=1 trellis=0 8x8dct=0 cqm=0 deadzone=21,11 fast_pskip=1 chroma_qp_offset=0 threads=6 lookahead_threads=1 sliced_threads=0 nr=0 decimate=1 interlaced=0 bluray_compat=0 constrained_intra=0 bframes=0 weightp=0 keyint=250 keyint_min=25 scenecut=0 intra_refresh=0 rc=crf mbtree=0 crf=28.0 qcomp=0.60 qpmin=0 qpmax=69 qpstep=4 ip_ratio=1.40 aq=0
Output #0, mp4, to '/tmp/mcv-samples/cache-convert/part.oKf31B.mp4':
  Metadata:
    major_brand     : isom
    minor_version   : 512
    compatible_brands: isomiso2avc1mp41
    encoder         : Lavf60.16.100
  Stream #0:0(und): Video: h264 (avc1 / 0x31637661), yuv420p(tv, progressive), 1280x720 [SAR 1:1 DAR 16:9], q=2-31, 30 fps, 15360 tbn (default)
    Metadata:
      handler_name    : VideoHandler
      vendor_id       : [0][0][0][0]
      encoder         : Lavc60.31.102 libx264
    Side data:
      cpb: bitrate max/min/avg: 0/0/0 buffer size: 0 vbv_delay: N/A
frame=    0 fps=0.0 q=0.0 size=       0kB time=N/A bitrate=N/A dup=4 drop=0 speed=N/A    [mp4 @ 0x5635c279fc00] Starting second pass: moving the moov atom to the beginning of the file
[out#0/mp4 @ 0x5635c2721400] video:21kB audio:0kB subtitle:0kB other streams:0kB global headers:0kB muxing overhead: 3.986530%
frame=    6 fps=0.0 q=-1.0 Lsize=      22kB time=00:00:00.16 bitrate=1096.8kbits/s dup=4 drop=0 speed=4.57x    
[libx264 @ 0x5635c2722880] frame I:1     Avg QP:25.00  size: 13668
[libx264 @ 0x5635c2722880] frame P:5     Avg QP:21.80  size:  1541
[libx264 @ 0x5635c2722880] mb I  I16..4: 100.0%  0.0%  0.0%
[libx264 @ 0x5635c2722880] mb P  I16..4:  4.3%  0.0%  0.0%  P16..4:  5.1%  0.0%  0.0%  0.0%  0.0%    skip:90.6%
[libx264 @ 0x5635c2722880] coded y,uvDC,uvAC intra: 5.4% 13.0% 7.6% inter: 0.8% 3.8% 1.4%
[libx264 @ 0x5635c2722880] i16 v,h,dc,p: 90%  6%  2%  2%
[libx264 @ 0x5635c2722880] i8c dc,h,v,p: 53%  8% 36%  3%
[libx264 @ 0x5635c2722880] kb/s:855.00
Saved a lighter copy for next time.
SUMMARY play=0 cached=0 convert=1 queue=0 skip=0
mpv is missing, so nothing can be played.
Install the missing player and ffmpeg tools, then run this again.
On Debian, Ubuntu, or Linux Mint:
  sudo apt install mpv ffmpeg
The ffmpeg package includes ffprobe.
```

## 4. Pixel video handoff

Simulated Termux, as in section 1. `termux-open` is a stub. The stub's only line is `termux-open stub received:`. The file is the same 320x240 H.264 clip, which the pixel profile plays directly, so there is no conversion. One file, so the script does not ask for Enter.

```
MCV_DETECT_ANDROID=1 MCV_DETECT_MODEL='Pixel 6 Pro' MCV_TERMUX_OPEN=/tmp/mcv-samples/bins/termux-open MCV_DIR=/tmp/mcv-samples/handoff MCV_CACHE=/tmp/mcv-samples/cache-handoff MCV_QUEUE=/tmp/mcv-samples/q-handoff.txt ./shuffle.sh --device pixel all mp4
```

```
Device pixel (override (--device)).
Profile: Pixel phone under Termux, hardware decode up to 4K
Fallback: convert. Player: termux-open.
Shuffled 1 file(s) from /tmp/mcv-samples/handoff.
SUMMARY play=1 cached=0 convert=0 queue=0 skip=0
Opening 1 of 1 in an Android player: small.h264.mp4
termux-open stub received: /tmp/mcv-samples/handoff/band/small.h264.mp4
```

## 5. profiles.conf

The whole file, copied verbatim.

```
# Device profiles for shuffle.sh
#
# One machine per line. Edit the numbers; leave the id at the start of the line.
# A height of 0 means that codec is refused. Any other height is the tallest
# picture, in pixels, that machine should play directly.
# Bitrate is kilobits per second. 0 means no bitrate cap.
# 10-bit is yes or no (10-bit and 12-bit picture are refused when this is no).
#
# Columns, separated by a vertical bar:
#   id | description | max kbps | 10-bit | h264 | hevc | vp9 | vp8 | av1 | mpeg4 | mpeg2
#
# The detector knows these ids: e5500, e6540, child, pixel, generic.
# You can add another id and choose it with --device or MCV_DEVICE.
# Do not put a vertical bar in the description.

e5500 | Dell Latitude E5500, Core 2 era, no modern hardware decode | 8000 | no | 720 | 0 | 0 | 480 | 0 | 720 | 720
e6540 | Dell Latitude E6540 (hostname Goliath), 4th-gen Intel | 20000 | yes | 1080 | 1080 | 1080 | 1080 | 480 | 1080 | 1080
child | child, specs unknown, treated as a mid-range machine | 25000 | yes | 1440 | 1080 | 1080 | 1080 | 720 | 1080 | 1080
pixel | Pixel phone under Termux, hardware decode up to 4K | 0 | yes | 2160 | 2160 | 2160 | 2160 | 2160 | 1080 | 1080
generic | any other machine, conservative 1080p H.264 | 12000 | yes | 1080 | 0 | 720 | 1080 | 0 | 1080 | 1080
```

## 6. Full run: short 4K VP9 webm on the E5500

Default fallback is `convert`. The file is two frames, 3840x2160, VP9, about a quarter of a second (`band/tiny-4k.vp9.webm`). The script scales it to 1280x720 H.264. `mpv` is not installed and was not stubbed, so playback stops with the install hint. Exit status 1.

```
MCV_DIR=/tmp/mcv-samples/only4k MCV_CACHE=/tmp/mcv-samples/cache-4k MCV_QUEUE=/tmp/mcv-samples/q-4k.txt ./shuffle.sh --device e5500 all webm
```

```
Device e5500 (override (--device)).
Profile: Dell Latitude E5500, Core 2 era, no modern hardware decode
Fallback: convert. Player: mpv.
Shuffled 1 file(s) from /tmp/mcv-samples/only4k.
Converting band/tiny-4k.vp9.webm
Making an H.264 copy up to 1280x720. This can take several minutes. ffmpeg progress follows.
Input #0, matroska,webm, from '/tmp/mcv-samples/only4k/band/tiny-4k.vp9.webm':
  Metadata:
    ENCODER         : Lavf60.16.100
  Duration: 00:00:00.25, start: 0.000000, bitrate: 592 kb/s
  Stream #0:0: Video: vp9 (Profile 0), yuv420p(tv, progressive), 3840x2160, SAR 1:1 DAR 16:9, 8 fps, 8 tbr, 1k tbn
    Metadata:
      ENCODER         : Lavc60.31.102 libvpx-vp9
      DURATION        : 00:00:00.250000000
Stream mapping:
  Stream #0:0 -> #0:0 (vp9 (native) -> h264 (libx264))
[libx264 @ 0x564d19828a80] using SAR=1/1
[libx264 @ 0x564d19828a80] using cpu capabilities: MMX2 SSE2Fast SSSE3 SSE4.2 AVX FMA3 BMI2 AVX2 AVX512
[libx264 @ 0x564d19828a80] profile Constrained Baseline, level 3.1, 4:2:0, 8-bit
[libx264 @ 0x564d19828a80] 264 - core 164 r3108 31e19f9 - H.264/MPEG-4 AVC codec - Copyleft 2003-2023 - http://www.videolan.org/x264.html - options: cabac=0 ref=1 deblock=0:0:0 analyse=0:0 me=dia subme=0 psy=1 psy_rd=1.00:0.00 mixed_ref=0 me_range=16 chroma_me=1 trellis=0 8x8dct=0 cqm=0 deadzone=21,11 fast_pskip=1 chroma_qp_offset=0 threads=6 lookahead_threads=1 sliced_threads=0 nr=0 decimate=1 interlaced=0 bluray_compat=0 constrained_intra=0 bframes=0 weightp=0 keyint=250 keyint_min=25 scenecut=0 intra_refresh=0 rc=crf mbtree=0 crf=28.0 qcomp=0.60 qpmin=0 qpmax=69 qpstep=4 ip_ratio=1.40 aq=0
Output #0, mp4, to '/tmp/mcv-samples/cache-4k/part.9m4Fnt.mp4':
  Metadata:
    encoder         : Lavf60.16.100
  Stream #0:0: Video: h264 (avc1 / 0x31637661), yuv420p(tv, progressive), 1280x720 [SAR 1:1 DAR 16:9], q=2-31, 30 fps, 15360 tbn
    Metadata:
      DURATION        : 00:00:00.250000000
      encoder         : Lavc60.31.102 libx264
    Side data:
      cpb: bitrate max/min/avg: 0/0/0 buffer size: 0 vbv_delay: N/A
frame=    0 fps=0.0 q=20.0 size=       0kB time=00:00:00.00 bitrate=N/A dup=6 drop=0 speed=   0x    [mp4 @ 0x564d19828180] Starting second pass: moving the moov atom to the beginning of the file
[out#0/mp4 @ 0x564d1981e500] video:34kB audio:0kB subtitle:0kB other streams:0kB global headers:0kB muxing overhead: 2.509510%
frame=    8 fps=0.0 q=-1.0 Lsize=      35kB time=00:00:00.23 bitrate=1238.1kbits/s dup=6 drop=0 speed=3.64x    
[libx264 @ 0x564d19828a80] frame I:1     Avg QP:25.00  size: 16711
[libx264 @ 0x564d19828a80] frame P:7     Avg QP:21.14  size:  2559
[libx264 @ 0x564d19828a80] mb I  I16..4: 100.0%  0.0%  0.0%
[libx264 @ 0x564d19828a80] mb P  I16..4:  6.4%  0.0%  0.0%  P16..4:  6.6%  0.0%  0.0%  0.0%  0.0%    skip:86.9%
[libx264 @ 0x564d19828a80] coded y,uvDC,uvAC intra: 12.3% 29.0% 19.6% inter: 1.5% 5.0% 2.0%
[libx264 @ 0x564d19828a80] i16 v,h,dc,p: 89%  6%  2%  2%
[libx264 @ 0x564d19828a80] i8c dc,h,v,p: 50%  7% 40%  4%
[libx264 @ 0x564d19828a80] kb/s:1038.81
Saved a lighter copy for next time.
SUMMARY play=0 cached=0 convert=1 queue=0 skip=0
mpv is missing, so nothing can be played.
Install the missing player and ffmpeg tools, then run this again.
On Debian, Ubuntu, or Linux Mint:
  sudo apt install mpv ffmpeg
The ffmpeg package includes ffprobe.
```

## 7. Full run: flac on the pixel profile

One 0.3 second flac (`band/tone.flac`). Audio does not go through `termux-open`, so the player is `mpv` even with `--device pixel`. `mpv` is not installed and was not stubbed. Exit status 1. Termux was not simulated for this run. Only the profile was forced.

```
MCV_DIR=/tmp/mcv-samples/flac MCV_CACHE=/tmp/mcv-samples/cache-flac MCV_QUEUE=/tmp/mcv-samples/q-flac.txt ./shuffle.sh --device pixel all flac
```

```
Device pixel (override (--device)).
Profile: Pixel phone under Termux, hardware decode up to 4K
Fallback: convert. Player: mpv.
Shuffled 1 file(s) from /tmp/mcv-samples/flac.
SUMMARY play=1 cached=0 convert=0 queue=0 skip=0
mpv is missing, so nothing can be played.
Install the missing player and ffmpeg tools, then run this again.
On Debian, Ubuntu, or Linux Mint:
  sudo apt install mpv ffmpeg
The ffmpeg package includes ffprobe.
```
