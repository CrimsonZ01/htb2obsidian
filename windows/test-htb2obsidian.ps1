# Pruebas de htb2obsidian en Windows.
#   powershell -NoProfile -STA -ExecutionPolicy Bypass -File .\windows\test-htb2obsidian.ps1
# Las pruebas 1-4 trabajan con archivos. La 5 usa el comando instalado y el portapapeles real:
# guarda tu texto y tu HTML copiados y los restaura al terminar (otros formatos, como
# imagenes, no se conservan).
$root = Split-Path $PSScriptRoot
$core = Join-Path $PSScriptRoot 'htb2obsidian.ps1'
$fx   = Join-Path $root 'tests\fixtures\htb-section.html'
$exp  = Join-Path $root 'tests\fixtures\htb-section.expected.html'
$tmp  = Join-Path ([IO.Path]::GetTempPath()) ('htb2obsidian-test-' + [guid]::NewGuid())
New-Item -ItemType Directory -Path $tmp | Out-Null
$utf8 = New-Object Text.UTF8Encoding($false)
$script:fallos = 0

function Show-Result([string]$Name, [bool]$Ok) {
    if ($Ok) { "OK    $Name" } else { "FALLO $Name"; $script:fallos++ }
}
function Test-SameBytes([byte[]]$A, [byte[]]$B) {
    [Convert]::ToBase64String($A) -ceq [Convert]::ToBase64String($B)
}
function Invoke-Core([string]$In, [string]$Out) {
    $null = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $core -InFile $In -OutFile $Out 2>&1
    $LASTEXITCODE
}
# Builds a CF_HTML blob (the clipboard's HTML format) around an HTML document.
function New-CfHtml([byte[]]$Html, [string]$Url) {
    $text = $utf8.GetString($Html)
    $h = { param($a, $b, $c, $d)
        "Version:0.9`r`nStartHTML:{0:D10}`r`nEndHTML:{1:D10}`r`nStartFragment:{2:D10}`r`nEndFragment:{3:D10}`r`nSourceURL:$Url`r`n" -f $a, $b, $c, $d }
    $hl = $utf8.GetByteCount((& $h 0 0 0 0))
    $sf = $hl + $utf8.GetByteCount($text.Substring(0, $text.IndexOf('<!--StartFragment-->', [StringComparison]::Ordinal) + 20))
    $ef = $hl + $utf8.GetByteCount($text.Substring(0, $text.IndexOf('<!--EndFragment-->', [StringComparison]::Ordinal)))
    $utf8.GetBytes((& $h $hl ($hl + $Html.Length) $sf $ef) + $text + [char]0)
}
function Get-CfPart([byte[]]$Blob, [string]$From, [string]$To) {
    $head = $utf8.GetString($Blob, 0, [Math]::Min(1024, $Blob.Length))
    $a = [int]([regex]::Match($head, "$From`:(\d+)").Groups[1].Value)
    $b = [int]([regex]::Match($head, "$To`:(\d+)").Groups[1].Value)
    , $Blob[$a..($b - 1)]
}

$fxBytes  = [IO.File]::ReadAllBytes($fx)
$expBytes = [IO.File]::ReadAllBytes($exp)

# 1. The synthetic HTB section becomes exactly the expected HTML.
$code = Invoke-Core $fx "$tmp\1.html"
Show-Result 'Seccion HTB sintetica: 5 bloques corregidos, 1 <pre> sin <code> intacto, resto igual' (
    $code -eq 0 -and (Test-SameBytes ([IO.File]::ReadAllBytes("$tmp\1.html")) $expBytes))

# 2. Running it twice changes nothing.
$code = Invoke-Core $exp "$tmp\2.html"
Show-Result 'Segunda pasada: no cambia nada' (
    $code -eq 0 -and (Test-SameBytes ([IO.File]::ReadAllBytes("$tmp\2.html")) $expBytes))

# 3. CF_HTML: offsets recomputed in UTF-8 bytes, SourceURL kept, trailing NUL.
$url = 'https://academy.hackthebox.com/app/module/0/section/0'
[IO.File]::WriteAllBytes("$tmp\3-in.bin", (New-CfHtml $fxBytes $url))
$code = Invoke-Core "$tmp\3-in.bin" "$tmp\3.bin"
$blob = [IO.File]::ReadAllBytes("$tmp\3.bin")
$expText = $utf8.GetString($expBytes)
$fragExp = $expText.Split(@('<!--StartFragment-->'), 2, 'None')[1].Split(@('<!--EndFragment-->'), 2, 'None')[0]
Show-Result 'Formato CF_HTML: HTML, fragmento, SourceURL y NUL final correctos' (
    $code -eq 0 -and
    (Test-SameBytes (Get-CfPart $blob 'StartHTML' 'EndHTML') $expBytes) -and
    ($utf8.GetString((Get-CfPart $blob 'StartFragment' 'EndFragment')) -ceq $fragExp) -and
    $utf8.GetString($blob).Contains("SourceURL:$url`r`n") -and $blob[-1] -eq 0)

# 4. Nothing to fix: exit code 2 and identical output.
$plain = $utf8.GetBytes('<p>Sin bloques de codigo, solo <code>inline</code>.</p>')
[IO.File]::WriteAllBytes("$tmp\4-in.html", $plain)
$code = Invoke-Core "$tmp\4-in.html" "$tmp\4.html"
Show-Result 'Sin bloques: codigo de salida 2 y nada cambia' (
    $code -eq 2 -and (Test-SameBytes ([IO.File]::ReadAllBytes("$tmp\4.html")) $plain))

# 5. End to end through the clipboard with the installed command.
if (Get-Command htb2obsidian -ErrorAction SilentlyContinue) {
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class Htb2ObsidianTestClip {
    [DllImport("user32.dll")] static extern bool OpenClipboard(IntPtr h);
    [DllImport("user32.dll")] static extern bool CloseClipboard();
    [DllImport("user32.dll")] static extern IntPtr GetClipboardData(uint f);
    [DllImport("user32.dll")] static extern bool IsClipboardFormatAvailable(uint f);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern uint RegisterClipboardFormat(string n);
    [DllImport("kernel32.dll")] static extern IntPtr GlobalLock(IntPtr h);
    [DllImport("kernel32.dll")] static extern bool GlobalUnlock(IntPtr h);
    [DllImport("kernel32.dll")] static extern UIntPtr GlobalSize(IntPtr h);
    public static byte[] Read(string name) {
        uint f = RegisterClipboardFormat(name);
        if (!IsClipboardFormatAvailable(f)) return null;
        bool open = false;
        for (int i = 0; i < 20 && !(open = OpenClipboard(IntPtr.Zero)); i++) System.Threading.Thread.Sleep(50);
        if (!open) return null;
        try {
            IntPtr h = GetClipboardData(f);
            if (h == IntPtr.Zero) return null;
            IntPtr p = GlobalLock(h);
            if (p == IntPtr.Zero) return null;
            try {
                byte[] buf = new byte[(int)GlobalSize(h).ToUInt64()];
                Marshal.Copy(p, buf, 0, buf.Length);
                return buf;
            } finally { GlobalUnlock(h); }
        } finally { CloseClipboard(); }
    }
}
'@
    $tf = [System.Windows.Forms.TextDataFormat]::UnicodeText
    $savedHtml = [Htb2ObsidianTestClip]::Read('HTML Format')
    $savedText = if ([System.Windows.Forms.Clipboard]::ContainsText($tf)) { [System.Windows.Forms.Clipboard]::GetText($tf) } else { $null }

    $d = New-Object System.Windows.Forms.DataObject
    $d.SetData('HTML Format', (New-Object IO.MemoryStream (, (New-CfHtml $fxBytes $url))))
    $d.SetData([System.Windows.Forms.DataFormats]::UnicodeText, 'texto plano de prueba')
    [System.Windows.Forms.Clipboard]::SetDataObject($d, $true)

    $null = & htb2obsidian 2>&1
    $code = $LASTEXITCODE
    $after = [Htb2ObsidianTestClip]::Read('HTML Format')
    $afterText = [System.Windows.Forms.Clipboard]::GetText($tf)
    Show-Result 'Portapapeles real con el comando instalado: HTML corregido y texto plano intacto' (
        $code -eq 0 -and $null -ne $after -and
        (Test-SameBytes (Get-CfPart $after 'StartHTML' 'EndHTML') $expBytes) -and
        $afterText -ceq 'texto plano de prueba')

    if ($null -ne $savedHtml -or $null -ne $savedText) {
        $r = New-Object System.Windows.Forms.DataObject
        if ($null -ne $savedHtml) { $r.SetData('HTML Format', (New-Object IO.MemoryStream (, $savedHtml))) }
        if ($null -ne $savedText) { $r.SetData([System.Windows.Forms.DataFormats]::UnicodeText, $savedText) }
        [System.Windows.Forms.Clipboard]::SetDataObject($r, $true)
    } else {
        [System.Windows.Forms.Clipboard]::Clear()
    }
} else {
    'SALTADA prueba del portapapeles: htb2obsidian no esta en el PATH (instala primero).'
}

Remove-Item -Recurse -Force $tmp
if ($script:fallos) { "$($script:fallos) prueba(s) fallida(s)"; exit 1 } else { 'Todas las pruebas OK' }
