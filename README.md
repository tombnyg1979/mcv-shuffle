# mcv-shuffle

Shuffle script for Tomas's music and videos. Files live in `~/mcv`, one folder per group or artist. The script picks a random order and plays it with mpv. Before a video starts, it checks whether this machine can actually play it. A file that is too heavy is converted to a lighter H.264 copy, saved for later, or skipped.

## Play something

From `~/mcv`:

```
./shuffle.sh all music
```

Every audio file, random order, mpv with no picture.

```
./shuffle.sh all video
```

Every video, random order, in a normal mpv window.

```
./shuffle.sh <folder> webm
```

`<folder>` is the name of one group or artist folder, such as `pallbearer`. `all` is a keyword that means every folder.

```
./shuffle.sh pallbearer flac
```

`q` in mpv quits the whole mix. Next, previous, and pause are the normal mpv keys, because the mix is one playlist.

### Types

| Type | What it plays |
| --- | --- |
| music | flac, mp3, ogg, opus, m4a, aac, wav, aiff, wma, ape |
| flac | flac only |
| mp3 | mp3 only |
| video | webm, mp4, m4v, mkv, avi, mov, mpg, mpeg, wmv, ts, m2ts, ogv |
| webm | webm only |
| mp4 | mp4 and m4v |

Capital letters in the extension are fine. `Music.FLAC` counts as flac.

Audio modes do not look at video codecs or resolution. They go straight to mpv.

The media folder is `~/mcv` when that directory exists. Otherwise it is the folder the script itself lives in. For a library somewhere else:

```
export MCV_DIR=$HOME/music
```

## Which machine this is

On startup the script reads:

- the hostname
- the CPU model from `/proc/cpuinfo`
- the DMI product name from `/sys/class/dmi/id/product_name` (a Latitude reports `Latitude E5500` or `Latitude E6540`)
- Android/Termux: `uname -o` says Android, or Termux's environment is set, and then `getprop ro.product.model` (for example `Pixel 6 Pro`)

The first match wins:

1. `--device` or `MCV_DEVICE`, when you set one
2. Termux/Android. A model name containing Pixel uses the pixel profile. Any other phone uses the generic profile, and video still opens in an Android player
3. DMI product name `Latitude E5500` or `Latitude E6540`
4. Hostname `goliath` (the E6540) or `child`
5. A DMI name that contains Latitude, plus a Core 2 CPU (same limits as the E5500) or a 4th-gen Intel CPU (same limits as the E6540)
6. Anything else uses the generic profile

See the guess, and what it would do with each file, without playing:

```
./shuffle.sh --dry-run
```

```
./shuffle.sh --dry-run all video
```

Force a profile while you are sitting at a different machine:

```
./shuffle.sh --device e5500 --dry-run all video
```

```
export MCV_DEVICE=e5500
```

## Profile table

The numbers live in `profiles.conf`, one machine per line, so you can change them without reading the script. A height of `0` means that codec is refused. Any other number is the tallest picture, in pixels, that machine will play as it is. Bitrate is kilobits per second. A bitrate of `0` means there is no cap.

| Id | How it is recognized | Plays directly |
| --- | --- | --- |
| e5500 | DMI says Latitude E5500, or a Latitude with a Core 2 CPU | H.264, MPEG-4, and MPEG-2 up to 720p. VP8 up to 480p. HEVC, VP9, and AV1 are refused. 10-bit and 12-bit are refused. Bitrate cap 8000 kbps. |
| e6540 | DMI says Latitude E6540, hostname goliath, or a Latitude with a 4th-gen Intel CPU | H.264, HEVC, VP9, VP8, MPEG-4, and MPEG-2 up to 1080p. AV1 up to 480p. Bitrate cap 20000 kbps. |
| child | hostname child | H.264 up to 1440p. HEVC, VP9, VP8, MPEG-4, and MPEG-2 up to 1080p. AV1 up to 720p. Specs are unknown, so this is a mid-range guess. |
| pixel | Termux, and the model name contains Pixel | H.264, HEVC, VP9, VP8, and AV1 up to 4K (2160p). MPEG-4 and MPEG-2 up to 1080p. |
| generic | anything else | H.264, VP8, MPEG-4, and MPEG-2 up to 1080p. VP9 up to 720p. HEVC and AV1 are refused. Bitrate cap 12000 kbps. |

Columns in `profiles.conf`:

```
id | description | max kbps | 10-bit | h264 | hevc | vp9 | vp8 | av1 | mpeg4 | mpeg2
```

## When a video is too heavy

ffprobe reads the codec, width, height, and bitrate. A file that fits is played. A lighter copy already in the cache is played again, whichever fallback you asked for. Otherwise one of these policies runs. The default is `convert`.

**convert.** ffmpeg makes an H.264 file that fits this profile, and the progress lines from ffmpeg stay on screen. A long video on the E5500 can take several minutes. The copy is saved, and the next run plays it straight away.

```
./shuffle.sh --fallback convert all video
```

**queue.** The path is appended to the queue file and playback moves on. Nothing is converted during the mix.

```
./shuffle.sh --fallback queue all video
```

Make the queued copies later, in one batch:

```
./shuffle.sh --convert-queue
```

**skip.** The file is left out. The next file that fits is played.

```
./shuffle.sh --fallback skip all video
```

Set the policy for every run:

```
export MCV_FALLBACK=skip
```

Cache folder (override with `MCV_CACHE`):

`~/.cache/mcv-shuffle/`

Queue file, one path per line (override with `MCV_QUEUE`):

`~/.cache/mcv-shuffle/convert-queue.txt`

Throw away converted files:

```
rm -rf ~/.cache/mcv-shuffle
```

## If a tool is missing

The script prints the install command for this machine and stops.

Debian, Ubuntu, or Linux Mint (the ffmpeg package includes ffprobe):

```
sudo apt install mpv ffmpeg
```

Termux:

```
pkg install mpv ffmpeg
```

```
pkg install termux-api
```

## The phone

Audio plays in Termux's mpv. Video in Termux has a window when Termux:X11 is running. Otherwise each video is handed to an Android player with `termux-open`. The script waits for Enter between videos so they do not all open at once. Type `q` and press Enter to stop.

Install the Termux:API app from F-Droid, then install `termux-api` with the command above. If you want mpv's own window under Termux:X11:

```
export MCV_ANDROID_VIDEO=mpv
```

## Setup on each machine

Clone once:

```
git clone <repo-url> ~/mcv-shuffle
```

```
cd ~/mcv-shuffle
```

```
./install.sh
```

`install.sh` creates `~/mcv` if you do not have it yet, and links `shuffle.sh` and `profiles.conf` into it. Put each group or artist in its own folder under `~/mcv`.

```
cd ~/mcv
```

```
./shuffle.sh all music
```

The link means a later pull updates the script you run from `~/mcv`:

```
cd ~/mcv-shuffle
```

```
git pull
```

Copy the files into `~/mcv` when a symlink is awkward (a USB stick, for example):

```
./install.sh --copy
```

After that kind of install, pull and copy again:

```
./install.sh --update --copy
```

Install mpv and ffmpeg from the helper:

```
./install.sh --deps
```

### The machine called child

`child` is offline right now. The profile is already in `profiles.conf`: hostname `child`, mid-range limits. When that computer is back, copy this folder onto it and run:

```
./install.sh --copy
```

Then edit the `child` line in `profiles.conf` if the hardware wants different limits.

## Other commands

Show the help:

```
./shuffle.sh --help
```

Check the decisions, including a simulated E5500:

```
./shuffle.sh --device e5500 --fallback skip --dry-run all video
```

Regenerate the tiny test clips and run the checks (needs ffmpeg and shellcheck):

```
bash tests/run-tests.sh
```

## One version per title

When a title exists in several resolutions, shuffle.sh plays only one of them.
Files are named `NNTitle<tag>.<ext>`, where the tag is the real picture height
(`4k`, `1080`, `720`, `480`, `360`), for example:

    03GetBack4k.webm
    03GetBack1080.mp4
    03GetBack720.mp4

An untagged legacy copy with the same base name (`03GetBack.mp4`) counts as the
same title. For each title the script probes every version and plays the tallest
one the device profile allows (codec height limit, bitrate, 10-bit), preferring
H.264 mp4 on a tie. If none fits, the shortest version goes to the fallback
policy (convert, queue, or skip). `webm` picks among webm files only, `mp4`
among mp4 and m4v only, `video` among everything. Files ending in `.partial.*`
or `.tmp` are ignored. `--all-versions` turns the picker off.
