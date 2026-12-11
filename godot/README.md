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

```powershell
npm run bake-art
```

## Verifica a vista

Senza argomenti il gioco parte dallo splash e dal menu. Dopo `--` accetta:

- una run diretta, senza menu né salvataggi: `seed=XXXX`, `weapon=arco`, `biome=0..4`, `boss`, `room=shop` (oppure `event`, `secret`, `elite`), `choice=archi`, `bot` (gioca da solo);
- una schermata: `screen=title` (oppure `options`, `controls`, `challenges`, `save`, `setup`, `seedrun`, `heat`, `codex` con `cat=0..5`, `hub`, `talk` con `npc=liutaio`, `organ`, `pause`, `encore`, `summary`, `epilogue`);
- `demo` (un profilo con progressi, mai salvato), `profile=user://altro.json`, `lang=en`, `pad` (aiuti del gamepad);
- `shot=<file.png> frames=<n>`: salva uno screenshot ed esce.

Il profilo sta in `user://profile.json` e la run a metà in `user://run.json` (su Windows `%APPDATA%\Godot\app_userdata\CANONE`).

```powershell
& "$env:USERPROFILE\Desktop\Godot_v4.6.2-stable_win64.exe\Godot_v4.6.2-stable_win64_console.exe" --path . -- seed=NAVATA1 bot shot=shot.png frames=420
```

```powershell
& "$env:USERPROFILE\Desktop\Godot_v4.6.2-stable_win64.exe\Godot_v4.6.2-stable_win64_console.exe" --path . -- demo screen=codex cat=3 shot=codex.png frames=60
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

- `test_rng`, `test_map`, `test_replay`, `test_builds`, `test_runs`: confronto con i vettori TS (`golden/`); `test_runs` gioca run complete con il bot.
- `test_weapons`, `test_effects`, `test_statuses`, `test_relics`, `test_synergies`, `test_bosses`: porting dei test di comportamento di `tests/*.test.ts`, con gli aiuti di `sim_case.gd`.
- `test_meta`, `test_configs`: profilo, sblocchi, codici run, sfide, dialoghi e tasti (`golden/meta.json`), e run con Contrappunto, mutatori, personaggi e Arrangiamenti (`golden/configs.json`). Si rigenerano da soli con `GOLDEN_ONLY=meta npm run golden` (oppure `configs`).
- `test_endgame`: Contrappunto, Da capo, run salvata a metà.
- `test_app`: la regia dei menu senza finestra (Sagrato, stazioni, Leggio, Continua, abbandono, Opzioni, Comandi, Organo) e la navigazione con tasti veri. Usa file di prova propri, non tocca il tuo profilo.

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
| `core/` | RNG, matematica, tuning, azioni di input. Porting 1:1 dalla versione TS. |
| `sim/` | Simulazione deterministica, senza nodi: World, sistemi, armi, mappa, direttore, inventario. |
| `data/json/` | Dati di gioco esportati da `src/data` con `npm run export-data`. |
| `view/` | Resa in pixel art a 480×270: `world_view.gd` (porting di render.ts, Sagrato compreso), `fx.gd`, `pixel_art.gd` (atlanti e font), `title_scene.gd` (la navata animata dietro il menu). |
| `game/` | Scena principale `app.tscn` (`app.gd`: menu, Sagrato, run, pausa, riepilogo), il gioco (`game.gd`), input, HUD e pannelli; `ui/` ha voci e schermate dei menu e il filtro per il daltonismo. |
| `meta/` | Profilo, sblocchi, codici run, sfide, dialoghi, run salvata: porting di `src/meta`. |
| `assets/art/` | Pixel art cotta dal codice TS con `npm run bake-art` (sprite, boss, oggetti, glifi). |
| `tests/` | Runner headless, test e `golden/` (vettori generati da `npm run golden`). |
