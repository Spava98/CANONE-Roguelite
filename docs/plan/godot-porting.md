# Porting su Godot — da browser a Steam

## Obiettivo

Portare CANONE su **Godot 4.6** in **GDScript**, con tutte le funzionalità della versione browser e una **grafica nuova** fatta durante il porting. L'obiettivo finale è l'uscita su Steam.

**Decisioni prese**
- Linguaggio: GDScript (tipizzato dove possibile).
- Grafica: nuova da subito. Non si converte la pixel art generata dal codice.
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

## 4. Grafica nuova

**Cosa posso fare io con il codice**
- Luci 2D: candele, raggi dall'acqua, bagliori degli Accordi.
- Shader: acqua, caustiche, distorsione delle onde, flash dei colpi, dissolvenze, outline e palette per il daltonismo.
- Particelle GPU, camera con scossa e zoom, transizioni, UI animata.
- Tilemap delle stanze, sprite a strati e animazioni con `AnimationPlayer`.

**Cosa serve da fuori:** sprite sheet e illustrazioni finali. Fonti possibili:
- un artista su commissione;
- asset pack con licenza commerciale valida per Steam;
- sprite fatti da te.

Il progetto si prepara in modo che gli asset si sostituiscano senza toccare il codice:
- ogni entità carica `assets/sprites/<id>/` (ad esempio `assets/sprites/sordina/idle.png`, `walk.png`, `windup.png`, `hit.png`) con dimensioni e numero di frame fissati da una convenzione;
- finché il file manca, si usa un **placeholder** generato, leggibile e di colore distinto.

**Stile scelto: 2D dipinto ad alta risoluzione.**
- Base di disegno 1920×1080. Scalatura `canvas_items` con aspetto `expand`, così 16:10 (Steam Deck) e ultrawide mostrano più bordo invece di bande nere.
- **La simulazione resta nelle sue unità** (arena 480×270, valori di `tuning` invariati).
- La vista moltiplica per `WORLD_SCALE = 4`: un'unità della sim corrisponde a 4 pixel a schermo. Così il bilanciamento non cambia e la grafica ha una risoluzione piena.
- Gli sprite si disegnano a 4× la dimensione logica: un nemico di raggio 6 occupa circa 48–64 px. Filtro lineare con mipmap, non nearest.
- Font vettoriali (TTF/OTF) al posto del font pixel.

## 5. Milestone

Ogni milestone termina giocabile, con test verdi e commit.

### G0 — Fondamenta
- Progetto `godot/`: risoluzione e scalatura secondo §4, loop a passo fisso, `InputMap` con tastiera e gamepad.
- Porting di `rng`, `math` e `tuning`. Runner dei test headless.
- Script `golden.ts` e primo test di confronto dell'RNG.
- Esportazione Windows funzionante.
- **Accettazione:** il test dell'RNG coincide con la versione TS; una build `.exe` si avvia.

### G1 — Vertical slice: la Navata Allagata
- Simulazione di giocatore, scatto, Diapason, Voci ed eco (`Recorder`), Accordi.
- Primi nemici della Navata, stati Bruciatura e Carica, bus degli effetti, una manciata di reliquie e doni.
- Mappa del bioma, stanze, direttore degli spawn, correnti e onde, un boss (Organaro).
- Prima grafica nuova: arena allagata con acqua, luci e caustiche, Corifea, Voci, nemici e boss animati.
- HUD essenziale e audio esportato.
- **Accettazione:** una run della Navata dall'ingresso al boss; mappe e ricompense uguali alla versione TS per 50 seed.

### G2 — Build complete
- Le altre tre armi (Arco, Campane, Metronomo), tutti i doni e i Timbri, tutte le reliquie.
- Fusioni, Dissonanze, Partiture e Fiato, elite, eventi, stanze segrete, negozio.
- **Accettazione:** test portati da `weapons`, `relics`, `synergies`, `statuses` ed `effects` verdi.

### G3 — I quattro biomi
- Canneto, Biblioteca, Campanile con le loro meccaniche.
- Tutti i boss e i mini-boss, con le revisioni di M7, e il Silenzio.
- Grafica e luci per ogni bioma.
- **Accettazione:** run completa; simulazioni del bot con tassi di vittoria comparabili a quelli della versione TS.

### G4 — Meta e menu
- Sagrato con gli NPC, sblocchi, Organo, Leggio, codex, Contrappunto, sfide giornaliere e settimanali, codici run, mutatori.
- Schermata del titolo, opzioni complete (accessibilità comprese) e remapping dei tasti.
- Navigazione a quattro direzioni nativa: il focus dei `Control` di Godot la gestisce già.
- **Accettazione:** checklist delle funzionalità completa al 100%.

### G5 — Salvataggi e audio
- Profilo e run salvati su disco in `user://`, con continua, salva ed esci.
- Importazione del profilo esportato dalla versione browser.
- Musica e SFX nuovi o rifiniti, mixer a bus.
- **Accettazione:** test portati da `profile` e `runsave` verdi; una run salvata riprende identica.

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

- **Arte:** è il collo di bottiglia vero. Senza una fonte di sprite definita, G1 esce con i placeholder curati più luci e shader.
- **Determinismo cross-engine:** coincidenza esatta solo per RNG, mappa e ricompense. Per le partite si usa la tolleranza (§3).
- **Doppia manutenzione:** dopo G0 le novità di gameplay si fanno solo in Godot. La versione TS si congela come riferimento.
