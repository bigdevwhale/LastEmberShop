<div align="center">

<img src="docs/logo.png" width="96" alt="The Last Ember Shop" />

# The Last Ember Shop

### A story match-three: carry the last live coals to towns where the hearths went out

[Website](https://bigdevwhale.github.io/stillcraft/apps/lastember/) · [Download APK](https://github.com/bigdevwhale/LastEmberShop/releases/latest/download/LastEmberShop.apk) · [Русский](README.ru.md) · [Changelog](CHANGELOG.md)

</div>

The sun stopped rising. Mara, a lamp mender, keeps live coals in her shop on the back of Mallow, a giant tortoise. When a town's last hearth goes cold, people listen for the tortoise. Guards stand at every gate, and you get past them on a 7×7 board.

No ads, no purchases, no internet.

<p align="center">
<img src="docs/screenshots/en/2-battle.png" width="200" alt="A fight with the Bell Keeper">
<img src="docs/screenshots/en/3-road.png" width="200" alt="The road atlas">
<img src="docs/screenshots/en/4-relics.png" width="200" alt="The relic drawer">
</p>

## How it plays

- **Coals hit, shields hold, leaves heal.** Drops charge Mara's tool and gears buy supplies at the forge. Only coals hurt the guard, so every move is a choice.
- **Strikes are announced.** Every guard shows how hard it will hit and in how many moves. Every third strike is heavy, half as strong again. Once a road a deadly strike leaves Mara on 1 health: that is the last ember. Each road guard also has a tell: gather three drops to cool the rook's beak, make a special tile to put the owl off its beat.
- **Eight towns, eight rules.** A bell that strikes whole rows, vines, tides that change where tiles fall, ice, fragile mail, beacons lit in order, a drum to outlast and the seals on the glass dome.
- **A run.** Five stops a road: forks, a bakery, a ferry, the forge, a relic drawer and the gate. 16 relics change how you play: return blocked damage, chain cascades, burn the foe with spare healing.
- **The workshop and the counter.** Wax from every win repairs tools and buys upgrades. After every road three townsfolk come to the counter, and leftover coins buy wax and supplies for the next one. A lantern lights up on the awning for every town that gets its fire back.
- **The story.** A prologue about the night that never ended, a scene at every town's gate, guards who speak before and after the fight, letters from the towns, Mara's memories of Jan, two choices along the way and two endings with an epilogue, then the endless road.
- **Three difficulties.** Hearth, Road and Storm, switchable in the pause menu.
- **Music.** One quiet loop for the road and the shop, another for fights. Switch it off in the pause menu.
- **Light and dark.** A paper sketchbook by day and a night theme, following the phone or set in the pause menu.

## Build

Godot 4.5 (GL Compatibility). Open the folder in the editor, or run the checks headless:

```
godot --headless --path . -s tests/rules.gd      # board and rules
godot --headless --path . -s tests/campaign.gd   # a bot plays all 24 roads
godot --headless --path . -s tests/balance.gd    # fight tension per difficulty
```

Export with the Android preset in `export_presets.cfg`.

## License

MIT. Fonts: Kurale and Literata (SIL OFL). Pictures were painted with the help of a neural network. The music is synthesised by `tools/make_music.py`.
