# mp_halftime

Plugin de SourceMod para Counter-Strike: Source que implementa `mp_halftime` para cambiar de lado y reiniciar la economía/equipo al llegar al descanso.

Basado en el plugin original de GabenNewell (Bad Kitty):
https://forums.alliedmods.net/showthread.php?t=241716

## Cambios de esta versión

- Código migrado a sintaxis transicional de SourcePawn para SourceMod 1.12.
- Se usa `SetEntProp` con propiedades con nombre en lugar de offsets directos de `FindSendPropOffs`.
- Se corrige el crash en el motor CS:S actual (build `11345315`) causado por los offsets de gamedata de `CS_GetTeamScore` / `CS_SetTeamScore`.
- El cambio de lado se realiza en `round_start`, se intercambian los marcadores de equipo y se fuerza el respawn de los jugadores para darles el equipo inicial.
- Se soporta el descanso tanto por `mp_maxrounds` como por `mp_timelimit` (lo que ocurra primero).

## Requisito importante: gamedata de SourceMod

En el servidor de producción, el motor actualizado de CS:S cambió el código de `CCSGameRules::CheckWinLimit`. Los offsets de gamedata de Linux 32-bit deben ser:

- `CTTeamScoreOffset`: `40` (antes `27`)
- `TTeamScoreOffset`: `51` (antes `38`)

Archivo:
`addons/sourcemod/gamedata/sm-cstrike.games/game.css.txt`

Como el Auto Updater de SourceMod puede sobrescribir ese archivo con los valores antiguos, en el servidor se dejó:

```cfg
"DisableAutoUpdate" "yes"
```

en `addons/sourcemod/configs/core.cfg`. Al actualizar SourceMod manualmente, revisar si los offsets siguen siendo necesarios o ya vienen corregidos aguas arriba. Los offsets `linux64` no se tocaron porque el servidor usa el binario de 32 bits.

## ConVars

- `mp_halftime [0/1]`: activa o desactiva el cambio de lado en el descanso.

## Compilación

Con SourceMod 1.12:

```bash
spcomp -i <ruta>/addons/sourcemod/scripting/include -o mp_halftime.smx mp_halftime.sp
```

## Pruebas realizadas

- Arranque del servidor con SourceMod 1.12.0.7266 y MetaMod 1.12.0-dev+1231 sin crash en `round_start`.
- Prueba funcional con `mp_maxrounds 2` y bots:
  - `Halftime swap: T 1 <-> CT 0`
  - Los jugadores cambiaron de equipo y el servidor permaneció estable.
