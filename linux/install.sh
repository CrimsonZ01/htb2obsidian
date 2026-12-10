#!/usr/bin/env bash
# Instala htb2obsidian en Linux (Kali, Debian, Ubuntu...).
#   bash linux/install.sh
set -euo pipefail

src="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/htb2obsidian"
bin="${PREFIX:-$HOME/.local}/bin"
mkdir -p "$bin"

# Strip CR bytes in case the file was checked out with Windows line endings.
tr -d '\r' < "$src" > "$bin/htb2obsidian"
chmod +x "$bin/htb2obsidian"
echo "Instalado en $bin/htb2obsidian"

if ! command -v python3 >/dev/null 2>&1; then
    echo "Falta python3: sudo apt install python3"
fi
if ! command -v xclip >/dev/null 2>&1 && ! command -v wl-copy >/dev/null 2>&1; then
    echo "Falta xclip (X11) o wl-clipboard (Wayland): sudo apt install xclip wl-clipboard"
fi

case ":$PATH:" in
    *":$bin:"*) ;;
    *)
        echo "$bin no esta en el PATH. Anadelo (zsh; para bash usa ~/.bashrc):"
        echo "  echo 'export PATH=\"$bin:\$PATH\"' >> ~/.zshrc && source ~/.zshrc"
        ;;
esac
