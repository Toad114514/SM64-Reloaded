# SM64 Reloaded (but sm64iquedx Supported

SM64 Reloaded is an UHD texture pack for GLideN64, rt64, Dolphin, sm64ex (including forks), Ghostship and Jabo.

This Fork added Super Mario 64 Co-op Deluxe (with sm64iquedx patch) Support

> [!IMPORTANT]
> Release files can be found over at [GitHub Releases](https://github.com/Toad114514/SM64-Reloaded/releases/latest).

![](/sm64-reloaded.jpg)



## Porting scripts

> [!Tip]
> This repository contains scripts for automated porting of textures to supported platforms. They require bash v4 and a native Linux environment. On Windows, it is recommended to use WSL2 from within the `wsl.localhost` file system. The scripts will also work using MSYS2, but file operations are going to run much slower. Currently available are `dolphin.sh`, `ghostship.sh`, `jabo.sh` and `sm64ex.sh`.

Make script executable and run it:

```
chmod u+x dolphin.sh
```

```
./dolphin.sh
```

Ported files will be available inside `_build`.


## sm64ex

> [!IMPORTANT]
> Depending on the fork used, it's required to build with `EXTERNAL_DATA=1`.

Supported are sm64ex and most forks based on it such as sm64rt (DDS recommended) and render96ex. The textures can be read from a `.zip` file that sits inside the `build/us_pc/res` directory next to `base.zip`. It is also possible to be unpacked, following the same folder structure as the one inside `base.zip`.

> [!NOTE]
> For sm64coopdx, the pack goes into `dynos/packs`, with a directory such as `dynos/packs/SM64 Reloaded` containing the folders `actors`, `levels` and `textures`.

## sm64coopdx +sm64iquedx Patch

Based on sm64ex port, but it will generate iQue Font and HUD Characters first

> [!NOTE]
> the pack goes into `dynos/packs`, with a directory such as `dynos/packs/SM64 Reloaded` containing the folders `actors`, `levels` `sm64iquedx` and `textures`.


## Credits

Upstream Repo:
- [GhostlyDark/SM64-Reloaded](https://github.com/GhostlyDark/SM64-Reloaded)

Texture packs:

- [Fanfreluche's Fan Font](https://github.com/Fanfreluche/SUPERMARIO64-hires-texture-pack)
- [Hypatia's Hi-Res Wind Waker (Termina Invasion)](https://onthegreatsea.tumblr.com/DOWNLOADS)
- [Mollymutt's Super Mario 64](https://emulationking.com/mollymutts-super-mario-64-retexture)
- [MU-TH-UR's Super Mario 64](https://emulationking.com/mu-th-urs-super-mario-64-texture-pack)
- [Nerrel's MM N64HD (Termina Invasion)](http://www.emutalk.net/threads/56677-Majora-s-Mask-N64HD-Project)
- [p3st's Texture Pack](https://github.com/p3st-textures/p3st-Texture_pack)
- [Poke Headroom's Render96 HD Texture Pack](https://github.com/pokeheadroom/RENDER96-HD-TEXTURE-PACK)
- [SM64 Redrawn](https://github.com/TechieAndroid/sm64redrawn)
- [Super Mario 64 - Plumbers Unite Edition (by Roovahlees & Teaufou)](http://www.emutalk.net/threads/57431-Super-Mario-64-Plumbers-Unite-Edition)

General assets:

- Icon: [Bomb (Termina Invasion)](https://www.svgrepo.com/svg/422654/bomb)
- Icon: [Clock (Italian translation)](https://www.mariowiki.com/File:Plus_Clock_Artwork_-_Super_Mario_3D_World.png)
- Icon: [Link Head (Termina Invasion)](https://cults3d.com/de/modell-3d/haus/link-the-legend-of-zelda-2d)
- Icon: [Majora's Mask Clock (Termina Invasion)](http://thecwaftyblog.blogspot.com/2014/08/tutorial-tuesday-majoras-mask-clock.html)
- Icon: [Ocarina (Termina Invasion)](https://www.svgrepo.com/svg/240626/ocarina)
- Icon: [Triforce (Termina Invasion)](https://www.svgrepo.com/svg/323529/triforce)
- Painting: [Jolly Roger Bay](https://www.deviantart.com/rs200groupb/art/Jolly-Roger-Bay-238446343)

Contributors:

- **Admentus:** Technical assistance
- **James:** Rupee object (Termina Invasion)
- **Matteoki:** Wii Home Menu textures
- **michaeltung:** Grindel texture
- **Rulesless:** Italian textures
- **turpinator:** Link icon (Termina Invasion)
- **WARIO:** iQue textures
- **Zack:** Toad icon (sm64coopdx)
