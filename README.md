# golfdemo

Golf 2D lateral para Roblox (estilo Golf Blitz): arrastra para disparar, preview con rebotes, cámara que sigue la bola, pan con clic derecho.

## Requisitos

- [Roblox Studio](https://create.roblox.com/)
- [Rojo](https://rojo.space/) 7.x (incluido vía Aftman: `aftman install`)

## Ejecutar

```bash
aftman install
rojo serve
```

En Studio: conecta el plugin Rojo y pulsa **Play** (F5).

El hoyo `Hole01` se genera automáticamente al iniciar el servidor (suelo, rampa, paredes, spawn y cup).

## Controles

| Acción | Input |
|--------|--------|
| Apuntar / disparar | Arrastra desde cerca de la bola (clic izquierdo o un dedo) |
| Mover cámara | Mantén clic derecho y arrastra (vuelve a centrarse al soltar) |
| Reintentar | Botón tras completar el hoyo |

## Estructura

- `src/shared` — constantes, predictor de trayectoria
- `src/server` — física de la bola, hoyo, tepeo, golpes
- `src/client` — input, cámara, UI, preview visual

## Build offline

```bash
rojo build -o golfdemo.rbxlx
```
