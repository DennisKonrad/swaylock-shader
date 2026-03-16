#!/usr/bin/env bash
# NixOS Flake DVD Bounce Lockscreen
# Requires: swaylock-plugin, shaderbg
#
# Usage: ./lock.sh

SHADER_DIR="$(cd "$(dirname "$0")" && pwd)"

exec swaylock-plugin \
    --command "shaderbg '*' ${SHADER_DIR}/dvd_bounce.glsl"
