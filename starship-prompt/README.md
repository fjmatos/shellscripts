# starship-prompt

Script para dejar el prompt de la terminal con este estilo usando [Starship](https://starship.rs):

```
usuario in ~/proyecto on  main via ⬢ v24.16.0
➜
```

## Uso rápido

```bash
curl -fsSL https://raw.githubusercontent.com/fjmatos/shellscripts/main/starship-prompt/setup-starship.sh | bash
```

O descargándolo:

```bash
chmod +x setup-starship.sh
./setup-starship.sh
```

## Qué hace

1. Instala **JetBrains Mono Nerd Font** en `~/.local/share/fonts` (en WSL solo avisa: la fuente hay que instalarla en Windows y elegirla en Windows Terminal).
2. Instala **Starship** en `~/.local/bin` si no está (sin sudo).
3. Escribe `~/.config/starship.toml` (si ya existía, hace copia `.bak.<fecha>`).
4. Añade la línea de init al rc del shell (`~/.bashrc`, `~/.zshrc` o `config.fish`). Es idempotente.

## Opciones

| Opción | Efecto |
|---|---|
| `--no-font` | No instala la Nerd Font |
| `--shell bash\|zsh\|fish` | Fuerza el shell (por defecto, el de `$SHELL`) |
| `--uninstall` | Quita el bloque de init del rc del shell |
| `NERD_FONT=FiraCode ./setup-starship.sh` | Otra Nerd Font |

## Detalles del prompt

- Usuario siempre visible (amarillo; rojo si eres root), hostname solo por SSH.
- Directorio en cian, truncado a la raíz del repo git.
- Rama git en morado + estado, versión de Node/Python/Go/Rust cuando aplica.
- Duración del comando si tarda más de 2 s.
- `➜` blanco si el último comando fue bien, rojo si falló.
- Contexto de Kubernetes desactivado por defecto (`[kubernetes] disabled = false` para activarlo).
