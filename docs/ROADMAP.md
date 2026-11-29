# Roadmap

Each playable step gets its own branch and PR. The PR that finishes an item ticks its box here.

## Milestone 0 - Setup

- [x] Private GitHub repo from the template, Git LFS installed (`git lfs install`)
- [x] Godot project created in `game/`, Godot AI plugin connected to Claude Code
- [ ] `CLAUDE.md` filled in: game summary, rules that shape code, architecture
- [ ] Game concept in `docs/GDD.md` (pitch, pillars, core loop)

## Milestone 1 - Greybox prototype (prove the core is fun)

Plain colored shapes, no art.

- [ ] Project setup: name, renderer, base resolution, scaling and filtering, input map
- [ ] Core mechanic
- [ ] Live tuning panel for balance values (debug builds only)
- [ ] Win and lose conditions, end screens with restart
- [ ] Sound effects (see `docs/AUDIO.md`)

## Milestone 2 - Art and juice

- [ ] Art (see `docs/ART.md`)
- [ ] Game feel: squash and stretch, hit pause, screen shake
- [ ] Music
- [ ] HUD and title screen
- [ ] Export for the first platform
