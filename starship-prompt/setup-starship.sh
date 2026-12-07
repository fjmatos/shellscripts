#!/usr/bin/env bash
# setup-starship.sh
# Instala y configura Starship con un prompt estilo:
#
#   usuario in ~/directorio on  main via ⬢ v24.16.0
#   ➜
#
# Uso:
#   ./setup-starship.sh                # instala todo (fuente, starship, config, shell)
#   ./setup-starship.sh --no-font      # sin instalar la Nerd Font
#   ./setup-starship.sh --shell zsh    # fuerza el shell (bash|zsh|fish)
#   ./setup-starship.sh --uninstall    # quita la línea de init del rc del shell
#
# Variables opcionales:
#   NERD_FONT=JetBrainsMono   fuente a instalar (nombre del release de nerd-fonts)
#   STARSHIP_BIN_DIR=~/.local/bin   dónde instalar el binario

set -euo pipefail

NERD_FONT="${NERD_FONT:-JetBrainsMono}"
STARSHIP_BIN_DIR="${STARSHIP_BIN_DIR:-$HOME/.local/bin}"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
CONFIG_FILE="$CONFIG_DIR/starship.toml"
INSTALL_FONT=1
UNINSTALL=0
TARGET_SHELL="$(basename "${SHELL:-bash}")"

c_info()  { printf '\033[1;36m==>\033[0m %s\n' "$*"; }
c_ok()    { printf '\033[1;32m ✔\033[0m %s\n' "$*"; }
c_warn()  { printf '\033[1;33m !\033[0m %s\n' "$*"; }
c_err()   { printf '\033[1;31m ✘\033[0m %s\n' "$*" >&2; }

usage() { sed -n '2,18p' "$0" | sed 's/^# \{0,1\}//'; exit 0; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    --no-font)   INSTALL_FONT=0 ;;
    --shell)     TARGET_SHELL="${2:?falta el shell}"; shift ;;
    --uninstall) UNINSTALL=1 ;;
    -h|--help)   usage ;;
    *) c_err "Opción desconocida: $1"; usage ;;
  esac
  shift
done

need() { command -v "$1" >/dev/null 2>&1 || { c_err "Falta '$1'. Instálalo y vuelve a ejecutar."; exit 1; }; }
need curl

is_wsl() { grep -qiE 'microsoft|wsl' /proc/version 2>/dev/null; }

# --- rc del shell ------------------------------------------------------------
case "$TARGET_SHELL" in
  bash) RC_FILE="$HOME/.bashrc";                  INIT_LINE='eval "$(starship init bash)"' ;;
  zsh)  RC_FILE="${ZDOTDIR:-$HOME}/.zshrc";       INIT_LINE='eval "$(starship init zsh)"' ;;
  fish) RC_FILE="$CONFIG_DIR/fish/config.fish";   INIT_LINE='starship init fish | source' ;;
  *) c_err "Shell no soportado: $TARGET_SHELL (usa bash, zsh o fish)"; exit 1 ;;
esac
MARKER="# >>> starship prompt (setup-starship.sh) >>>"
MARKER_END="# <<< starship prompt <<<"

if [[ $UNINSTALL -eq 1 ]]; then
  if [[ -f "$RC_FILE" ]] && grep -qF "$MARKER" "$RC_FILE"; then
    sed -i "/$(printf '%s' "$MARKER" | sed 's/[^^]/[&]/g; s/\^/\\^/g')/,/$(printf '%s' "$MARKER_END" | sed 's/[^^]/[&]/g; s/\^/\\^/g')/d" "$RC_FILE"
    c_ok "Eliminado el bloque de Starship de $RC_FILE"
  else
    c_warn "No había bloque de Starship en $RC_FILE"
  fi
  c_info "El binario y $CONFIG_FILE se dejan en su sitio; bórralos a mano si quieres."
  exit 0
fi

# --- 1. Nerd Font --------------------------------------------------------------
install_font() {
  if is_wsl; then
    c_warn "Estás en WSL: la fuente se usa desde Windows, no desde Linux."
    c_warn "Instala '${NERD_FONT} Nerd Font' en Windows y selecciónala en el perfil de Windows Terminal:"
    c_warn "  https://github.com/ryanoasis/nerd-fonts/releases/latest/download/${NERD_FONT}.zip"
    return
  fi
  local font_dir="$HOME/.local/share/fonts/${NERD_FONT}NerdFont"
  if compgen -G "$font_dir/*.ttf" >/dev/null; then
    c_ok "La fuente ${NERD_FONT} Nerd Font ya está instalada"
    return
  fi
  need unzip
  c_info "Descargando ${NERD_FONT} Nerd Font..."
  local tmp; tmp="$(mktemp -d)"
  curl -fsSL -o "$tmp/font.zip" \
    "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/${NERD_FONT}.zip"
  mkdir -p "$font_dir"
  unzip -oq "$tmp/font.zip" '*.ttf' -d "$font_dir"
  rm -rf "$tmp"
  command -v fc-cache >/dev/null && fc-cache -f "$font_dir" >/dev/null
  c_ok "Fuente instalada en $font_dir"
  c_warn "Recuerda seleccionar '${NERD_FONT} Nerd Font' en la configuración de tu terminal."
}

# --- 2. Starship ---------------------------------------------------------------
install_starship() {
  if command -v starship >/dev/null 2>&1; then
    c_ok "Starship ya instalado ($(starship --version | head -1))"
    return
  fi
  c_info "Instalando Starship en $STARSHIP_BIN_DIR..."
  mkdir -p "$STARSHIP_BIN_DIR"
  curl -fsSL https://starship.rs/install.sh | sh -s -- --yes --bin-dir "$STARSHIP_BIN_DIR"
  case ":$PATH:" in
    *":$STARSHIP_BIN_DIR:"*) ;;
    *) c_warn "$STARSHIP_BIN_DIR no está en tu PATH; lo añado en $RC_FILE"; ADD_PATH=1 ;;
  esac
  c_ok "Starship instalado"
}

# --- 3. Configuración ----------------------------------------------------------
write_config() {
  mkdir -p "$CONFIG_DIR"
  if [[ -f "$CONFIG_FILE" ]]; then
    local backup
    backup="$CONFIG_FILE.bak.$(date +%Y%m%d%H%M%S)"
    cp "$CONFIG_FILE" "$backup"
    c_warn "Ya existía $CONFIG_FILE; copia de seguridad en $backup"
  fi
  cat > "$CONFIG_FILE" <<'TOML'
# Prompt estilo:  usuario in dir on  rama via ⬢ vX.Y.Z
#                 ➜
"$schema" = 'https://starship.rs/config-schema.json'

add_newline = true

format = """
$username\
$hostname\
$directory\
$git_branch\
$git_status\
$nodejs\
$python\
$golang\
$rust\
$kubernetes\
$cmd_duration\
$line_break\
$character"""

[username]
show_always = true
style_user = "bold yellow"
style_root = "bold red"
format = "[$user]($style) "

[hostname]
ssh_only = true
style = "bold yellow"
format = "at [$hostname]($style) "

[directory]
style = "bold cyan"
truncate_to_repo = true
truncation_length = 3
format = "in [$path]($style)[$read_only]($read_only_style) "

[git_branch]
symbol = " "
style = "bold purple"
format = "on [$symbol$branch]($style) "

[git_status]
style = "bold red"
format = "([$all_status$ahead_behind]($style) )"

[nodejs]
symbol = "⬢ "
style = "bold green"
format = "via [$symbol($version)]($style) "

[python]
symbol = " "
style = "bold yellow"
format = 'via [$symbol$pyenv_prefix($version )(\($virtualenv\) )]($style)'

[golang]
format = "via [$symbol($version)]($style) "

[rust]
format = "via [$symbol($version)]($style) "

[kubernetes]
disabled = true   # pon false para ver el contexto de kubectl
format = 'on [⎈ $context( \($namespace\))]($style) '

[cmd_duration]
min_time = 2000
format = "took [$duration]($style) "

[character]
success_symbol = "[➜](bold white)"
error_symbol = "[➜](bold red)"
vimcmd_symbol = "[←](bold green)"
TOML
  c_ok "Configuración escrita en $CONFIG_FILE"
}

# --- 4. Activar en el shell ----------------------------------------------------
enable_shell() {
  mkdir -p "$(dirname "$RC_FILE")"
  touch "$RC_FILE"
  if grep -qF "$MARKER" "$RC_FILE"; then
    c_ok "Starship ya estaba activado en $RC_FILE"
    return
  fi
  {
    echo ""
    echo "$MARKER"
    if [[ "${ADD_PATH:-0}" -eq 1 ]]; then
      if [[ "$TARGET_SHELL" == fish ]]; then
        echo "fish_add_path $STARSHIP_BIN_DIR"
      else
        echo "export PATH=\"$STARSHIP_BIN_DIR:\$PATH\""
      fi
    fi
    echo "$INIT_LINE"
    echo "$MARKER_END"
  } >> "$RC_FILE"
  c_ok "Activado en $RC_FILE"
}

c_info "Shell: $TARGET_SHELL  |  rc: $RC_FILE"
[[ $INSTALL_FONT -eq 1 ]] && install_font
install_starship
write_config
enable_shell

echo
c_ok "Listo. Abre una terminal nueva o ejecuta:  exec $TARGET_SHELL"
