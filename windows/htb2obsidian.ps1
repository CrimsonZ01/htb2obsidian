# htb2obsidian: deja los bloques de codigo de HTB Academy listos para pegar en Obsidian.
#   1. Copia una seccion entera de HTB Academy en el navegador.
#   2. Ejecuta: htb2obsidian
#   3. Pega en Obsidian.
# Modo prueba, sin tocar el portapapeles: htb2obsidian -InFile entrada.html -OutFile salida.html
param(
    [string]$InFile,
    [string]$OutFile
)
$ErrorActionPreference = 'Stop'

# --- Transformacion -----------------------------------------------------------------
# Same regexes as linux/htb2obsidian, so both produce identical bytes.
$attrs   = '(?:[^>"'']|"[^"]*"|''[^'']*'')*'       # tag body; quoted values may hold '>'
$opts    = [Text.RegularExpressions.RegexOptions]'Singleline, IgnoreCase'
$PreRe   = New-Object Text.RegularExpressions.Regex ('<pre\b' + $attrs + '>.*?</pre>'), $opts
$TagRe   = New-Object Text.RegularExpressions.Regex ('<' + $attrs + '>'), $opts
$CodeRe  = New-Object Text.RegularExpressions.Regex ('(<code\b' + $attrs + '>)(.*)</code>'), $opts
$BrRe    = New-Object Text.RegularExpressions.Regex ('<br\b' + $attrs + '>'), $opts
$ClassRe = New-Object Text.RegularExpressions.Regex '\bclass\s*=\s*(?:"([^"]*)"|''([^'']*)'')', $opts
$LangRe  = New-Object Text.RegularExpressions.Regex '(?:^|\s)language-([A-Za-z0-9_+#.\-]+)'

function Get-Lang([string]$Tag) {
    $c = $ClassRe.Match($Tag)
    if (-not $c.Success) { return '' }
    $l = $LangRe.Match($c.Groups[1].Value + $c.Groups[2].Value)
    if ($l.Success) { return $l.Groups[1].Value.ToLowerInvariant() }
    return ''
}

$Stats = @{ Fixed = 0; Skipped = 0; Langs = [ordered]@{} }

# HTB puts a language label and indentation before <code>, so Obsidian's converter does not
# see a code block. Rebuild each <pre> as <pre><code class="language-x">, keeping the code's
# own HTML-escaped text exactly as the browser serialised it.
$fixBlock = {
    param($m)
    $block = $m.Value
    $code = $CodeRe.Match($block)
    if (-not $code.Success) { $Stats.Skipped++; return $block }
    $lang = Get-Lang $TagRe.Match($block).Value
    if (-not $lang) { $lang = Get-Lang $code.Groups[1].Value }
    $text = $TagRe.Replace($BrRe.Replace($code.Groups[2].Value, "`n"), '')
    $Stats.Fixed++
    $key = if ($lang) { $lang } else { '(sin lenguaje)' }
    if ($Stats.Langs.Contains($key)) { $Stats.Langs[$key]++ } else { $Stats.Langs[$key] = 1 }
    $open = if ($lang) { '<pre><code class="language-' + $lang + '">' } else { '<pre><code>' }
    return $open + $text + '</code></pre>'
}

function Convert-Html([string]$Html) {
    $PreRe.Replace($Html, [Text.RegularExpressions.MatchEvaluator]$fixBlock)
}

# --- CF_HTML: the Windows clipboard wraps the HTML in a header with UTF-8 byte offsets ---
$Utf8 = New-Object Text.UTF8Encoding($false)

function Get-HeaderValue([string]$Header, [string]$Name) {
    $m = [regex]::Match($Header, '(?m)^' + $Name + ':(.*?)\r?$')
    if ($m.Success) { return $m.Groups[1].Value } else { return $null }
}

function Split-CfHtml([byte[]]$Bytes) {
    $probe = $Utf8.GetString($Bytes, 0, [Math]::Min(1024, $Bytes.Length))
    $sh = [int](Get-HeaderValue $probe 'StartHTML'); $eh = [int](Get-HeaderValue $probe 'EndHTML')
    $sf = [int](Get-HeaderValue $probe 'StartFragment'); $ef = [int](Get-HeaderValue $probe 'EndFragment')
    $url = Get-HeaderValue $probe 'SourceURL'
    if ($sh -gt 0 -and $eh -gt $sh -and $eh -le $Bytes.Length) {
        $html = $Utf8.GetString($Bytes, $sh, $eh - $sh)
    } elseif ($sf -gt 0 -and $ef -gt $sf -and $ef -le $Bytes.Length) {
        $html = '<html><body><!--StartFragment-->' + $Utf8.GetString($Bytes, $sf, $ef - $sf) +
                '<!--EndFragment--></body></html>'
    } else {
        throw 'Formato HTML del portapapeles no valido.'
    }
    return @{ Html = $html; Url = $url }
}

function Join-CfHtml([string]$Html, [string]$Url) {
    $head = {
        param($a, $b, $c, $d)
        $s = "Version:0.9`r`nStartHTML:" + $a.ToString('D10') + "`r`nEndHTML:" + $b.ToString('D10') +
             "`r`nStartFragment:" + $c.ToString('D10') + "`r`nEndFragment:" + $d.ToString('D10') + "`r`n"
        if ($Url) { $s += 'SourceURL:' + $Url + "`r`n" }
        $s
    }
    $hl = $Utf8.GetByteCount((& $head 0 0 0 0))
    $sh = $hl; $eh = $hl + $Utf8.GetByteCount($Html)
    $sm = '<!--StartFragment-->'; $em = '<!--EndFragment-->'
    $si = $Html.IndexOf($sm, [StringComparison]::Ordinal)
    $ei = $Html.LastIndexOf($em, [StringComparison]::Ordinal)
    if ($si -ge 0 -and $ei -gt $si) {
        $sf = $hl + $Utf8.GetByteCount($Html.Substring(0, $si + $sm.Length))
        $ef = $hl + $Utf8.GetByteCount($Html.Substring(0, $ei))
    } else { $sf = $sh; $ef = $eh }
    return $Utf8.GetBytes((& $head $sh $eh $sf $ef) + $Html + [char]0)
}

function Write-Summary {
    if ($Stats.Fixed) {
        $list = ($Stats.Langs.Keys | ForEach-Object { "$_ $($Stats.Langs[$_])" }) -join ', '
        [Console]::Error.WriteLine("htb2obsidian: $($Stats.Fixed) bloque(s) corregido(s): $list.")
    }
    if ($Stats.Skipped) {
        [Console]::Error.WriteLine("Aviso: $($Stats.Skipped) bloque(s) <pre> sin <code> no reconocido(s); se quedan como estaban.")
    }
}

# --- Modo prueba: fichero -> fichero -----------------------------------------------------
if ($InFile) {
    $bytes = [IO.File]::ReadAllBytes((Resolve-Path $InFile))
    if ($Utf8.GetString($bytes, 0, [Math]::Min(8, $bytes.Length)) -ceq 'Version:') {
        $cf = Split-CfHtml $bytes
        $out = Join-CfHtml (Convert-Html $cf.Html) $cf.Url
    } else {
        $out = $Utf8.GetBytes((Convert-Html $Utf8.GetString($bytes)))
    }
    if ($OutFile) { [IO.File]::WriteAllBytes($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutFile), $out) }
    else { [Console]::OpenStandardOutput().Write($out, 0, $out.Length) }
    Write-Summary
    if ($Stats.Fixed) { exit 0 } else { exit 2 }
}

# --- Portapapeles --------------------------------------------------------------------------
Add-Type -AssemblyName System.Windows.Forms
# .NET decodes "HTML Format" with the ANSI code page and breaks non-ASCII text, so read raw bytes.
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class Htb2ObsidianClip {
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
        if (!open) throw new Exception("No se pudo abrir el portapapeles.");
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

$raw = [Htb2ObsidianClip]::Read('HTML Format')
if ($null -eq $raw) {
    [Console]::Error.WriteLine('El portapapeles no contiene HTML. Copia la seccion desde el navegador.')
    exit 1
}
$cf = Split-CfHtml $raw
$fixed = Convert-Html $cf.Html
Write-Summary
if (-not $Stats.Fixed) {
    [Console]::Error.WriteLine('No hay bloques de codigo que corregir; el portapapeles se queda como estaba.')
    exit 2
}

$fmt = [System.Windows.Forms.TextDataFormat]::UnicodeText
$plain = if ([System.Windows.Forms.Clipboard]::ContainsText($fmt)) { [System.Windows.Forms.Clipboard]::GetText($fmt) } else { $null }
$data = New-Object System.Windows.Forms.DataObject
# A stream is copied to the clipboard byte for byte; a string would be re-encoded.
$data.SetData('HTML Format', (New-Object IO.MemoryStream (, (Join-CfHtml $fixed $cf.Url))))
if ($null -ne $plain) { $data.SetData([System.Windows.Forms.DataFormats]::UnicodeText, $plain) }
[System.Windows.Forms.Clipboard]::SetDataObject($data, $true)
[Console]::Error.WriteLine('Listo: pega en Obsidian.')
