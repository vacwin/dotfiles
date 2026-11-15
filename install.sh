#!/usr/bin/env bash
set -eu

DOTFILES="$(cd "$(dirname "$0")" && pwd)"
OS="$(uname -s)"

# link func (rm + ln -s: BSD ln has no -n, so this works on macOS too)
link() { # link <src relative to repo or absolute> <destination>
  local src="$1" dst="$2"
  [[ "$src" == /* ]] || src="$DOTFILES/$src"
  mkdir -p "$(dirname "$dst")"
  if [[ -L "$dst" ]]; then
    # replace in place: no window where the path is missing (Hyprland watches
    # its config and can flash a config-error overlay on unlink+relink)
    ln -sfn "$src" "$dst" 2>/dev/null || {
      rm -rf "$dst"
      ln -s "$src" "$dst"
    }
  else
    rm -rf "$dst"
    ln -s "$src" "$dst"
  fi
  echo "linked $dst"
}

# zsh
link zsh "$HOME/.config/zsh"
link zsh/.zshenv "$HOME/.zshenv"

# git
[[ -L "$HOME/.gitconfig" || -e "$HOME/.gitconfig" ]] && rm -f "$HOME/.gitconfig"
link git "$HOME/.config/git"

# ghostty
[[ -L "$HOME/.config/ghostty" ]] && rm "$HOME/.config/ghostty"
mkdir -p "$HOME/.config/ghostty"
link ghostty/config "$HOME/.config/ghostty/config"
link ghostty/config.d "$HOME/.config/ghostty/config.d"
link ghostty/themes "$HOME/.config/ghostty/themes"
link ghostty/shaders "$HOME/.config/ghostty/shaders"
SHADERS_DIR="$DOTFILES/ghostty/shaders"
if [[ ! -d "$SHADERS_DIR" ]]; then
  git clone https://github.com/sahaj-b/ghostty-cursor-shaders "$SHADERS_DIR"
else
  git -C "$SHADERS_DIR" pull --ff-only
fi

# editor
link nvim "$HOME/.config/nvim"

# opencode: CLI settings + generated mono theme
mkdir -p "$HOME/.config/opencode"
link opencode/cli.json "$HOME/.config/opencode/cli.json"
link opencode/themes "$HOME/.config/opencode/themes"

# tmux
[[ -L "$HOME/.tmux.conf" ]] && rm "$HOME/.tmux.conf"
link tmux/tmux.conf "$HOME/.config/tmux/tmux.conf"
link tmux/themes "$HOME/.config/tmux/themes"
link tmux/network.sh "$HOME/.config/tmux/network.sh"
if [[ ! -d "$HOME/.config/tmux/plugins/tpm" ]]; then
  git clone https://github.com/tmux-plugins/tpm "$HOME/.config/tmux/plugins/tpm"
fi

# scripts (the rest are called by path from hypr/waybar configs)
for s in theme copy paste ansible_decrypt cava-waybar sysmon-waybar convert-audio weather-waybar playerctl-waybar waybar-focus-ws; do
  link "scripts/$s" "$HOME/.local/bin/$s"
  chmod +x "$DOTFILES/scripts/$s"
done

# OS-specific
if [[ "$OS" == "Linux" ]]; then
  link tofi "$HOME/.config/tofi"
  mkdir -p "$HOME/.config/hypr"
  rm -f "$HOME/.config/hypr/hyprland.conf"
  link hypr/hyprland.lua "$HOME/.config/hypr/hyprland.lua"
  link hypr/lua "$HOME/.config/hypr/lua"
  link hypr/conf.d "$HOME/.config/hypr/conf.d"
  link hyprlock/hyprlock.conf "$HOME/.config/hypr/hyprlock.conf"
  link hypr/hypridle.conf "$HOME/.config/hypr/hypridle.conf"
  link hypr/hyprsunset.conf "$HOME/.config/hypr/hyprsunset.conf"
  link waybar "$HOME/.config/waybar"
  link swaync "$HOME/.config/swaync"
  link cava "$HOME/.config/cava"

  # ly display manager: /etc/ly/config.ini is a symlink into the repo, so it
  # always follows the active theme (created by `theme sync` above)
  if [[ -d /etc/ly ]]; then
    if [[ -e /etc/ly/config.ini && ! -L /etc/ly/config.ini ]]; then
      sudo mv /etc/ly/config.ini /etc/ly/config.ini.bak
      echo "backed up /etc/ly/config.ini -> config.ini.bak"
    fi
    sudo rm -f /etc/ly/config.ini
    sudo ln -s "$DOTFILES/ly/config.ini" /etc/ly/config.ini
    echo "linked /etc/ly/config.ini"
  fi

  if command -v gsettings >/dev/null; then
    gsettings set org.gnome.desktop.interface gtk-enable-primary-paste true
    echo "enabled middle-click paste"
  fi

  # create active palette symlinks for the current color-scheme
  "$DOTFILES/scripts/theme" sync

  # relinking ~/.config/hypr while Hyprland runs can leave a stale config-error
  # overlay behind; reload once everything is in place
  if command -v hyprctl >/dev/null 2>&1; then
    hyprctl reload >/dev/null 2>&1 || true
  fi

  # cursor theme
  if [[ ! -d "$HOME/.local/share/icons/Banana" ]]; then
    mkdir -p "$HOME/.local/share/icons"
    curl -fsSL https://github.com/ful1e5/banana-cursor/releases/download/v2.0.0/Banana.tar.xz |
      tar -xJ -C "$HOME/.local/share/icons/" && echo "installed Banana cursor"
  fi
  if command -v gsettings >/dev/null; then
    gsettings set org.gnome.desktop.interface cursor-theme 'Banana'
    gsettings set org.gnome.desktop.interface cursor-size 32
  fi
fi
