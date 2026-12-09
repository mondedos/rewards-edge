# edge_streak

Script de PowerShell que automatiza la navegación por un conjunto de webs
(españolas e internacionales) en Microsoft Edge, con las siguientes
características:

- La **primera pestaña siempre es `rewards.bing.com`** y se mantiene abierta.
- El resto de webs se abren en **orden aleatorio**.
- **Nunca hay más de 10 pestañas simultáneas** (se cierra la más antigua).
- Edge permanece abierto **exactamente 52 minutos**.
- Al terminar, **cierra todas las pestañas** y luego **cierra Edge por completo**.
- Registra toda la actividad en un **log** en el escritorio.

> ⚠️ **Aviso**: Microsoft Rewards prohíbe la automatización en sus términos
> de uso. Este proyecto es una **demostración técnica** con fines educativos.
> Úsalo bajo tu responsabilidad.

---

## Índice de documentación

| Documento | Contenido |
|-----------|-----------|
| [INSTALL.md](INSTALL.md) | Requisitos, instalación y primer arranque |
| [USAGE.md](USAGE.md) | Cómo usarlo y cómo configurar cada parámetro |
| [SCRIPT_REFERENCE.md](SCRIPT_REFERENCE.md) | Referencia técnica: funciones, variables y flujo |
| [TROUBLESHOOTING.md](TROUBLESHOOTING.md) | Problemas frecuentes y soluciones |

---

## Inicio rápido

```powershell
# 1. Guarda el script como edge_streak.ps1
# 2. Permite la ejecución de scripts en esta sesión:
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass

# 3. Ejecútalo:
.\edge_streak.ps1
```

# Tarea programada EdgeStreak (Windows)

Documentación para crear, consultar, probar, desactivar y borrar la tarea programada que ejecuta el script `edge_streak.ps1` una vez al día.

> Todos los comandos están pensados para **PowerShell**. En CMD, la continuación de línea es `^`; en PowerShell es la tilde invertida (`` ` ``). Si pegas un comando de varias líneas con `^` en PowerShell, dará error.

---

## 1. Requisitos previos

- Script guardado en `C:\rpa\edge_streak.ps1`.
- Edge instalado en `C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe`.
- Cuenta de Microsoft iniciada en el perfil de Edge que se use (`Default` por defecto; compruébalo en `edge://version`).
- Sesión de usuario iniciada y **sin bloquear** a la hora de ejecución (Edge necesita escritorio interactivo).

Comprobar que el script existe:

```powershell
Test-Path C:\rpa\edge_streak.ps1
```

Si devuelve `False`, créalo:

```powershell
New-Item -ItemType Directory -Path C:\rpa -Force
notepad C:\rpa\edge_streak.ps1
```

---

## 2. Crear la tarea

### Opción A: una sola línea (sencilla)

```powershell
schtasks /Create /TN "EdgeStreak" /SC DAILY /ST 09:15 /TR "powershell -ExecutionPolicy Bypass -File C:\rpa\edge_streak.ps1" /RL LIMITED /IT /F
```

| Parámetro | Significado |
|-----------|-------------|
| `/TN` | Nombre de la tarea |
| `/SC DAILY` | Frecuencia diaria |
| `/ST 09:15` | Hora de ejecución |
| `/TR` | Comando que se ejecuta |
| `/RL LIMITED` | Permisos normales (sin elevar) |
| `/IT` | Solo se ejecuta con sesión interactiva iniciada |
| `/F` | Sobrescribe la tarea si ya existe |

### Opción B: con reintentos y ejecución perdida (recomendada)

```powershell
$action  = New-ScheduledTaskAction -Execute "powershell.exe" `
           -Argument "-ExecutionPolicy Bypass -File C:\rpa\edge_streak.ps1"
$trigger = New-ScheduledTaskTrigger -Daily -At 09:15
$settings = New-ScheduledTaskSettingsSet -StartWhenAvailable `
           -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 10) `
           -RunOnlyIfNetworkAvailable
$principal = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" `
           -LogonType Interactive
Register-ScheduledTask -TaskName "EdgeStreak" -Action $action -Trigger $trigger `
           -Settings $settings -Principal $principal -Force
```

Qué añade respecto a la opción A:

- `-StartWhenAvailable`: si el servidor estaba apagado a la hora prevista, la tarea se ejecuta en cuanto sea posible.
- `-RestartCount 3 -RestartInterval 10 min`: reintenta hasta 3 veces si falla.
- `-RunOnlyIfNetworkAvailable`: espera a que haya red.

---

## 3. Ver las tareas programadas

**Solo la tarea EdgeStreak:**

```powershell
Get-ScheduledTask -TaskName "EdgeStreak"
```

**Todas las tareas:**

```powershell
Get-ScheduledTask | Select-Object TaskName, State, TaskPath
```

**Solo las creadas por ti (no las de Windows):**

```powershell
Get-ScheduledTask | Where-Object { $_.TaskPath -eq "\" } | Select-Object TaskName, State
```

**Última y próxima ejecución, y resultado:**

```powershell
Get-ScheduledTask -TaskName "EdgeStreak" | Get-ScheduledTaskInfo
```

Campos importantes: `LastRunTime`, `NextRunTime`, `LastTaskResult`.

**Interfaz gráfica:** `Win + R` → `taskschd.msc` → *Biblioteca del Programador de tareas* → `EdgeStreak`.

### Códigos habituales de `LastTaskResult`

| Código | Significado |
|--------|-------------|
| `0` | Terminó correctamente |
| `267009` (0x41301) | Se está ejecutando todavía |
| `267011` (0x41303) | Nunca se ha ejecutado |
| `2147942402` (0x80070002) | No encuentra el archivo (revisar ruta del script) |
| `2147750687` (0x8004131F) | Ya había una instancia en ejecución |

---

## 4. Probar la tarea

**1. Probar el script directamente** (comprueba solo el script):

```powershell
powershell -ExecutionPolicy Bypass -File C:\rpa\edge_streak.ps1
```

**2. Lanzar la tarea programada ahora mismo** (comprueba tarea, usuario y permisos):

```powershell
Start-ScheduledTask -TaskName "EdgeStreak"
```

**3. Ver el resultado:**

```powershell
Get-ScheduledTask -TaskName "EdgeStreak" | Get-ScheduledTaskInfo
```

**4. Probar el disparador con una hora cercana** (dentro de 3 minutos):

```powershell
$t = (Get-Date).AddMinutes(3)
Set-ScheduledTask -TaskName "EdgeStreak" -Trigger (New-ScheduledTaskTrigger -Daily -At $t)
```

Cuando compruebes que funciona, vuelve a la hora definitiva:

```powershell
Set-ScheduledTask -TaskName "EdgeStreak" -Trigger (New-ScheduledTaskTrigger -Daily -At 09:15)
```

**5. Historial:** en `taskschd.msc`, selecciona la tarea y abre la pestaña *Historial*. Si está desactivado, actívalo con *Habilitar el historial de todas las tareas* en el panel derecho.

### Problemas típicos

- **Resultado `0` pero no se ve Edge:** la tarea se ejecutó en otra sesión. Comprueba que el usuario de la tarea es el mismo con el que tienes la sesión abierta (en RDP, desconecta sin cerrar sesión).
- **No se ejecuta tras un reinicio:** hasta que alguien inicie sesión, la tarea no corre. Una solución es configurar inicio de sesión automático (Sysinternals Autologon).
- **Edge se abre pero no cargan las páginas:** no había red en ese momento.

---

## 5. Desactivar la tarea (temporalmente)

```powershell
Disable-ScheduledTask -TaskName "EdgeStreak"
```

Reactivarla:

```powershell
Enable-ScheduledTask -TaskName "EdgeStreak"
```

Comprobar el estado (`Ready` = activa, `Disabled` = desactivada):

```powershell
Get-ScheduledTask -TaskName "EdgeStreak" | Select-Object TaskName, State
```

---

## 6. Borrar la tarea (definitivamente)

```powershell
Unregister-ScheduledTask -TaskName "EdgeStreak" -Confirm:$false
```

Si la creaste con `schtasks`, también vale:

```powershell
schtasks /Delete /TN "EdgeStreak" /F
```

Comprobar que ya no existe (debe dar error de "no se encuentra"):

```powershell
Get-ScheduledTask -TaskName "EdgeStreak"
```

Opcionalmente, borrar también los archivos:

```powershell
Remove-Item C:\rpa\edge_streak.ps1
```

---

## 7. Resumen rápido

| Acción | Comando |
|--------|---------|
| Crear | `schtasks /Create /TN "EdgeStreak" /SC DAILY /ST 09:15 /TR "powershell -ExecutionPolicy Bypass -File C:\rpa\edge_streak.ps1" /RL LIMITED /IT /F` |
| Ver | `Get-ScheduledTask -TaskName "EdgeStreak"` |
| Ver info de ejecución | `Get-ScheduledTask -TaskName "EdgeStreak" \| Get-ScheduledTaskInfo` |
| Ejecutar ahora | `Start-ScheduledTask -TaskName "EdgeStreak"` |
| Desactivar | `Disable-ScheduledTask -TaskName "EdgeStreak"` |
| Activar | `Enable-ScheduledTask -TaskName "EdgeStreak"` |
| Borrar | `Unregister-ScheduledTask -TaskName "EdgeStreak" -Confirm:$false` |

---

## Nota sobre los términos de uso

Microsoft puede considerar automatizar la actividad de Rewards o de uso de Edge como una infracción de sus términos, con posible suspensión de la cuenta o anulación de puntos. Conviene usar una cuenta que no sea crítica (Outlook, Xbox, Microsoft 365) y tener configurada la recuperación de cuenta.