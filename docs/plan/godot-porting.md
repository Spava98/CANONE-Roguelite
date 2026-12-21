# Porting su Godot — da browser a Steam

## Obiettivo

Portare CANONE su **Godot 4.6** in **GDScript**, con tutte le funzionalità e la stessa pixel art della versione browser, potenziata con gli strumenti di Godot. L'obiettivo finale è l'uscita su Steam.

**Decisioni prese**
- Linguaggio: GDScript (tipizzato dove possibile).
- Grafica: la pixel art della versione browser (decisione del 2026-12-09, dopo aver provato lo stile dipinto HD). Gli sprite si cuociono in PNG dal codice TS con `npm run bake-art`.
- Repository: il progetto vive in `godot/` dentro questo repo. La versione TypeScript resta il **riferimento** di regole e bilanciamento, insieme a simulazioni e test.
- Ordine: prima un vertical slice giocabile, poi il resto. Ogni milestone termina giocabile, con test e commit.

**Criteri di accettazione del porting**
- Ogni funzionalità elencata nel README e nei piani M1–M7 esiste in Godot, oppure è stata tolta per scelta dichiarata.
- Stesso seed → stessa mappa, stesse porte, stesse ricompense della versione TS (test di confronto automatico, vedi §3).
- Il feel non peggiora: i valori di `src/game/tuning.ts` passano invariati a Godot.
- Build Windows avviabile da Steam, con achievement e salvataggi su Steam Cloud.

---

## 1. Cosa c'è da portare (misurato)

| Area | Righe TS | Destino in Godot |
|---|---|---|
| Simulazione: `sim/`, `weapons/`, `effects/`, `echo/`, `run/`, `meta/` | ~6.200 | **Traduzione fedele** in GDScript: la logica è deterministica e separata dal rendering, quindi si traduce file per file. |
| Dati: `src/data/` (nemici, boss, reliquie, doni, biomi, stanze…) | ~3.700 | Script dati GDScript (`const` / dizionari) generati dai file TS, più i testi in CSV per il sistema di traduzione di Godot. |
| Testi it/en | ~2.750 | `godot/i18n/strings.csv` → `TranslationServer`. |
| Rendering, effetti, UI, arte procedurale, `main.ts` | ~6.500 | **Riscritto da zero** con scene Godot: sprite, luci 2D, shader, particelle, UI con `Control` e tema. Non si traduce. |
| Audio sintetizzato (`audio.ts`, `sfx.ts`, `music.ts`) | ~400 | Prima fase: i suoni attuali si esportano in WAV/OGG con uno script Node, così il porting suona come oggi. Poi musica e SFX nuovi. |
| Input e tasti personalizzabili | ~500 | `InputMap` di Godot, con il remapping salvato nel profilo. |
| Test (17 file vitest) | ~3.000 | Riscritti in GDScript con un runner headless del progetto (`godot/tests/`), che non richiede plugin esterni. |

## 2. Architettura in Godot

```
godot/
  project.godot
  core/        rng.gd, math.gd, tuning.gd          ← porting 1:1, nessun nodo
  sim/         world.gd, player.gd, enemies.gd, boss.gd, combat.gd, status.gd,
               environment.gd, echo.gd, effects/, weapons/, run/
  data/        enemies.gd, bosses.gd, relics.gd, boons.gd, biomes.gd, rooms.gd …
  meta/        profile.gd, runsave.gd, unlocks.gd, challenges.gd, runcode.gd
  view/        scene: arena, player, nemici, boss, proiettili, fx, camera
  ui/          menu, HUD, mappa, scelte, codex, opzioni, comandi (tema unico)
  audio/       bus, musica a strati, sfx
  assets/      sprites/, tiles/, shaders/, fonts/, audio/
  platform/    steam.gd (achievement, cloud), salvataggi su disco
  tests/       runner headless + test_*.gd
```

**Regola principale:** la simulazione resta separata dalla vista, come oggi.
- `sim/` è fatta di classi `RefCounted`, senza nodi né rendering. Avanza a passo fisso di 1/60 s, con `_physics_process` a 60 Hz, ed emette gli stessi `SimEvent` di oggi.
- `view/` legge lo stato del `World`, lo disegna e reagisce agli eventi (colpi, Accordi, morti) con particelle, scossa dello schermo e suoni.
- In questo modo la grafica si cambia senza toccare le regole, e i test girano senza aprire una finestra.

**Determinismo**
- `Rng` (sfc32) e `hashString` (xmur3) si portano usando interi a 64 bit, con maschera `& 0xFFFFFFFF` e shift senza segno ricostruiti a mano.
- Nella simulazione niente `randf()` di Godot: solo i quattro stream `map`, `loot`, `spawn` e `combat`.

## 3. Come verifichiamo che sia "lo stesso gioco"

1. **Vettori di confronto.** Uno script Node (`src/tools/golden.ts`) esporta in JSON:
   - le sequenze di `Rng` per vari seed;
   - le mappe generate per 50 seed;
   - le ricompense offerte;
   - una manciata di partite del bot (seed e input fotogramma per fotogramma), con lo stato finale riassunto.

   Un test GDScript ricalcola gli stessi dati in Godot e li confronta. Mappe, RNG e ricompense devono coincidere esattamente. Per le partite del bot si confrontano la sequenza di eventi e lo stato finale, con una piccola tolleranza sulle posizioni perché seno e coseno possono differire nell'ultima cifra.
2. **Checklist delle funzionalità** in `docs/plan/godot-checklist.md`, ricavata dal README e da M1–M7. Ogni voce si spunta solo quando è giocabile in Godot.
3. **Bilanciamento.** Il bot (`src/tools/bot.ts`) si porta in Godot, così si possono far girare in modalità headless le stesse simulazioni di `npm run sim` e confrontare tassi di vittoria e tempi.

## 4. Grafica: la pixel art della versione browser

**Resa**
- Viewport 480×270, scalatura `viewport` con fattore intero e filtro nearest: un'unità della simulazione è un pixel, come nel browser.
- La vista è il porting di `render.ts` e `fx.ts` (`godot/view/world_view.gd`, `fx.gd`); HUD e pannelli usano i due font pixel (`hud.gd`).

**Asset**
- `npm run bake-art` (`src/tools/bake-art.ts`) esegue i moduli d'arte TS con un canvas finto e scrive `godot/assets/art/`: atlante degli sprite a caratteri, fotogrammi dei boss (posa × fase × 8, più le sagome bianche), eventi, personaggi del Sagrato, icone 16×16 degli oggetti, glifi del font delle schermate e l'indice `art.json`.
- I PNG si possono ritoccare in un editor pixel art; rilanciando `bake-art` si sovrascrivono, quindi le modifiche definitive vanno nei dati TS oppure si smette di cuocere quel file.
- Pilastri, canne d'organo, campane e icone 7×7 sono disegnati in GDScript come in `render.ts`.

**Potenziamento con Godot (da G2 in poi)**
- Luci 2D sopra la pixel art (candele, Accordi, acqua), shader per acqua e flash, particelle GPU, transizioni.
- Restano fedeli alla griglia di pixel: si disegnano nel viewport a 480×270.

## 5. Milestone

Ogni milestone termina giocabile, con test verdi e commit.

### G0 — Fondamenta
- Progetto `godot/`: loop a passo fisso, loop a passo fisso, `InputMap` con tastiera e gamepad.
- Porting di `rng`, `math` e `tuning`. Runner dei test headless.
- Script `golden.ts` e primo test di confronto dell'RNG.
- Esportazione Windows funzionante.
- **Accettazione:** il test dell'RNG coincide con la versione TS; una build `.exe` si avvia.

### G1 — Vertical slice: la Navata Allagata
- Simulazione di giocatore, scatto, Diapason, Voci ed eco (`Recorder`), Accordi.
- Primi nemici della Navata, stati Bruciatura e Carica, bus degli effetti, una manciata di reliquie e doni.
- Mappa del bioma, stanze, direttore degli spawn, correnti e onde, un boss (Organaro).
- Grafica: porting della resa pixel art (arena, Corifea, Voci, nemici, boss animati, effetti) con gli sprite cotti da TS.
- HUD essenziale e audio esportato.
- **Accettazione:** una run della Navata dall'ingresso al boss; mappe e ricompense uguali alla versione TS per 50 seed.

### G2 — Build complete
- Le altre tre armi (Arco, Campane, Metronomo), tutti i doni e i Timbri, tutte le reliquie.
- Fusioni, Dissonanze, Partiture e Fiato, elite, eventi, stanze segrete, negozio.
- **Accettazione:** test portati da `weapons`, `relics`, `synergies`, `statuses` ed `effects` verdi.
- **Stato (2026-12-09): fatto.** La simulazione portata in G1 copriva già tutto il contenuto di G2. I cinque file di test sono portati in `godot/tests/` (53 test) e `test_builds.gd` confronta con TS una run a copione per ognuna delle 150 reliquie, dei 56 doni e delle 8 Partiture (`golden/builds.json`): tutto coincide. Negozio, eventi, stanze segrete e i quattro Strumenti sono verificati a vista.

### G3 — I quattro biomi
- Canneto, Biblioteca, Campanile con le loro meccaniche.
- Tutti i boss e i mini-boss, con le revisioni di M7, e il Silenzio.
- Grafica e luci per ogni bioma.
- **Accettazione:** run completa; simulazioni del bot con tassi di vittoria comparabili a quelli della versione TS.
- **Stato (2026-12-09): fatto.** Il bot è portato (`godot/sim/bot.gd`) e `test_runs.gd` confronta con TS otto run complete (quattro Strumenti, con e senza invulnerabilità): coincidono dal primo all'ultimo tick, attraverso i quattro biomi, i mini-boss, i boss e il Silenzio. Due correzioni: `MathX.hypot` ora usa lo stesso algoritmo di `Math.hypot` di V8 (l'ultimo bit decideva un confronto al limite del bot) e la spinta fuori dalle buche del Campanile non confronta più un dizionario con il giocatore. `test_bosses.gd` porta `boss.test.ts` e il finale vero. `tools/sim.gd` su 40 run dà gli stessi numeri di `npm run sim -- 40` (22,5% di vittorie). I biomi e i boss sono verificati a vista. Le luci per bioma restano al potenziamento grafico.

### G4 — Meta e menu
- Sagrato con gli NPC, sblocchi, Organo, Leggio, codex, Contrappunto, sfide giornaliere e settimanali, codici run, mutatori.
- Schermata del titolo, opzioni complete (accessibilità comprese) e remapping dei tasti.
- Navigazione a quattro direzioni nativa: il focus dei `Control` di Godot la gestisce già.
- **Accettazione:** checklist delle funzionalità completa al 100%.
- **Stato (2026-12-11): fatto, da provare a mano.** La logica meta è in `godot/meta/` ed è confrontata con TS: `test_meta.gd` (`golden/meta.json`) copre codici run, sfide e settimane ISO, la catena di run sul profilo (Echi, record, finali, record delle sfide), scala dei debutti, Organo, lore, scelta dei dialoghi, migrazioni, tasti e un salvataggio esportato dal browser; `test_configs.gd` (`golden/configs.json`) gioca 21 run con sfide, ogni mutatore, ogni personaggio con Arrangiamento e Contrappunto al massimo, e coincide tick per tick. La regia è `game/app.gd` (scena principale `app.tscn`): splash, menu, Sagrato con NPC animati, Eco e Portale, dialoghi che aprono Leggio, Organo e Codex, Leggio con seed e codici, Contrappunto, sfide, Codex a schede, Opzioni (lingua, volumi, scossa, lampi, colori per il daltonismo con le matrici del browser, velocità, telegrafi marcati, mira assistita, suggerimenti), Comandi con riassegnazione, salvataggio (esporta, importa, cancella), pausa, Da capo, epiloghi, riepilogo con codice da condividere, Continua e tutorial. I menu sono `Control` con focus nativo a quattro direzioni (`game/ui/`). `test_app.gd` percorre i flussi senza finestra, anche con tasti veri. Restano da provare a mano mouse e gamepad su tutte le schermate; i volumi di musica ed effetti si applicano dal mixer di G5.

### G5 — Salvataggi e audio
- Profilo e run salvati su disco in `user://`, con continua, salva ed esci.
- Importazione del profilo esportato dalla versione browser.
- Musica e SFX nuovi o rifiniti, mixer a bus.
- **Accettazione:** test portati da `profile` e `runsave` verdi; una run salvata riprende identica.
- **Stato (2026-12-11): fatto, da ascoltare a mano.** Profilo e run su `user://` e importazione dal browser erano già in G4. L'audio è `core/audio_engine.gd` con `core/synth.gd`: gli stessi effetti sintetizzati della versione browser (`data/json/sfx.json`, esportato da `src/data/sfx.ts`), calcolati una volta in un thread in sottofondo e tenuti in cache, sul mixer di Godot con canali Musica ed Effetti → Mix (volume generale) → Master con il compressore. `view/music.gd` porta la musica adattiva (`data/json/music.json`): battiti, arpeggio delle Voci, note dei colpi intonate sull'accordo, Accordi, fanfare, fasi del boss e musica del titolo. `Fx` fa suonare ogni evento come `fx.ts`. Test: `test_audio.gd` (sintesi, intonazione, mixer, cache, una run che suona come fx.ts) e `test_profile.gd` (porting di `profile.test.ts`; `runsave.test.ts` era già in `test_endgame.gd`). Una registrazione con Movie Maker conferma il segnale in gioco e nel menu. Effetti e musica sono quelli della versione browser: suoni nuovi o rifiniti restano per G7, quando si potrà ascoltare.

### G6 — Steam
- GodotSteam: achievement, Steam Cloud, overlay, Steam Input e Steam Deck (verifica a 1280×800).
- Rich presence; classifiche delle sfide, opzionali.
- Pipeline di build e upload con SteamCMD.
- **Da fare tu:** account Steamworks e pagamento dell'app (Steam Direct, a pagamento), pagina del negozio, capsule e trailer.
- **Accettazione:** build caricata su un branch beta di Steam, con achievement e cloud funzionanti.

### G7 — Rifinitura e uscita
- Playtest, bilanciamento, prestazioni e localizzazione.
- Demo per Steam Next Fest (opzionale), lista dei desideri, uscita.

## 6. Rischi

- **Arte:** si riusa la pixel art esistente; il rischio si sposta sulla rifinitura (luci e shader che non tradiscano la griglia di pixel).
- **Determinismo cross-engine:** coincidenza esatta solo per RNG, mappa e ricompense. Per le partite si usa la tolleranza (§3).
- **Doppia manutenzione:** dopo G0 le novità di gameplay si fanno solo in Godot. La versione TS si congela come riferimento.
- **Divergenza voluta (2026-12-20):** i doni sono diventati oggetti solo in Godot (`docs/plan/doni-in-oggetti.md`). Da lì `test_runs`, `test_configs` e `test_builds` confrontano con vettori registrati da Godot (`golden/*_gd.json`, `tests/gen_runs_gd.gd`), non più con TS; restano confrontati con TS RNG, mappa (struttura) e replay fino alla prima stanza. Reliquie, sblocchi, eventi ed economia non si riesportano più da `src/data`.
