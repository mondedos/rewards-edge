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