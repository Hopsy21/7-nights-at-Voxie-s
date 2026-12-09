# 7 Nights at Voxie's

Hororová série z kostičkového světa herny **Voxie's Fun Factory**, inspirovaná FNAF. Všechny díly jsou v **Godot 4.3** (renderer *Compatibility*, Android).

| Složka | Hra | Verze |
|---|---|---|
| `NaV0_Original_HTML/` | Night at Voxie's – úplně první verze (jeden HTML soubor, stačí otevřít v prohlížeči) | MVP |
| `NaV1/` | 7 Night's at Voxie's 1 | 3.0.0 |
| `NaV2/` | 7 Night's at Voxie's 2 | 2.7.0 |
| `NaV3/` | 7 Night's at Voxie's 3 – Frights & Hides | 1.1.0 |
| `NaV4/` | 7 Night's at Voxie's 4 – Nightmare | 1.0.0 |

Staré hudby z menu jsou ve složce `archived/`.

Příběh a časová osa celé série: [`LORE.md`](LORE.md).

## Sestavení APK
```
godot --headless --path NaV4 --import
godot --headless --path NaV4 --export-debug "Android" export/NightAtVoxies4.apk
```

## Modely
Modely (`models/*.glb`) jsou součástí repozitáře. Některé vyrábějí nástroje ve složkách `tools/` (např. `tools/ema_house.gd`, `tools/nightmares.gd`, `tools/hare.gd`):
```
godot --path NaV4 -s tools/ema_house.gd
```

## Modely a textury
Všechny modely a textury jsou v repozitáři (obnovené z APK verzí NaV1 3.0.0, NaV2 2.7.0, NaV3 1.1.0 a NaV4 1.0.0), včetně textur Cocoy a plyšové Cocoy v `NaV4/models/`.
