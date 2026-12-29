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

Fanno eccezione i dati che ormai vivono solo in Godot: reliquie, Timbri e Forme (`relics.json`), sblocchi e pacchetti (`unlocks.json`), eventi, economia e i loro testi in `i18n_*.json`. Da quando i doni sono diventati oggetti (`docs/plan/doni-in-oggetti.md`) non vanno più riesportati da TS: si modificano direttamente in `godot/data/json/`. `boons.json` non esiste più. Le icone degli oggetti (24×24, stile «lume») vengono da `art/aseprite/items.lua`: un disegno per oggetto nei file di `art/aseprite/oggetti/`, con le forme di `oggetti/kit.lua`; la rarità la dà l'aura, non il contorno, i costumi (anche quelli delle Forme) da `art/aseprite/costumes.lua`; si rigenerano con Aseprite senza finestra, per esempio `aseprite.exe -b --script art/aseprite/items.lua`.

```powershell
npm run bake-art
```

Le pose d'attacco degli eroi stanno in `art/aseprite/hero_schedule.lua`: dopo una modifica si rigenerano `heroes.lua` e poi `costumes.lua`. Il Diapason (Originale, a martello, doppio; d'argento e gemello con le reliquie) viene da `art/aseprite/diapason.lua`, disegnato a 32 angoli; braccia, mani e movimento sono in `view/diapason_view.gd`. Anteprima: `art/aseprite/preview_diapason.gif`.

L'Arco è diventato l'**Arpa**, solo in Godot: l'id resta `arco` (e `arco_balestra` è la Lira, `arco_arpa` l'Arpa da concerto) perché lo usano salvataggi e codici run. Tenendo premuto suona una nota ogni `fireTicks` diviso la statistica `fireRate` (mai sotto `minFireTicks`), e l'ultima di ogni `arpeggio` è la nota forte: vedi `sim/weapons/arco.gd`. Per questo **`weapons.json` e `sfx.json` non vanno più riesportati da TS**: `npm run export-data` li riporterebbe all'Arco. Le varianti sono in `GameData.arranged_weapon`. La grafica viene da `art/aseprite/arpa.lua` (stesso rasterizzatore del Diapason, `raster_kit.lua`), gesti e note in volo da `view/arpa_view.gd`.

Anche le **Campane** sono rifatte solo in Godot (`sim/weapons/campane.gd`): basta l'attacco, che lancia una campana dove miri se lì non ce n'è già una e altrimenti le percuote tutte; nessuna sparisce da sola: se sono tutte posate l'attacco sposta quella muta da almeno `idleStrikes` percosse, lo speciale ne sposta comunque una. `Campane.spot` dice dove cade e lo usa anche l'anteprima. Arte da `art/aseprite/campane.lua` (campane e mazzuolo di ogni variante), disegno in `view/campane_view.gd`.

Il **Metronomo** (`sim/weapons/metronomo.gd`) tiene la serie per `streakGrace` tick anche a raggio spento, così uno scatto non la spezza. Arte di ogni variante da `art/aseprite/metronomo.lua`; pendolo, raggio, tacche della serie e portata in `view/metronomo_view.gd`.

Eroi e Voci si girano in **otto direzioni** (`view/facing.gd`, solo grafica: la sim conosce solo `face`): chi attacca guarda dove colpisce, chi cammina dove va, da fermo resta girato. I fogli `hero_<id>.png` hanno una riga per vista (tutte in `art/aseprite/heroes.lua`; `hero_dirs.lua` non è più usato), le direzioni a sinistra sono specchiate; la Gemella ha righe in più coi colori scambiati. I costumi (`costumes_<id>.png`) hanno due colonne per vista e seguono testa e busto con gli spostamenti di `heroes.json`. Le viste delle armi chiedono verso e direzione a `Facing`, non a `face`.

## Verifica a vista

Senza argomenti il gioco parte dallo splash e dal menu. Dopo `--` accetta:

- una run diretta, senza menu né salvataggi: `seed=XXXX`, `weapon=arco`, `arr=diapason_martello` (Arrangiamento), `biome=0..4`, `boss`, `room=shop` (oppure `event`, `secret`, `elite`), `choice=archi`, `bot` (gioca da solo);
- con `boss`, per verificare un boss preciso: `bossid=organaro`, `bosshp=0.5` (vita in frazione: fa scattare le fasi), `bossatk=tastiera` (salta le trasformazioni e forza quell'attacco);
- la schermata iniziale: `screen=splash`, con `press=<n>` per premere il tasto al frame n (arte da `art/aseprite/title.lua`, inno e colpo bilanciati da `art/audio/title_audio.py`);
- una schermata: `screen=title` (oppure `options`, `controls`, `challenges`, `save`, `setup`, `seedrun`, `heat`, `codex` con `cat=0..5`, `hub` con `at=<stazione>`, `char=<eroe>`, `coro=0..14` e `perf` per i tempi per fotogramma, `stations`, `talk` con `npc=liutaio`, `organ`, `pause`, `encore`, `summary`, `epilogue`);
- con `screen=setup` o `seedrun` (Leggio): `sel=<id>` mette il focus su una voce (`solista`, `arco`, `start`), `codice=<testo>` scrive il seed o il codice run, `da=sagrato` o `da=hub` lo apre come prima del Sagrato o dal Liutaio;
- `demo` (un profilo con progressi, mai salvato), `profile=user://altro.json`, `lang=en`, `pad` (aiuti del gamepad);
- `room=meet ritorni=<lista>` con `biome=0|2|3`: la stanza d'incontro del Liutaio, dell'Archivista o della Campanara, se manca dalla lista; `at=x,y` sposta l'eroe, `chiusi=0,3` chiude dei libri, `fatto` salva subito;
- `ritorni=<lista>` (`docs/plan/sagrato-desolato.md`): chi è tornato nel Sagrato, per esempio `screen=hub ritorni=maestro,custode`; vuoto, non c'è nessuno oltre all'Eco. Li si vede arrivare; con `visti` sono già di casa. Non salva nulla. In una run diretta con `passaggio`, `custode` mette davanti alla Custode, `custode=parla` le fa dire la sua battuta;
- mappa esplorabile (`docs/plan/mappa-esplorabile.md`): `explore=<n>` attraversa da sola n porte (sempre la prima; minimappa piena), `door` porta nell'ultima stanza aperta, pulita, con le porte da scegliere e le icone del loro tipo, `offerte=elite,shop,combat` decide cosa c'è dietro le porte ancora da aprire della stanza in cui sei (con `door`, di quella), `serrature=<n>` va davanti a una porta chiusa a chiave con n chiavi, `resti=<n>` pulisce e attraversa n stanze lasciando tutto a terra (icone degli oggetti rimasti), `pausa` apre la pausa con la mappa del bioma, `pausa=oggetti` la sezione Oggetti (`sel=<n>` sceglie la casella; con `relics=` e `partitura=` la si riempie) (es. `seed=MAPPA3 explore=3 door`);
- passaggi fra i livelli (`docs/plan/passaggi.md`): `passaggio` (boss già sconfitto e passaggio aperto, anche con `biome=` e `bossid=`), `passaggio=<tick>` durante l'apertura, `passaggio scendi=<tick>` mentre l'eroe scende, `discesa` la discesa verso il bioma dopo; con `screen=hub`, `scendi=<tick>` l'immersione nella pozza;
- `shot=<file.png> frames=<n>`: salva uno screenshot ed esce.
- `perf frames=<n>`: tempi per fotogramma, anche divisi per numero di Voci che suonano. **Da rifare dopo ogni animazione nuova, col caso peggiore**: con `--fixed-fps 60` prima di `--` (un tick per fotogramma), cinque Voci e il bot, per esempio `--fixed-fps 60 --path . -- seed=NAVATA1 weapon=arco relics=fuga_perpetua,canone_doppio,legatura,coro_infinito,voce_rubata bot perf frames=3000`. Una misura alla volta: in parallelo i tempi si falsano.

Il profilo sta in `user://profile.json` e la run a metà in `user://run.json` (su Windows `%APPDATA%\Godot\app_userdata\CANONE`).

Ogni salvataggio tiene il precedente in `.bak`, usato se il file è rovinato. Un profilo illeggibile si conserva in `profile.json.rovinato`; uno di una versione più nuova non viene mai sovrascritto finché non si importa o si cancella dal menu. Le pressioni dei comandi si raccolgono a ogni fotogramma (`InputSampler.poll`) e si consumano al tick: `is_action_just_pressed` non va letto dentro il tick, sopra i 60 Hz se ne perdono.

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
- `test_colpi`: zona dei colpi dei nemici (`sim/hurt_box.gd`, `data/json/enemies_gd.json`), cioè dove li prendono armi, proiettili, Voci e scoppi. Ogni nemico ridisegnato deve averla. TS ha solo il cerchio del corpo, quindi `test_replay` la spegne (`HurtBox.enabled`).
- **Strada A, dai doni in poi** (`docs/plan/doni-in-oggetti.md`): i doni sono diventati reliquie, quindi ricompense, negozio e reliquie non coincidono più con TS. `test_runs` e `test_configs` confrontano con i vettori registrati da Godot (`golden/runs_gd.json`, `golden/configs_gd.json`) dal tick 0 (`GD_FROM`). `test_builds` gioca una run a copione per ogni reliquia e Partitura e la confronta con `golden/builds_gd.json`. Con la mappa esplorabile (`docs/plan/mappa-esplorabile.md`) anche `golden/maps_gd.json` è di Godot. Tutti si rigenerano insieme, apposta, quando si cambiano di proposito oggetti, boss, stanze o simulazione: `--headless --path . -s res://tests/gen_runs_gd.gd`. Prima di rigenerarli, controllare che le differenze siano volute.
- `test_timbri`: Timbri come famiglie di oggetti, Forme a tre oggetti, stanze e banco del Timbro, Duetti, aura, e la regola "ogni oggetto che premia uno stato lo applica".
- Boss rifatti in Godot (`data/json/bosses_gd.json`, vedi `docs/plan/boss-redesign.md`): rientrano nei vettori Godot qui sopra. Si rigenera con lo stesso `gen_runs_gd.gd`. L'arte dei boss rifatti viene da `art/aseprite/<id>.lua` (es. `organaro.lua`). Eroi, nemici, eventi, mini-boss e boss della Navata hanno la resa della schermata iniziale: rampe di colore, volumi e luci in `lume_kit.lua`, teste, vesti e braccia in `lume_figures.lua`.
- Stanze dedicate dei boss della Navata (`docs/plan/stanze-boss.md`): fondali da `art/aseprite/navata_boss_rooms.lua`, controllate in `test_bosses`.
- L'Ottonaio (`docs/plan/boss-redesign.md` §9): regole in `sim/ottonaio.gd` (canne che nascono e rientrano in corsa, canone, canali, quattro verbi), disegno in `view/ottonaio_view.gd`, arte da `art/aseprite/ottonaio.lua` e `ottonaio_room.lua` (quest'ultimo dopo `canneto_env.lua`), prove in `test_ottonaio`.
- Il Trombettiere (`docs/plan/boss-redesign.md` §10): regole in `sim/trombettiere.gd` (reclute che ripetono la corsa due battiti dopo, canne che suonano solo quando soffia, fiato spezzato, rimbalzi), disegno in `view/trombettiere_view.gd`, arte da `art/aseprite/trombettiere.lua` e `trombettiere_room.lua`. La campana di ogni verso (`BELL` nel Lua) e `_bell` nella vista devono restare uguali.
- Il Ventilabro (`docs/plan/boss-redesign.md` §11): regole in `sim/ventilabro.gd` (vento e sua ombra, valvole a terra, ciò che entra torna due battiti dopo dal lato opposto, strappi, Apnea), disegno in `view/ventilabro_view.gd`, arte da `art/aseprite/ventilabro.lua` e `ventilabro_room.lua`. Il respiro è un'animazione di 12 gradi: `_breath` nella vista decide il grado, e deve dire sempre la verità (gonfio = sta per soffiare). La polvere ha un numero fisso di granelli (`GRAINS`).
- Il Timpanista (`docs/plan/boss-redesign.md` §12): regole in `sim/timpanista.gd` (metà della stanza che trema, colpi sul battito, timpani smorzati con lo scatto, onde e caldaie), disegno in `view/timpanista_view.gd`, arte da `art/aseprite/timpanista.lua` e `timpanista_room.lua`. I timpani non sono nel foglio: `_skin` ne sceglie la pelle. `hushed` dice quando tacciono musica e forni (pausa, cambio, battuta saltata).
- La Fanfara (`docs/plan/boss-redesign.md` §13): regole in `sim/fanfara.gd` (strada, corse, seconda fila che rilegge `trace` di due battiti prima, ascolto, grancassa, strumenti a terra), disegno in `view/fanfara_view.gd`, arte da `art/aseprite/fanfara.lua` e `fanfara_room.lua`. Il fondale ha le varianti `_broken`, `_bare` e `_road`: la vista ne prende solo la fascia della strada e il muro alto, perché al centro si apre il passaggio.
- Il Gran Bibliotecario (`docs/plan/boss-redesign.md` §14): regole in `sim/bibliotecario.gd` (corridoi, cerchi di silenzio che zittiscono anche lui, il libro della Confisca come bersaglio `libro` fra i nemici, ombre dei banchi con `ray`, righe di parole che ripassano), disegno in `view/bibliotecario_view.gd`, arte da `art/aseprite/bibliotecario.lua` e `bibliotecario_room.lua`. I proiettili con `high` passano sopra i banchi.
- Il Rilegatore (`docs/plan/boss-redesign.md` §15): regole in `sim/rilegatore.gd` (punti piantati in `stitches`, angoli chiusi in ordine da `corners`, nodi, spicchi del Cucito stretto, `World.sewn_until` per le Voci cucite), disegno in `view/rilegatore_view.gd`, arte da `art/aseprite/rilegatore.lua` e `rilegatore_room.lua`. Il filo non è nel foglio: la vista ricorda com'era un attimo prima, per farlo tornare nel rocchetto quando la simulazione lo toglie.
- Il Palinsesto (`docs/plan/boss-redesign.md` §16): regole in `sim/palinsesto.gd`. Ogni attacco si calcola tutto all'inizio in `strokes` e resta lì: la Raschiatura riscrive gli stessi segni dentro `band`. Note da leggere in `reads`, melodia in `SONG`, Voci sbiadite in `Voice.faded`. Disegno e canzone finale in `view/palinsesto_view.gd`, arte da `art/aseprite/palinsesto.lua` e `palinsesto_room.lua`.
- L'Amanuense (`docs/plan/boss-redesign.md` §17): regole in `sim/amanuense.gd`. I tuoi colpi visti stanno in `blows`, i disegni a terra in `sketches` (forma secondo lo Strumento, `Amanuense.touches`), la nota che manca in `missing`; canta `Palinsesto.SONG`. Disegno e addio in `view/amanuense_view.gd`, arte da `art/aseprite/amanuense.lua` e `amanuense_room.lua`.
- L'Indice (`docs/plan/boss-redesign.md` §18): regole in `sim/indice.gd`. La sala è fatta di otto riquadri (`Indice.center`, `tile_at`); ogni *Dito* e *Timbro* mette in `w.hazards` anche la sua eco specchiata, 60 tick dopo. Il nome è in `letters`, le tappe in `cards`; `Indice.mutes` fa tacere le Voci sopra le X. Disegno e addio in `view/indice_view.gd`, arte da `art/aseprite/indice.lua` e `indice_room.lua`.
- Il Campanone (`docs/plan/boss-redesign.md` §19): regole in `sim/campanone.gd`. Gli anelli stanno in `w.tolls` con campi facoltativi per apertura e verso; il ritorno parte 60 tick dopo. Il battaglio a terra è un nemico in `BossState.tongue`, `dull` nei dati (niente Fiato né Accordi). Disegno, pezzi e addio in `view/campanone_view.gd`, anelli in `view/tolls.gd`; arte da `art/aseprite/campanone.lua` e `campanone_room.lua` (da rilanciare dopo `campanile_env.lua`).
- Il Contrappeso (`docs/plan/boss-redesign.md` §20): regole in `sim/contrappeso.gd`, per chi ha `balance` nei dati. Nasce opposto alla porta. La catena (`BossState.leash`, lunghezza di adesso) è l'unica cosa che sposta il giocatore: si applica dopo il suo movimento e non tocca lo scatto. Disegno, stanza e addio in `view/contrappeso_view.gd`; arte da `art/aseprite/contrappeso.lua` e `contrappeso_room.lua` (questa dopo `campanile_env.lua`).
- Il Carillonista (`docs/plan/boss-redesign.md` §21): regole in `sim/carillonista.gd`, per chi ha `tune` nei dati. Il Motivo (`BossState.tune`, le otto lastre in ordine) nasce dal seme della stanza con un generatore suo; `rung` sono le lastre che vibrano ancora, `answers` le risposte date. Disegno, rullo e addio in `view/carillonista_view.gd`; arte da `art/aseprite/carillonista.lua` e `carillonista_room.lua`.
- L'Orologio Rovescio (`docs/plan/boss-redesign.md` §22): regole in `sim/orologio.gd`, per chi ha `dial` nei dati. Gli aghi non sono proiettili: stanno in `BossState.flow`, e la posizione dipende solo dal suo orologio (`Orologio.clock`), quindi il ritorno è identico all'andata. `prints` sono le orme, `hands` le lancette a terra, `rush` la corsa, `thirteen` lo spicchio libero; `Orologio.danger` dice se un punto ferisce, e lo usano sia il colpo sia il bot. Disegno in `view/orologio_view.gd`; arte da `art/aseprite/orologio.lua` e `orologio_room.lua`.
- Lo Scampanio (`docs/plan/boss-redesign.md` §23): regole in `sim/scampanio.gd`, per chi ha `bells` nei dati. Le corsie non sono proiettili: `BossState.bell_rows` dice le file coi loro scambi, `bell_hits` ogni rintocco (quando, dove, se è già suonato); `Scampanio.lit` dà le corsie accese, e la usano sia il colpo sia il bot sia il disegno. `hold` e `pulls` sono le corde, `lean` la caduta del *Barcollo*. Disegno in `view/scampanio_view.gd`: le campane non stanno nei fotogrammi, si appendono ai ganci scritti in `boss2_scampanio.json`; arte da `art/aseprite/scampanio.lua` e `scampanio_room.lua`.
- Battute del Sagrato sui boss rifatti: `CONVERSATIONS` e `I18N` in `data/json/bosses_gd.json`, aggiunte da `core/game_data.gd` a quelle esportate da TS (`dialogue.json` non si tocca a mano).
- Biblioteca (`docs/plan/biblioteca-art.md`): pelle in `view/biblioteca_env.gd` (un tema per stanza in `THEMES`), arte da `art/aseprite/biblioteca_env.lua`. Le zone di silenzio di tutti i livelli, dei boss e le aure dei nemici le disegna `view/silence.gd`, con uno shader su uno strato suo. Nemici da `art/aseprite/biblioteca_enemies.lua`; gesti, Voce in mano e gocce dei ladri in `view/thief_view.gd`.
- Campanile (`docs/plan/campanile-art.md`): pelle in `view/campanile_env.gd` per tutte le stanze tranne quelle dei boss; arte da `art/aseprite/campanile_env.lua`. Rintocchi, campane e buche di tutti i livelli li disegna `view/tolls.gd` (`test_tolls_view`): filo rosa se l'anello ti ferisce ancora, azzurro se è tuo. Nemici da `art/aseprite/campanile_enemies.lua`; chi muore sale nel buio (`RISERS` in `view/world_view.gd`).
- Il Silenzio (`docs/plan/boss-redesign.md` §24): regole in `sim/silenzio.gd`, per chi ha `heldNote` nei dati (`choir` è già della Cantoria). La linea non è un proiettile: sta in `BossState.lines`, e `Silenzio.gap_at` / `bar_at` / `crown_r` dicono dov'è a un dato tick, per il colpo, il bot e il disegno. `halt` è la pausa del *Punto coronato*, `shade` e `rays` l'*Ombra*. `World.choir` tiene il giocatore sotto y 92; `World.ending()` chiude le porte mentre lo si ascolta finire. Disegno in `view/silenzio_view.gd`, arte da `art/aseprite/silenzio_boss.lua`.
- La Prima Voce (`docs/plan/boss-redesign.md` §25): regole in `sim/prima_voce.gd`, per chi ha `firstVoice` nei dati. Ogni colpo è un segno in `BossState.cues` con il suo contatore (negativo = avviso), e le sue Voci sono copie dello stesso segno con 60 tick in più; `PrimaVoce.covers` dice chi tocca, per il colpo, il bot e i test. La nota accesa è un nemico finto (`nota_accesa`) che risponde solo ai colpi di Strumento: `Combat.hit_enemy` la manda a `PrimaVoce.struck`. *Il tuo passo* legge `w.rec`. Disegno in `view/prima_voce_view.gd`; la Navata che torna è `assets/env/silenzio_navata.png` sullo strato dei ricordi di `silenzio_env.gd`. Arte da `art/aseprite/prima_voce.lua`, che prende il modello da `heroes.lua` (da rifare se cambia la Corifea).
- Silenzio, il livello (`docs/plan/silenzio-art.md`): pelle in `view/silenzio_env.gd`, Soglia e Anticamera, più i nemici sbiaditi e muti (fogli `_off` da `art/aseprite/silenzio_enemies.lua`); arte da `art/aseprite/silenzio_env.lua` (da rifare dopo gli `_env.lua` degli altri livelli, da cui prende i pezzi). I ricordi a colori stanno in uno strato loro (`memories`) con uno shader; li risveglia `SilenzioEnv.strike`, chiamata da `fx.gd` a ogni colpo andato a segno.
- Stanze rifatte in Godot (`data/json/rooms_gd.json`, vedi `docs/plan/navata-art.md` §11): panche e sarcofagi come file di cerchi. Stesso criterio dei boss rifatti: `test_runs` e `test_configs` confrontano con TS fino al primo tick in una di queste stanze (`World.gd_room`), poi con i vettori di Godot; `test_replay` confronta solo fino a lì. Se cambiano le stanze, si rigenera con lo stesso `gen_runs_gd.gd`. L'arte dell'ambiente della Navata viene da `art/aseprite/navata_env.lua`, quella del Canneto da `canneto_env.lua`; la composizione delle stanze è comune (`view/room_env.gd`), l'aspetto di ogni livello sta in `view/navata_env.gd` e `view/canneto_env.gd`.
- `test_weapons`, `test_effects`, `test_statuses`, `test_relics`, `test_synergies`, `test_bosses`: porting dei test di comportamento di `tests/*.test.ts`, con gli aiuti di `sim_case.gd`.
- `test_meta`, `test_configs`: profilo, sblocchi, codici run, sfide, dialoghi e tasti (`golden/meta.json`), e run con Contrappunto, mutatori, personaggi e Arrangiamenti (`golden/configs.json`). Si rigenerano da soli con `GOLDEN_ONLY=meta npm run golden` (oppure `configs`).
- `test_endgame`: Contrappunto, Da capo, run salvata a metà.
- `test_profile`: porting di `profile.test.ts` (salvataggio, migrazioni, Sagrato, dialoghi, sblocchi, personaggi, Arrangiamenti).
- `test_passages`: si scende solo con Interagisci, il passaggio resta aperto tornando indietro, è libero in ogni stanza di boss; scossa dello schermo con gli Accordi a raffica.
- `test_incontri`: stanze d'incontro del Liutaio, dell'Archivista e della Campanara (offerta sulla mappa, prove, ripresa, vista, salvataggio immediato).
- `test_imprese`: le imprese che sbloccano i personaggi (`docs/plan/segreti.md`), Organo e debutti senza personaggi, sagome al Leggio. A mano: `segreto=solista|gemella|organista|muta|campanaro`.
- `test_fogli`: i fogli delle stanze segrete (frequenza, Codex), quello dell'Archivista e gli indizi dell'Eco (`meta/pages.gd`).
- `test_nascoste`: le quattro stanze nascoste e i loro oggetti (`sim/hidden.gd`): sempre raggiungibili, prove giocate con l'input vero e senza Voci, mappa identica quando non servono. A mano: `segreto=muro|giro|ascolta|ora`.
- `test_trofei`: la Tromba che sa smettere e il Nastro della festa (`sim/trophies.gd`): prova, consegna, mappa col boss forzato, effetti con tutti gli Strumenti. A mano: `segreto=tromba|nastro`.
- `test_segreti_pg`: l'Amanuense e la Prima Voce (`sim/feats.gd`, `sim/gold_note.gd`): imprese, nota d'oro con tutti gli Strumenti, Leggio, codici, sfide. A mano: `segreto=amanuense|prima_voce`, `char=`.
- `test_segnalazione`: il testo di «Segnala un problema» (`game/bug_report.gd`), senza il nome utente.
- `test_finestra`: misure della finestra (solo ingrandimenti interi, mai più grandi dello schermo). Schermo, dimensione e vsync sono nelle Opzioni (`game/window_mode.gd`); F11 o Alt+Invio per lo schermo intero.
- `test_correnti`: i canali della Navata disegnati dallo shader, non pixel per pixel; il gorgo come un fiume solo ad anello (`view/navata_loop.gd`), mai canali che si tagliano.
- `test_segreti_insieme`: tutti i segreti nello stesso profilo, salvataggio e ripresa, sfide, riepilogo e contatore del Codex.
- `test_ritorni`: chi torna nel Sagrato (profilo, presenze, luci, arrivo, Maestro, Custode accanto al passaggio) e run identica con o senza incontri.
- `test_audio`: sintetizzatore, mixer a canali, cache degli effetti, note della musica preparate e una run che suona come `fx.ts`.
- `test_costumes`: aspetto dell'eroe secondo la build (costume per slot, scintille delle reliquie scoperte, costumi delle Forme) e coerenza delle strisce generate da `art/aseprite/costumes.lua`.
- `test_campane_view`: un modello per variante, pose del corpo, cerchi del raggio. Lancio, ritorno e anteprima delle Campane sono in `test_weapons`.
- `test_facing`: cinque viste per eroe, direzione camminando e attaccando, colori della Gemella, sim non toccata.
- `test_metronomo_view`: un modello e un colore per variante, pendolo a tempo, pose sul battito. La serie che resiste allo scatto è in `test_weapons`.
- `test_arpa_view`: una corda per nota, corpo che accompagna, un'arpa per variante. La cadenza (tenere premuto, clic a raffica, reliquie, nota forte) è in `test_weapons`.
- `test_diapason_view`: pose d'attacco del corpo, un disegno per ogni variante del Diapason, versi dei colpi.
- `test_app`: la regia dei menu senza finestra (Sagrato, stazioni, Leggio, Continua, abbandono, Oggetti in pausa, Opzioni, Comandi, Organo) e la navigazione con tasti, mouse e gamepad (levetta compresa: `game/ui/pad_nav.gd`). Usa file di prova propri, non tocca il tuo profilo.

## Simulazioni del bot

Come `npm run sim`, con gli stessi seed: i due report si confrontano riga per riga.

```powershell
& "$env:USERPROFILE\Desktop\Godot_v4.6.2-stable_win64.exe\Godot_v4.6.2-stable_win64_console.exe" --headless --path . -s res://tools/sim.gd -- runs=40
```

Con `incontri` in ogni run mancano tutti e cinque dal Sagrato; `righe` stampa un esito per seed. `tutto` li fa mancare con ogni altro segreto, `char=` sceglie il personaggio. `res://tools/carriere.gd` conta quante run servono per i personaggi e i fogli (`profili=2 from=0`, `danni=2`). `res://tools/ritorni.gd` conta quante run servono perché tornino tutti (`profili=2 from=0`, `danni=2`, `salta=0.5`). `res://tools/scontri.gd` misura ogni scontro coi boss (`runs=6 from=0`, `fino=1` si ferma dopo il Canneto).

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
| `view/` | Resa in pixel art a 480×270: `world_view.gd` (porting di render.ts, Sagrato compreso), `fx.gd`, `pixel_art.gd` (atlanti e font), `splash_scene.gd` (la cattedrale della schermata iniziale e dei menu), `music.gd` (musica guidata dai battiti: un brano per livello in tre strati, fondo, lotta e boss; nel Silenzio niente musica, solo il cuore di chi gioca. Composto da `art/audio/levels_music.py`; si rigenera con `uv run art/audio/levels_music.py`). |
| `game/` | Scena principale `app.tscn` (`app.gd`: menu, Sagrato, run, pausa, riepilogo), il gioco (`game.gd`), input, HUD e pannelli; `ui/` ha voci e schermate dei menu e il filtro per il daltonismo. |
| `meta/` | Profilo, sblocchi, codici run, sfide, dialoghi, run salvata: porting di `src/meta`. |
| `assets/art/` | Pixel art cotta dal codice TS con `npm run bake-art` (sprite, boss, oggetti, glifi). |
| `tests/` | Runner headless, test e `golden/` (vettori generati da `npm run golden`). |
