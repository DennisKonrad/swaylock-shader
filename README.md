# swaylock-shader

A GLSL shader lockscreen for NixOS/Hyprland/Wayland. The NixOS flake logo bounces across the screen like a DVD screensaver, with two-tone blue coloring that rotates on each wall bounce.

## Features

- NixOS flake logo rendered as polygon SDF (signed distance field)
- Two-color rendering with correct overlap (painter's algorithm)
- Exact bounding-box bounce detection
- Color rotation on each wall bounce
- Randomized start direction
- Works across multiple monitors with different resolutions

## Requirements

- [swaylock-plugin](https://github.com/mstoeckl/swaylock-plugin)
- [shaderbg](https://git.sr.ht/~leon_plickat/shaderbg)

## Usage

```bash
./lock.sh
```

### Testing with glslViewer

```bash
nix-shell -p glslviewer --run "glslViewer dvd_bounce.frag -w 800 -h 600 --noncurses -I."
```

### Hyprland keybind example

```
bind = META, L, exec, /path/to/lock.sh
```

## Attribution

The NixOS logo by Simon Frankau, Tim Cuthbertson, and Daniel Baker (maintained by the [NixOS Marketing Team](https://github.com/NixOS/branding)) is licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The logo geometry in this shader is derived from the official SVG.

## License

This project is licensed under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). See [LICENSE](LICENSE) for details.
