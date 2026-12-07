#!/usr/bin/env bash
# install.sh — put shuffle.sh on this machine and show how to update it later.
set -euo pipefail

REPO_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
MODE="link"
DO_PULL=0
DO_DEPS=0
TARGET=${MCV_DIR:-$HOME/mcv}

usage() {
  cat <<'EOF'
Usage: ./install.sh [--copy | --link] [--dir PATH] [--update] [--deps]

Puts shuffle.sh and profiles.conf into the media folder (default ~/mcv).
The default is a symlink, so a later git pull updates the script you run.
--copy writes real files instead. Use that when you carry the repo on a USB
stick, and run it again after you update the repo.

  --link, --symlink   point ~/mcv/shuffle.sh at this repo (default)
  --copy              copy the files into the media folder
  --dir PATH          media folder to install into (default ~/mcv, or MCV_DIR)
  --update            git pull --ff-only in this repo, then install
  --deps              install mpv and ffmpeg (apt, or pkg on Termux)
  --help              show this help

First time on a machine:
  git clone <repo-url> ~/mcv-shuffle
  cd ~/mcv-shuffle
  ./install.sh

Later, if you used the default symlink:
  cd ~/mcv-shuffle
  git pull

If you used --copy, pull and then run ./install.sh --copy again.
EOF
}

is_android() {
  local os
  os=$(uname -o 2>/dev/null || true)
  if [[ $os == *[Aa]ndroid* || -n ${TERMUX_VERSION:-} ]]; then
    return 0
  fi
  if [[ ${PREFIX:-} == *com.termux* ]]; then
    return 0
  fi
  return 1
}

while [[ $# -gt 0 ]]; do
  case $1 in
    -h|--help)
      usage
      exit 0
      ;;
    --copy)
      MODE="copy"
      shift
      ;;
    --link|--symlink)
      MODE="link"
      shift
      ;;
    --update)
      DO_PULL=1
      shift
      ;;
    --deps)
      DO_DEPS=1
      shift
      ;;
    --dir)
      if [[ $# -lt 2 ]]; then
        echo "install.sh: --dir needs a folder path" >&2
        exit 2
      fi
      TARGET=$2
      shift 2
      ;;
    *)
      echo "install.sh: unknown option '$1'. Try --help." >&2
      exit 2
      ;;
  esac
done

if (( DO_PULL )); then
  if [[ -d $REPO_DIR/.git ]]; then
    echo "Pulling the latest commit in $REPO_DIR"
    if ! GIT_TERMINAL_PROMPT=0 git -C "$REPO_DIR" pull --ff-only; then
      echo "git pull did not finish. Keeping the files already on this machine."
    fi
  else
    echo "This copy has no git history, so there is nothing to pull."
  fi
fi

install_file() {
  local name=$1
  local src=$REPO_DIR/$name
  local dest=$TARGET/$name
  if [[ ! -f $src ]]; then
    echo "install.sh: missing $src" >&2
    exit 1
  fi
  mkdir -p -- "$TARGET"
  if [[ -e $dest && $src -ef $dest ]]; then
    echo "Already in place: $dest"
    return 0
  fi
  if [[ $MODE == link ]]; then
    ln -sfn -- "$src" "$dest"
    echo "Linked $dest -> $src"
  else
    cp -f -- "$src" "$dest"
    echo "Copied $src to $dest"
  fi
  if [[ $name == *.sh ]]; then
    chmod +x -- "$src"
    chmod +x -- "$dest"
  fi
}

install_file shuffle.sh
install_file profiles.conf

if (( DO_DEPS )); then
  if is_android; then
    pkg install -y mpv ffmpeg termux-api
  elif [[ -r /etc/debian_version ]] || command -v apt-get >/dev/null 2>&1; then
    sudo apt-get update
    sudo apt-get install -y mpv ffmpeg
  else
    echo "install.sh: install mpv and ffmpeg with your package manager, then run this again." >&2
    exit 1
  fi
fi

echo
echo "Media folder: $TARGET"
if [[ $MODE == link ]]; then
  echo "shuffle.sh in the media folder is a link, so git pull updates it."
else
  echo "This was a copy. After git pull, run ./install.sh --copy again so $TARGET gets the new files."
fi
echo
echo "Play from the media folder:"
echo "  cd $TARGET"
echo "  ./shuffle.sh all music"
echo
echo "Update later:"
echo "  cd $REPO_DIR"
echo "  git pull"
echo
echo "On the phone, audio plays in Termux mpv. Video is handed to an Android player"
echo "with termux-open (install the Termux:API app, then pkg install termux-api)."
echo "The machine called child is offline right now. Copy this folder over when it"
echo "is back, then run ./install.sh --copy there."
