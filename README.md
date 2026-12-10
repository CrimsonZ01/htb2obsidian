<div align="center">

# htb2obsidian

**Copia una sección entera de HTB Academy y pégala en Obsidian con todos los bloques de código intactos.**

[![Windows](https://img.shields.io/badge/Windows-PowerShell_5.1-5391FE?style=flat-square&logo=powershell&logoColor=white)](#windows) [![Linux](https://img.shields.io/badge/Linux-python3-3776AB?style=flat-square&logo=python&logoColor=white)](#linux--kali) [![Obsidian](https://img.shields.io/badge/Obsidian-listo-7C3AED?style=flat-square&logo=obsidian&logoColor=white)](#uso) [![Licencia: MIT](https://img.shields.io/badge/licencia-MIT-blue?style=flat-square)](LICENSE)

[Instalación](#instalación) • [Uso](#uso) • [Pruebas](#pruebas) • [Cómo funciona](#cómo-funciona) • [Problemas](#solución-de-problemas)

</div>

---

Seleccionas una sección completa de HTB Academy (texto, imágenes, tablas y todos sus bloques de código), la copias, ejecutas `htb2obsidian` y pegas en Obsidian. Cada bloque llega como un bloque de código Markdown **con su lenguaje y con el código byte a byte**. El resto de la sección se queda exactamente como lo convertiría Obsidian.

```text
Copiar la sección  →  htb2obsidian  →  Ctrl+V en Obsidian
```

El lenguaje no se adivina: es el que la propia página de HTB indica en cada bloque (`shell-session`, `powershell`, `csharp`, `sql`...).

Funciona en **Windows** (PowerShell, cmd y Git Bash) y en **Linux** (Kali, Debian, Ubuntu... con X11 o Wayland). En Windows no necesita Python, módulos ni permisos de administrador.

> [!TIP]
> ¿Solo quieres un bloque suelto? Para eso está [code-block](https://github.com/CrimsonZ01/code-block): copias un único bloque y lo envuelve con el lenguaje que le digas.

## ¿Por qué pasa?

Al copiar desde el navegador, el portapapeles guarda la selección en **HTML** y en **texto plano**. Obsidian usa el HTML y lo convierte a Markdown. Para reconocer un bloque de código, su conversor espera esta forma:

```html
<pre><code class="language-bash">...</code></pre>
```

HTB Academy, en cambio, pone delante del `<code>` unos espacios y la etiqueta del lenguaje que ves en la esquina del bloque:

```html
<pre class="language-shell-session shiki ...">        <span class="float-end ...">shell-session</span>
<code><span class="line">user@htb[/htb]$ nmap ...</span>...</code></pre>
```

Obsidian ya no lo ve como un bloque de código: la etiqueta acaba en un bloque aparte que solo dice `csharp`, y el código se convierte en código en línea, todo en una sola línea y sin sangrías:

````markdown
```
    csharp
```

`lpBaseAddress = VirtualAllocEx( hProcess, // Handle to the target process lpAddress, ...`
````

`htb2obsidian` reescribe solo esos bloques en la forma estándar, con el lenguaje que traen y su texto exacto, y deja todo lo demás del HTML sin tocar.

## Instalación

### Windows

```powershell
git clone https://github.com/CrimsonZ01/htb2obsidian.git
cd htb2obsidian
powershell -NoProfile -ExecutionPolicy Bypass -File .\windows\install.ps1
```

Abre una terminal nueva y comprueba que se encuentra el comando con `Get-Command htb2obsidian`.

> [!TIP]
> ¿Sin `git`? Descarga el ZIP desde **Code → Download ZIP**, descomprímelo y ejecuta la última línea desde esa carpeta.

<details>
<summary><b>Qué instala y opciones</b></summary>
<br>

| Archivo | Para qué |
|---|---|
| `%USERPROFILE%\.local\share\htb2obsidian\htb2obsidian.ps1` | El script |
| `%USERPROFILE%\.local\bin\htb2obsidian.cmd` | Lanzador para PowerShell y cmd |
| `%USERPROFILE%\.local\bin\htb2obsidian.sh` | Lanzador para Git Bash |

También añade `%USERPROFILE%\.local\bin` al `PATH` **de usuario**, solo si no estaba. No toca el `PATH` del sistema ni la política de ejecución: `-ExecutionPolicy Bypass` solo afecta a esa ejecución del instalador.

| Opción | Efecto |
|---|---|
| `-Prefix <ruta>` | Instala en otra carpeta en lugar de `%USERPROFILE%\.local` |
| `-SkipPath` | No toca el `PATH` |

</details>

### Linux / Kali

```bash
sudo apt update && sudo apt install -y python3 xclip wl-clipboard
git clone https://github.com/CrimsonZ01/htb2obsidian.git
cd htb2obsidian && bash linux/install.sh
```

El script queda en `~/.local/bin/htb2obsidian`. Comprueba que se encuentra el comando con `command -v htb2obsidian`.

> [!NOTE]
> `xclip` sirve para sesiones **X11** (lo normal en Kali con Xfce) y `wl-clipboard` para **Wayland**. Para saber cuál usas: `echo $XDG_SESSION_TYPE`. Con la de tu sesión basta; si tienes las dos, el script elige solo. `python3` viene instalado en Kali.

<details>
<summary><b>Si <code>~/.local/bin</code> no está en el PATH</b></summary>
<br>

El instalador te avisa. Kali usa zsh por defecto:

```bash
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.zshrc && source ~/.zshrc
```

Con bash, cambia `~/.zshrc` por `~/.bashrc`. Si zsh no encuentra el comando recién instalado, ejecuta `rehash`.

Para instalar en otra ruta: `PREFIX=/ruta bash linux/install.sh` (lo deja en `/ruta/bin`).

</details>

> [!TIP]
> **¿Kali en una VM?** Instala la versión del sistema donde se ejecutan **el navegador y Obsidian**. Según el programa de virtualización, el portapapeles compartido puede pasar solo texto plano, sin el HTML que necesita esta herramienta.

## Uso

1. En HTB Academy, selecciona la sección entera y cópiala con `Ctrl+C`.
2. Ejecuta, desde cualquier carpeta:

   | Dónde | Comando |
   |---|---|
   | PowerShell / cmd | `htb2obsidian` |
   | Git Bash | `htb2obsidian.sh` |
   | Linux / Kali | `htb2obsidian` |

3. Pega en Obsidian con `Ctrl+V`.

La herramienta te dice qué ha hecho:

```text
htb2obsidian: 7 bloque(s) corregido(s): powershell 6, json 1.
Listo: pega en Obsidian.
```

Sirve igual para las secciones normales y para el *Module Walkthrough*.

| Código de salida | Significado |
|---|---|
| `0` | Bloques corregidos y portapapeles actualizado |
| `1` | El portapapeles no tiene HTML (por ejemplo, copiaste desde un editor de texto) |
| `2` | Había HTML, pero ningún bloque de código: el portapapeles no se toca |

## Pruebas

```powershell
# Windows
powershell -NoProfile -STA -ExecutionPolicy Bypass -File .\windows\test-htb2obsidian.ps1
```

```bash
# Linux
bash linux/test-htb2obsidian.sh
```

Trabajan con una sección sintética (`tests/fixtures/htb-section.html`) con la misma estructura que el HTML de HTB y comparan el resultado **byte a byte** con `htb-section.expected.html`. Cubren:

- bloques con resaltado de sintaxis (una pieza por línea) y bloques de texto sin resaltado;
- líneas en blanco, tabulaciones, espacios al final de línea, `&nbsp;`, `< > &`, `ñ ú`, `┌──★` y backticks dentro del código;
- lenguajes en mayúsculas, saltos con `<br>`, bloques sin lenguaje y un `<pre>` sin `<code>`, que debe quedar intacto;
- que una segunda pasada no cambie nada;
- en Windows, el formato `CF_HTML` del portapapeles (posiciones en bytes, `SourceURL` y el cero final).

La última prueba usa el portapapeles real con el comando instalado. **Guarda tu HTML y tu texto copiados y los restaura al terminar.**

> [!WARNING]
> Mientras corren las pruebas (unos segundos), no copies nada: si copias algo entre medias, la prueba falla. Otros formatos que tuvieras copiados, como una imagen, no se conservan.

## Cómo funciona

1. Lee el **HTML** del portapapeles.
2. Busca cada `<pre>` que contenga un `<code>`.
3. Toma el lenguaje de su clase `language-…` (o de la del `<code>`) y lo pasa a minúsculas (`CSharp` → `csharp`).
4. Toma el contenido del `<code>` y le quita solo las etiquetas (los `<span>` del resaltado). El texto queda tal cual lo escribió el navegador, con sus caracteres escapados (`&lt;`, `&amp;`...).
5. Lo sustituye por `<pre><code class="language-x">texto</code></pre>`. La etiqueta del lenguaje y los espacios de delante desaparecen.
6. Vuelve a dejar el HTML en el portapapeles. Todo lo que no es un bloque de código (títulos, párrafos, listas, tablas, imágenes, código en línea) no cambia ni un byte.

Un `<pre>` sin `<code>` no se reconoce como código: se deja igual y la herramienta avisa.

<details>
<summary><b>Detalles de Windows</b> (<code>windows/htb2obsidian.ps1</code>)</summary>
<br>

- El HTML del portapapeles de Windows va en formato `CF_HTML`: una cabecera con las posiciones, **en bytes UTF-8**, del documento y del fragmento copiado. Al cambiar los bloques, las posiciones se recalculan. Se conserva el `SourceURL` (la página de origen).
- .NET lee ese formato con la página de códigos ANSI y rompe los caracteres no ASCII (`ñ`, `─`, `★`), así que se lee en bruto con la API de Win32. Para escribirlo se entrega como un flujo de bytes, que se copia sin recodificar.
- El texto plano del portapapeles se conserva tal cual, por si pegas en otro sitio con `Ctrl+Shift+V`.
- Se lanza con `-STA`, porque la API del portapapeles necesita un hilo *Single-Threaded Apartment*.
- Modo prueba sin portapapeles: `htb2obsidian -InFile entrada.html -OutFile salida.html` (acepta HTML normal o un volcado `CF_HTML`).

</details>

<details>
<summary><b>Detalles de Linux</b> (<code>linux/htb2obsidian</code>)</summary>
<br>

- Lee el tipo `text/html` con `wl-paste` en Wayland o con `xclip -selection clipboard` en X11.
- `xclip` y `wl-copy` solo pueden ofrecer **un formato** a la vez, así que después de ejecutarlo el portapapeles tiene solo el HTML corregido. Obsidian lo pega igual. Un terminal, que espera texto plano, no.
- Acepta HTML en UTF-8 (Chromium) y en UTF-16 con BOM, por si Firefox lo ofrece así.
- Hace exactamente la misma transformación que la versión de Windows: las dos usan las mismas expresiones regulares y dan los mismos bytes.
- Modo prueba sin portapapeles: `htb2obsidian --in entrada.html --out salida.html`.

</details>

## Desinstalar

```powershell
# Windows (PowerShell)
Remove-Item -Recurse -Force "$env:USERPROFILE\.local\share\htb2obsidian"
Remove-Item -Force "$env:USERPROFILE\.local\bin\htb2obsidian.cmd"
Remove-Item -Force "$env:USERPROFILE\.local\bin\htb2obsidian.sh"
```

```bash
# Linux
rm -f ~/.local/bin/htb2obsidian
```

## Solución de problemas

| Síntoma | Solución |
|---|---|
| `htb2obsidian : El término no se reconoce...` | Abre una terminal nueva, porque el `PATH` se lee al abrirla. Comprueba con `Get-Command htb2obsidian`. |
| `htb2obsidian.sh: command not found` en Git Bash | Igual: abre Git Bash de nuevo. Comprueba con `command -v htb2obsidian.sh`. |
| `command not found: htb2obsidian` en Linux | Añade `~/.local/bin` al `PATH` (ver instalación) o ejecuta `rehash` en zsh. |
| `El portapapeles no contiene HTML.` | Lo copiado no venía de una página web. Vuelve a copiar la sección desde el navegador. |
| `No hay bloques de codigo que corregir` | La selección no incluía ningún bloque de código. El portapapeles no se ha tocado. |
| `Aviso: N bloque(s) <pre> sin <code>...` | La página tenía un bloque con otra estructura. Se deja como estaba; abre un *issue* con la sección. |
| `Falta xclip (X11) o wl-clipboard (Wayland)` | `sudo apt install xclip wl-clipboard` |
| Los bloques siguen saliendo mal | El orden es: copiar → `htb2obsidian` → pegar. Si copias otra cosa entre medias, se pierde. Comprueba también que en Obsidian está activado *Settings → Editor → Auto convert HTML*. |

## Limitaciones

- **Depende del HTML de HTB Academy.** Está comprobado con 530 bloques de tres módulos (secciones y *walkthroughs*) y 12 lenguajes. Si HTB cambia su maquetación, habrá que ajustarlo; mientras tanto, lo que no reconozca lo deja como estaba y avisa.
- **Las imágenes siguen enlazadas** al servidor de HTB, como al pegar sin la herramienta. No se descargan.
- **El lenguaje es el que pone HTB.** Si un bloque trae una errata (por ejemplo `shelll`), se respeta: el bloque se verá sin colores, pero el código está bien.
- **En Linux** el portapapeles queda solo con el HTML (ver *Detalles de Linux*).
- **Sobrescribe el portapapeles.** Las pruebas sí guardan y restauran el tuyo.

## Estructura del repositorio

```text
htb2obsidian/
├── windows/
│   ├── htb2obsidian.ps1          script
│   ├── install.ps1               instalador (crea los lanzadores y añade el PATH)
│   └── test-htb2obsidian.ps1     pruebas
├── linux/
│   ├── htb2obsidian              script (python3)
│   ├── install.sh                instalador
│   └── test-htb2obsidian.sh      pruebas
├── tests/fixtures/
│   ├── htb-section.html          sección sintética con la estructura de HTB
│   └── htb-section.expected.html resultado esperado, byte a byte
├── .gitattributes                saltos de línea correctos al clonar
├── LICENSE
└── README.md
```

---

<div align="center">

Publicado bajo licencia [MIT](LICENSE) · Hecho para pasar los apuntes de HTB Academy a Obsidian de una sola vez.

</div>
