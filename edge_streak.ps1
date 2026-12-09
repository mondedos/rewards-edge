# edge_streak.ps1
# - La primera URL siempre es rewards.bing.com
# - Orden aleatorio del resto de webs
# - Máximo 10 pestañas simultáneas (se cierra la más antigua)
# - Edge permanece abierto exactamente $totalMinutes minutos
# - Al terminar: cierra TODAS las pestañas una a una y luego cierra Edge por completo
# - Registro en log para verificar duración

$edge         = "C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
$profileArg   = "--profile-directory=Default"
$maxTabs      = 10                 # Máximo de pestañas simultáneas
$totalMinutes = 52                 # Tiempo total que Edge debe estar abierto
$minWait      = 45                 # Segundos mínimos entre aperturas
$maxWait      = 120                # Segundos máximos entre aperturas
$logFile      = "$env:USERPROFILE\Desktop\edge_streak.log"

# ---------------------------------------------------------------
# 0) Función de log
# ---------------------------------------------------------------
function Write-Log {
    param([string]$Msg, [string]$Color = "Gray")
    $line = "[{0}] {1}" -f (Get-Date -Format "yyyy-MM-dd HH:mm:ss"), $Msg
    Add-Content -Path $logFile -Value $line -Encoding UTF8
    Write-Host $line -ForegroundColor $Color
}

# ---------------------------------------------------------------
# 1) Lista de URLs
# ---------------------------------------------------------------
$rewardsUrl = "https://rewards.bing.com"

$urlsPool = @(
    # --- Webs españolas ---
    "https://www.elmundo.es/",
    "https://www.elpais.com/",
    "https://www.abc.es/",
    "https://www.lavanguardia.com/",
    "https://www.20minutos.es/",
    "https://www.eldiario.es/",
    "https://www.europapress.es/",
    "https://www.marca.com/",
    "https://as.com/",
    "https://www.mundodeportivo.com/",
    "https://www.sport.es/",
    "https://www.rtve.es/",
    "https://www.antena3.com/",
    "https://www.telecinco.es/",
    "https://www.elespanol.com/",
    "https://www.idealista.com/",
    "https://www.fotocasa.es/",
    "https://www.infojobs.net/",
    "https://www.aemet.es/es/eltiempo/prediccion/municipios",
    "https://www.elcorteingles.es/",
    "https://www.carrefour.es/",
    "https://www.renfe.com/",
    "https://www.iberia.com/",
    "https://www.bing.com/search?q=tiempo+en+sevilla",
    "https://www.bing.com/search?q=noticias+tecnologia+espa%C3%B1a",
    "https://www.bing.com/search?q=%C3%BAltimas+noticias+espa%C3%B1a",
    "https://www.msn.com/es-es/deportes",
    "https://www.msn.com/es-es/noticias",

    # --- Webs internacionales ---
    "https://www.amazon.es/",
    "https://www.printables.com/",
    "https://logikaweb.rhenus.com/",
    "https://www.prorealtime.com/",
    "https://edition.cnn.com/markets/fear-and-greed",
    "https://www.cnbc.com/quotes/US30Y",
    "https://www.cnbc.com/quotes/US10Y",
    "https://www.cnbc.com/quotes/US2Y",
    "https://squeezemetrics.com/monitor/dix",
    "https://www.stockdrifts.io/dashboards/sp500-put-call-ratio",
    "https://en.macromicro.me/charts/449/us-cboe-options-put-call-ratio"
)

# ---------------------------------------------------------------
# 2) Barajar (Fisher–Yates)
# ---------------------------------------------------------------
function Shuffle-Array {
    param([array]$InputArray)
    $a = $InputArray.Clone()
    for ($n = $a.Count - 1; $n -gt 0; $n--) {
        $k = Get-Random -Minimum 0 -Maximum ($n + 1)
        $tmp   = $a[$k]
        $a[$k] = $a[$n]
        $a[$n] = $tmp
    }
    return $a
}

# ---------------------------------------------------------------
# 3) Traer Edge al frente (helper reutilizable)
# ---------------------------------------------------------------
Add-Type -AssemblyName System.Windows.Forms

Add-Type @"
using System;
using System.Runtime.InteropServices;
public class Win32 {
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
}
"@

function Set-EdgeForeground {
    $edgeProcs = Get-Process msedge -ErrorAction SilentlyContinue |
                 Where-Object { $_.MainWindowHandle -ne 0 }
    if (-not $edgeProcs) { return $false }
    $hwnd = $edgeProcs[0].MainWindowHandle
    [Win32]::ShowWindow($hwnd, 9) | Out-Null   # SW_RESTORE
    [Win32]::SetForegroundWindow($hwnd) | Out-Null
    Start-Sleep -Milliseconds 400
    return $true
}

# ---------------------------------------------------------------
# 4) Cerrar la pestaña más antigua (Ctrl+2 + Ctrl+W)
# ---------------------------------------------------------------
function Close-OldestTab {
    if (-not (Set-EdgeForeground)) { return }
    [System.Windows.Forms.SendKeys]::SendWait("^2")
    Start-Sleep -Milliseconds 300
    [System.Windows.Forms.SendKeys]::SendWait("^w")
    Start-Sleep -Milliseconds 400
}

# ---------------------------------------------------------------
# 5) Cerrar TODAS las pestañas una a una (Ctrl+W repetido)
#    Cierra desde la última hacia la primera para no alterar
#    los índices mientras se cierran.
# ---------------------------------------------------------------
function Close-AllTabs {
    param(
        [int]$MaxPestañas = 40,        # tope de seguridad para no hacer bucle infinito
        [int]$IntentosFallidosMax = 5  # si el proceso desaparece antes, paramos
    )

    for ($t = 0; $t -lt $MaxPestañas; $t++) {

        # ¿Sigue habiendo Edge vivo?
        $procs = Get-Process msedge -ErrorAction SilentlyContinue |
                 Where-Object { $_.MainWindowHandle -ne 0 }
        if (-not $procs) {
            Write-Log "  No quedan ventanas de Edge abiertas." "DarkGray"
            return
        }

        if (-not (Set-EdgeForeground)) { return }

        # Seleccionar la ÚLTIMA pestaña (Ctrl+9) y cerrarla (Ctrl+W)
        # En Edge, Ctrl+9 va a la última pestaña. Cerrar desde el final
        # evita re-indexar las anteriores.
        [System.Windows.Forms.SendKeys]::SendWait("^9")
        Start-Sleep -Milliseconds 250
        [System.Windows.Forms.SendKeys]::SendWait("^w")
        Start-Sleep -Milliseconds 500

        Write-Log ("  Cerrando pestaña... (quedan aprox. {0})" -f ($MaxPestañas - $t - 1)) "DarkGray"
    }
}

# ---------------------------------------------------------------
# 6) Programa principal
# ---------------------------------------------------------------
Write-Log "========== INICIO edge_streak ==========" "Cyan"
Write-Log "Duración total: $totalMinutes minutos" "Cyan"
Write-Log "Máx. pestañas simultáneas: $maxTabs" "Cyan"

$inicio = Get-Date
$fin    = $inicio.AddMinutes($totalMinutes)
Write-Log ("Hora de inicio: {0:HH:mm:ss}  |  Hora de cierre prevista: {1:HH:mm:ss}" -f $inicio, $fin) "Cyan"

# Abrir rewards en ventana nueva (primera pestaña)
Write-Log "Abriendo rewards (primera pestaña)..." "Cyan"
Start-Process -FilePath $edge -ArgumentList @($profileArg, "--new-window", $rewardsUrl) | Out-Null
Start-Sleep -Seconds 3

$openTabs = 1
$visited  = 0

# --------- Bucle de navegación ---------
while ((Get-Date) -lt $fin) {

    $restante = [int]($fin - (Get-Date)).TotalSeconds
    if ($restante -le 0) { break }

    # Si ya hay $maxTabs pestañas, cerrar la más antigua
    if ($openTabs -ge $maxTabs) {
        Write-Log "Límite de $maxTabs pestañas -> cerrando la más antigua..." "Yellow"
        Close-OldestTab
        $openTabs--
    }

    # URL aleatoria
    $url = $urlsPool[(Get-Random -Minimum 0 -Maximum $urlsPool.Count)]
    Write-Log ("[{0}] Abriendo: {1}  (pestañas: {2}, restante: {3} min)" -f `
        ($visited + 1), $url, ($openTabs + 1), [int](($fin - (Get-Date)).TotalMinutes)) "Green"

    Start-Process -FilePath $edge -ArgumentList @($profileArg, "--new-tab", $url) | Out-Null
    $openTabs++
    $visited++

    # Espera aleatoria, recortada al tiempo restante
    $wait = Get-Random -Minimum $minWait -Maximum $maxWait
    $restante = [int]($fin - (Get-Date)).TotalSeconds
    if ($wait -gt $restante) { $wait = [Math]::Max(1, $restante) }

    if ($wait -gt 0) {
        Write-Log ("    Esperando {0}s..." -f $wait) "DarkGray"
        Start-Sleep -Seconds $wait
    }
}

# ---------------------------------------------------------------
# 7) PASO NUEVO: cerrar TODAS las pestañas antes de cerrar Edge
# ---------------------------------------------------------------
Write-Log "Tiempo cumplido ($totalMinutes min). Cerrando TODAS las pestañas..." "Red"
Start-Sleep -Seconds 1

# Contamos las pestañas que el script cree tener abiertas (incluida rewards)
Write-Log ("Pestañas abiertas según el script: {0}" -f $openTabs) "Red"

# Dar un margen por si el usuario abrió más pestañas manualmente
$maxCierre = [Math]::Max($openTabs + 5, 15)
Close-AllTabs -MaxPestañas $maxCierre

# Verificación: ¿queda alguna ventana con pestañas?
$restantes = Get-Process msedge -ErrorAction SilentlyContinue |
             Where-Object { $_.MainWindowHandle -ne 0 }
if ($restantes) {
    Write-Log "Aún quedan ventanas de Edge; se cerrarán forzosamente." "Yellow"
} else {
    Write-Log "Todas las pestañas cerradas correctamente." "Green"
}

# ---------------------------------------------------------------
# 8) Cierre total del proceso Edge
# ---------------------------------------------------------------
Write-Log "Cerrando Edge por completo..." "Red"
Start-Sleep -Seconds 2

$procs = Get-Process msedge -ErrorAction SilentlyContinue
if ($procs) {
    $procs | Stop-Process -Force
    Write-Log ("Cerrados {0} procesos de msedge." -f $procs.Count) "Red"
} else {
    Write-Log "No había procesos de msedge en ejecución." "Red"
}

$duracionReal = [int]((Get-Date) - $inicio).TotalMinutes
Write-Log ("Duración real del script: {0} min  |  Webs visitadas: {1}" -f $duracionReal, $visited) "Cyan"
Write-Log "========== FIN edge_streak ==========" "Cyan"