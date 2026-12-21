# CANONE — versione Godot

Porting del gioco su Godot 4.6 (GDScript) per l'uscita su Steam. Piano completo in [docs/plan/godot-porting.md](../docs/plan/godot-porting.md).

## Aprire il progetto

1. Avvia l'editor Godot 4.6.2.
2. Scegli *Importa*, poi seleziona `godot/project.godot`.
3. Premi **F5** per avviare il gioco.

## Dati e arte dalla versione TS

Dalla radice del repo, dopo una modifica a `src/data` o all'arte:

```powershell
npm run export-data
```

Fanno eccezione i dati che ormai vivono solo in Godot: reliquie, Timbri e Forme (`relics.json`), sblocchi e pacchetti (`unlocks.json`), eventi, economia e i loro testi in `i18n_*.json`. Da quando i doni sono diventati oggetti (`docs/plan/doni-in-oggetti.md`) non vanno più riesportati da TS: si modificano direttamente in `godot/data/json/`. `boons.json` non esiste più. Le icone degli oggetti vengono da `art/aseprite/items.lua`, i costumi (anche quelli delle Forme) da `art/aseprite/costumes.lua`; si rigenerano con Aseprite senza finestra, per esempio `aseprite.exe -b --script art/aseprite/items.lua`.

```powershell
npm run bake-art
```

## Verifica a vista

Senza argomenti il gioco parte dallo splash e dal menu. Dopo `--` accetta:

- una run diretta, senza menu né salvataggi: `seed=XXXX`, `weapon=arco`, `biome=0..4`, `boss`, `room=shop` (oppure `event`, `secret`, `elite`), `choice=archi`, `bot` (gioca da solo);
- con `boss`, per verificare un boss preciso: `bossid=organaro`, `bosshp=0.5` (vita in frazione: fa scattare le fasi), `bossatk=tastiera` (salta le trasformazioni e forza quell'attacco);
- la schermata iniziale: `screen=splash`, con `press=<n>` per premere il tasto al frame n (arte da `art/aseprite/title.lua`, inno e colpo bilanciati da `art/audio/title_audio.py`);
- una schermata: `screen=title` (oppure `options`, `controls`, `challenges`, `save`, `setup`, `seedrun`, `heat`, `codex` con `cat=0..5`, `hub`, `talk` con `npc=liutaio`, `organ`, `pause`, `encore`, `summary`, `epilogue`);
- `demo` (un profilo con progressi, mai salvato), `profile=user://altro.json`, `lang=en`, `pad` (aiuti del gamepad);
- mappa esplorabile (`docs/plan/mappa-esplorabile.md`): `explore=<n>` attraversa da sola n porte (sempre la prima; minimappa piena), `door` porta nell'ultima stanza aperta, pulita, con le porte da scegliere e le icone del loro tipo, `serrature=<n>` va davanti a una porta chiusa a chiave con n chiavi, `resti=<n>` pulisce e attraversa n stanze lasciando tutto a terra (icone degli oggetti rimasti), `pausa` apre la pausa con la mappa del bioma, `pausa=oggetti` la sezione Oggetti (`sel=<n>` sceglie la casella; con `relics=` e `partitura=` la si riempie) (es. `seed=MAPPA3 explore=3 door`);
- `shot=<file.png> frames=<n>`: salva uno screenshot ed esce.

Il profilo sta in `user://profile.json` e la run a metà in `user://run.json` (su Windows `%APPDATA%\Godot\app_userdata\CANONE`).

```powershell
& "$env:USERPROFILE\Desktop\Godot_v4.6.2-stable_win64.exe\Godot_v4.6.2-stable_win64_console.exe" --path . -- seed=NAVATA1 bot shot=shot.png frames=420
```

```powershell
& "$env:USERPROFILE\Desktop\Godot_v4.6.2-stable_win64.exe\Godot_v4.6.2-stable_win64_console.exe" --path . -- demo screen=codex cat=3 shot=codex.png frames=60
```

Per vedere i costumi delle reliquie, `relics=` veste l'eroe già dall'inizio (con `char=` per cambiare eroe). Tre oggetti dello stesso Timbro danno la Forma, col suo costume e l'aura piena (es. `relics=squillo,fiammata,rogo` per la Fanfara degli Ottoni):

```powershell
& "$env:USERPROFILE\Desktop\Godot_v4.6.2-stable_win64.exe\Godot_v4.6.2-stable_win64_console.exe" --path . -- seed=NAVATA1 char=campanaro relics=corona,lente,campanello,vetrata,coro_infinito shot=costumi.png frames=90
```

## Test

I test girano senza finestra e confrontano il codice GDScript con la versione TypeScript.

1. Dalla radice del repo, rigenera i vettori di confronto (solo se cambia il codice TS di riferimento):

   ```powershell
   npm run golden
   ```

2. Dalla cartella `godot/`, avvia i test (il percorso è quello dell'editor sul Desktop):

   ```powershell
   & "$env:USERPROFILE\Desktop\Godot_v4.6.2-stable_win64.exe\Godot_v4.6.2-stable_win64_console.exe" --headless --path . -s res://tests/run_tests.gd
   ```

Ogni metodo `test_*` dei file `tests/test_*.gd` è un test; un errore di script durante un test lo fa fallire. Il codice d'uscita è 0 se passano tutti. Con `-- only=relics` si esegue un solo file (`tests/test_relics.gd`).

- `test_rng`, `test_replay`: confronto con i vettori TS (`golden/`). `test_map` controlla le regole della mappa esplorabile (porte che si chiudono, tipi unici che spariscono, Anticamera, mini-boss, stanze grandi) e confronta con `golden/maps_gd.json` la mappa esplorata con una regola fissa (sempre la prima porta).
- **Strada A, dai doni in poi** (`docs/plan/doni-in-oggetti.md`): i doni sono diventati reliquie, quindi ricompense, negozio e reliquie non coincidono più con TS. `test_runs` e `test_configs` confrontano con i vettori registrati da Godot (`golden/runs_gd.json`, `golden/configs_gd.json`) dal tick 0 (`GD_FROM`). `test_builds` gioca una run a copione per ogni reliquia e Partitura e la confronta con `golden/builds_gd.json`. Con la mappa esplorabile (`docs/plan/mappa-esplorabile.md`) anche `golden/maps_gd.json` è di Godot. Tutti si rigenerano insieme, apposta, quando si cambiano di proposito oggetti, boss, stanze o simulazione: `--headless --path . -s res://tests/gen_runs_gd.gd`. Prima di rigenerarli, controllare che le differenze siano volute.
- `test_timbri`: Timbri come famiglie di oggetti, Forme a tre oggetti, stanze e banco del Timbro, Duetti, aura, e la regola "ogni oggetto che premia uno stato lo applica".
- Boss rifatti in Godot (`data/json/bosses_gd.json`, vedi `docs/plan/boss-redesign.md`): rientrano nei vettori Godot qui sopra. Si rigenera con lo stesso `gen_runs_gd.gd`. L'arte dei boss rifatti viene da `art/aseprite/<id>.lua` (es. `organaro.lua`).
- Stanze rifatte in Godot (`data/json/rooms_gd.json`, vedi `docs/plan/navata-art.md` §11): panche e sarcofagi come file di cerchi. Stesso criterio dei boss rifatti: `test_runs` e `test_configs` confrontano con TS fino al primo tick in una di queste stanze (`World.gd_room`), poi con i vettori di Godot; `test_replay` confronta solo fino a lì. Se cambiano le stanze, si rigenera con lo stesso `gen_runs_gd.gd`. L'arte dell'ambiente della Navata viene da `art/aseprite/navata_env.lua`.
- `test_weapons`, `test_effects`, `test_statuses`, `test_relics`, `test_synergies`, `test_bosses`: porting dei test di comportamento di `tests/*.test.ts`, con gli aiuti di `sim_case.gd`.
- `test_meta`, `test_configs`: profilo, sblocchi, codici run, sfide, dialoghi e tasti (`golden/meta.json`), e run con Contrappunto, mutatori, personaggi e Arrangiamenti (`golden/configs.json`). Si rigenerano da soli con `GOLDEN_ONLY=meta npm run golden` (oppure `configs`).
- `test_endgame`: Contrappunto, Da capo, run salvata a metà.
- `test_profile`: porting di `profile.test.ts` (salvataggio, migrazioni, Sagrato, dialoghi, sblocchi, personaggi, Arrangiamenti).
- `test_audio`: sintetizzatore, mixer a canali, cache degli effetti, note della musica preparate e una run che suona come `fx.ts`.
- `test_costumes`: aspetto dell'eroe secondo la build (costume per slot, scintille delle reliquie scoperte, costumi delle Forme) e coerenza delle strisce generate da `art/aseprite/costumes.lua`.
- `test_app`: la regia dei menu senza finestra (Sagrato, stazioni, Leggio, Continua, abbandono, Oggetti in pausa, Opzioni, Comandi, Organo) e la navigazione con tasti veri. Usa file di prova propri, non tocca il tuo profilo.

## Simulazioni del bot

Come `npm run sim`, con gli stessi seed: i due report si confrontano riga per riga.

```powershell
& "$env:USERPROFILE\Desktop\Godot_v4.6.2-stable_win64.exe\Godot_v4.6.2-stable_win64_console.exe" --headless --path . -s res://tools/sim.gd -- runs=40
```

## Esportare per Windows

Serve una sola volta: nell'editor, *Editor → Gestisci modelli di esportazione → Scarica e installa*.

Poi, dalla cartella `godot/`:

```powershell
& "$env:USERPROFILE\Desktop\Godot_v4.6.2-stable_win64.exe\Godot_v4.6.2-stable_win64_console.exe" --headless --path . --export-release Windows build/windows/CANONE.exe
```

## Struttura

| Cartella | Contenuto |
|---|---|
| `core/` | RNG, matematica, tuning, azioni di input. Porting 1:1 dalla versione TS. `synth.gd` e `audio_engine.gd`: effetti sintetizzati come in `audio.ts`, in cache, sul mixer Musica/Effetti → Mix → Master con compressore. |
| `sim/` | Simulazione deterministica, senza nodi: World, sistemi, armi, mappa, direttore, inventario. |
| `data/json/` | Dati di gioco esportati da `src/data` con `npm run export-data`. |
| `view/` | Resa in pixel art a 480×270: `world_view.gd` (porting di render.ts, Sagrato compreso), `fx.gd`, `pixel_art.gd` (atlanti e font), `splash_scene.gd` (la cattedrale della schermata iniziale e dei menu), `music.gd` (musica adattiva guidata dai battiti). |
| `game/` | Scena principale `app.tscn` (`app.gd`: menu, Sagrato, run, pausa, riepilogo), il gioco (`game.gd`), input, HUD e pannelli; `ui/` ha voci e schermate dei menu e il filtro per il daltonismo. |
| `meta/` | Profilo, sblocchi, codici run, sfide, dialoghi, run salvata: porting di `src/meta`. |
| `assets/art/` | Pixel art cotta dal codice TS con `npm run bake-art` (sprite, boss, oggetti, glifi). |
| `tests/` | Runner headless, test e `golden/` (vettori generati da `npm run golden`). |
