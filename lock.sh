#!/usr/bin/env bash
# NixOS Flake DVD Bounce Lockscreen
# Requires: swaylock-plugin, shaderbg
#
# Usage: ./lock.sh [--glossy] [--fireworks]
#   --glossy     Enable permanent glossy/shiny effect on the logo
#   --fireworks  Enable fireworks effect on corner hits

SHADER_DIR="$(cd "$(dirname "$0")" && pwd)"
SHADER_SRC="${SHADER_DIR}/dvd_bounce.glsl"
GLOSSY=""
FIREWORKS=""

for arg in "$@"; do
    case "$arg" in
        --glossy) GLOSSY=1 ;;
        --fireworks) FIREWORKS=1 ;;
    esac
done

# Generate random seed for direction randomization (0.0 - 1.0)
SEED=$(awk 'BEGIN{srand(); printf "%.6f", rand()}')

TMPSHADER=$(mktemp /tmp/dvd_bounce.XXXXXX.glsl)
trap 'rm -f "$TMPSHADER"' EXIT

echo "#define RANDOM_SEED ${SEED}" > "$TMPSHADER"
[ -n "$GLOSSY" ] && echo '#define GLOSSY_ALWAYS' >> "$TMPSHADER"
[ -n "$FIREWORKS" ] && echo '#define FIREWORKS_ENABLED' >> "$TMPSHADER"
cat "$SHADER_SRC" >> "$TMPSHADER"

exec swaylock-plugin \
    --command "shaderbg '*' ${TMPSHADER}"
