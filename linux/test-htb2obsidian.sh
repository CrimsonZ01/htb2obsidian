#!/usr/bin/env bash
# Pruebas de htb2obsidian en Linux.
#   bash linux/test-htb2obsidian.sh
# Las pruebas 1-3 trabajan con archivos. La 4 usa el portapapeles real (xclip o wl-clipboard):
# guarda tu HTML o tu texto copiado y lo restaura al terminar.
set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(dirname "$here")"
core="$here/htb2obsidian"
fx="$root/tests/fixtures/htb-section.html"
exp="$root/tests/fixtures/htb-section.expected.html"
py="${PYTHON:-python3}"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
fallos=0

result() {   # result <nombre> <0 si ok>
    if [ "$2" -eq 0 ]; then echo "OK    $1"; else echo "FALLO $1"; fallos=$((fallos + 1)); fi
}

# 1. The synthetic HTB section becomes exactly the expected HTML.
"$py" "$core" --in "$fx" --out "$tmp/1.html" 2>/dev/null; code=$?
[ "$code" -eq 0 ] && cmp -s "$tmp/1.html" "$exp"
result "Seccion HTB sintetica: 5 bloques corregidos, 1 <pre> sin <code> intacto, resto igual" $?

# 2. Running it twice changes nothing.
"$py" "$core" --in "$exp" --out "$tmp/2.html" 2>/dev/null; code=$?
[ "$code" -eq 0 ] && cmp -s "$tmp/2.html" "$exp"
result "Segunda pasada: no cambia nada" $?

# 3. Nothing to fix: exit code 2 and identical output.
printf '<p>Sin bloques de codigo, solo <code>inline</code>.</p>' > "$tmp/3-in.html"
"$py" "$core" --in "$tmp/3-in.html" --out "$tmp/3.html" 2>/dev/null; code=$?
[ "$code" -eq 2 ] && cmp -s "$tmp/3.html" "$tmp/3-in.html"
result "Sin bloques: codigo de salida 2 y nada cambia" $?

# 4. End to end through the clipboard.
if [ -n "${WAYLAND_DISPLAY:-}" ] && command -v wl-copy >/dev/null 2>&1; then
    list()  { wl-paste --list-types 2>/dev/null; }
    paste() { wl-paste --no-newline --type "$1" 2>/dev/null; }
    copy()  { wl-copy --type "$1" >/dev/null 2>&1; }
elif command -v xclip >/dev/null 2>&1 && [ -n "${DISPLAY:-}" ]; then
    list()  { xclip -selection clipboard -t TARGETS -o 2>/dev/null; }
    paste() { xclip -selection clipboard -t "$1" -o 2>/dev/null; }
    copy()  { xclip -selection clipboard -t "$1" -i >/dev/null 2>&1; }
else
    list() { :; }
fi

if declare -f paste >/dev/null; then
    saved_type=""
    if list | grep -qx 'text/html'; then saved_type="text/html"
    elif list | grep -qx 'UTF8_STRING'; then saved_type="UTF8_STRING"
    elif list | grep -qx 'text/plain;charset=utf-8'; then saved_type="text/plain;charset=utf-8"
    fi
    [ -n "$saved_type" ] && paste "$saved_type" > "$tmp/saved"

    copy text/html < "$fx"
    sleep 0.3
    if command -v htb2obsidian >/dev/null 2>&1; then run=(htb2obsidian); else run=("$py" "$core"); fi
    "${run[@]}" 2>/dev/null; code=$?
    sleep 0.3
    paste text/html > "$tmp/4.html"
    [ "$code" -eq 0 ] && cmp -s "$tmp/4.html" "$exp"
    result "Portapapeles real: HTML corregido" $?

    if [ -n "$saved_type" ]; then copy "$saved_type" < "$tmp/saved"; fi
else
    echo "SALTADA prueba del portapapeles: no hay xclip/wl-clipboard o no hay sesion grafica."
fi

if [ "$fallos" -gt 0 ]; then echo "$fallos prueba(s) fallida(s)"; exit 1; fi
echo "Todas las pruebas OK"
