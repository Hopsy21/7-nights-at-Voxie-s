# 7 Nights at Voxie's

Hororová série z kostičkového světa herny **Voxie's Fun Factory**, inspirovaná FNAF. Všechny díly jsou v **Godot 4.3** (renderer *Compatibility*, Android).

| Složka | Hra | Verze |
|---|---|---|
| `NaV1_Remastered/` | Night at Voxie's 1 Remastered | 3.0.0 |
| `NaV2_Remastered/` | Night at Voxie's 2 Remastered | 2.7.0 |
| `NaV3_Frights_and_Hides/` | Night at Voxie's 3 – Frights & Hides | 1.1.0 |
| `NaV4_Nightmare/` | Night at Voxie's 4 – Nightmare | 1.0.0 |

Příběh a časová osa celé série: [`LORE.md`](LORE.md).

## Sestavení APK
```
godot --headless --path NaV4_Nightmare --import
godot --headless --path NaV4_Nightmare --export-debug "Android" export/NightAtVoxies4.apk
```

## Modely
Modely (`models/*.glb`) jsou součástí repozitáře. Některé vyrábějí nástroje ve složkách `tools/` (např. `tools/ema_house.gd`, `tools/nightmares.gd`, `tools/hare.gd`):
```
godot --path NaV4_Nightmare -s tools/ema_house.gd
```

## Stav obnovy
Část modelů (mapy a postavy z původních Remasterů 1 a 2, Cocoa z Dandy's World) se obnovuje z APK původních her.
