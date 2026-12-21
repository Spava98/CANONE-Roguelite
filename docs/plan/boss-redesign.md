# Ridisegno dei boss

Rifacciamo i boss uno alla volta: design visivo, move set, fasi. Riferimento di stile e struttura: Enter the Gungeon (fasi nette, pattern leggibili, scenografia della stanza). I design restano originali e nel tema di CANONE: chiesa, musica, il bioma del boss.

Stato: **tutti i boss della Navata rifatti**: Organaro Annegato, Acquasantiera, Corale Affogato e i mini-boss Sagrestano e Cantoria (strada A per i golden). Le pose dei gesti dei mini-boss sono della sessione della Navata.

| Boss | Scheda | Sim | Arte | Test | Screenshot |
|---|---|---|---|---|---|
| Organaro Annegato | approvata | `bosses_gd.json`, `boss_sys.gd` | `art/aseprite/organaro.lua` | `test_bosses`, `runs_gd.json` | fasi 1–3, transizioni, morte |
| Acquasantiera | approvata | `bosses_gd.json`, `boss_sys.gd` (sprinkle, glissando, pools, wake, whirl) | `art/aseprite/acquasantiera.lua` | `test_bosses` | fasi 1–3, cambi, morte |
| Sagrestano (mini) | approvata | `bosses_gd.json`, `boss_sys.gd` (boomerang, lock) | pose base: `navata_minibosses.lua`; proiettili: `minibosses_fx.lua` | `test_bosses` | fasi 1–2, serrata |
| Cantoria (mini) | approvata | `bosses_gd.json`, `boss_sys.gd` (voice, voices, lamento) | pose base: `navata_minibosses.lua`; proiettili: `minibosses_fx.lua` | `test_bosses` | fasi 1–2, lamento |
| Corale Affogato | approvata | `bosses_gd.json`, `boss_sys.gd` (melisma, respond, cadence; staff/orbit/summon allargati) | `art/aseprite/corale.lua` | `test_bosses` | fasi 1–3, cambi, morte |

---

## 1. Inventario

22 boss in `godot/data/json/bosses.json` (esportati da `src/data` con `src/tools/export-data.ts`): 14 maggiori con arte animata (`godot/assets/anim/boss_*.png`, 48×48 in celle 66×56, 8 fotogrammi per posa e fase) e 8 mini-boss senza arte propria (usano lo sprite del nemico).

### Come funziona oggi (uguale per tutti)

- **Scelta degli attacchi**: a caso dal gruppo della fase, mai lo stesso due volte di fila (`boss_sys.gd:146`). Nessuna sequenza, nessuna combo.
- **Fasi**: soglie di vita (`at`). La fase 2 è quasi sempre *gli stessi attacchi con numeri più grandi* (`canne` → `canne2`) più un effetto d'ingresso (`flood`, `summon`, `crumble`, `silence`).
- **Cambio di fase**: il campo si svuota, il boss lampeggia di bianco per `transition` tick, flash, tremolio, banner. Nessuna animazione dedicata, la stanza non cambia aspetto (tranne l'acqua di `flood` e le buche di `crumble`).
- **Verbi**: 21 verbi condivisi. `spiral` è usato da 10 boss, `rain` da 9, `charge` da 8, `leap` da 8, `ring` da 8, `fan` da 6: i boss si somigliano.
- **Pose**: una sola posa di carica per tutti gli attacchi (il boss si alza e trema), una di colpo. Non si capisce *quale* attacco arriva dalla posa.
- **Telegrafi** (`world_view.gd:521`): linee per `charge`, `fan`, `spiral`; barra per `wall`; cerchio per `orbit`, `homing`; raggio per `beam`; vortice per `pull`. `ring`, `leap`, `rain`, `pipes` usano il cerchio generico a terra. `toll`, `staff`, `cross`, `pages` usano le zone a terra.
- **Proiettili**: tutti uguali (punto rosa `#ff5a7a` con alone). Nessuna identità per boss.
- **Finestre di punizione**: nessuna. Tra un attacco e l'altro il boss si muove (`idle` 28–70 tick).

### Boss per boss

| Boss | Bioma | Fasi | Attacchi (verbi) | Funziona | È piatto |
|---|---|---|---|---|---|
| **Organaro Annegato** | Navata | 2 (50%: diluvio) | canne (pipes), accordo (fan), pedale (ring), +toccata (spiral) | canne dal pavimento ben a tema; il diluvio cambia davvero la stanza | fase 2 = numeri più alti; nessuna posa per registro; la consolle non esiste |
| Acquasantiera | Navata | 2 (50%: diluvio) | aspersione (rain), tuffo (leap), diluvio (flood) | onde e acqua benedetta a tema | stesso ingresso dell'Organaro; solo 3 attacchi, uno uguale in entrambe le fasi |
| Corale Affogato | Navata | 2 (50%: evoca) | antifona (fan), pentagramma (staff), coro (summon) | pentagramma a corsie: il pattern più musicale del gioco | evocare è l'unica novità della fase 2 |
| Fanfara | Canneto | 2 (50%: evoca) | squillo (fan), marcia (charge), muro (wall) | il muro di note con il varco è leggibile | carica + ventaglio = nemico comune grande |
| Ventilabro | Canneto | 2 | soffio (pull), grandine (rain), vortice (spiral) | il risucchio è un'idea forte | fase 2 senza ingresso, solo più grandine |
| Ottonaio | Canneto | 2 | ingranaggi (orbit), balzo (leap), colata (rain) | gli ingranaggi orbitanti sono belli da vedere | fase 2 senza ingresso |
| Gran Bibliotecario | Biblioteca | 2 (50%: silenzio) | zitto (hush), catalogo (summon), spirale (spiral) | le zone di silenzio sono uniche (tolgono la Voce) | la spirale è generica |
| Palinsesto | Biblioteca | 2 (50%: silenzio) | pagina (pages), raschiatura (ring), pioggia (rain) | le pagine che si voltano sono il pattern più scenico | gli altri due sono generici |
| Indice | Biblioteca | 2 | dito (charge), sguardo (fan), rimando (teleport) | il teletrasporto con cerchi esca | fase 2 senza ingresso |
| Campanone | Campanile | 2 (50%: crollo) | rintocco (toll), schianto (ring), battaglio (leap) | i rintocchi da saltare con lo scatto | 18000 hp con 3 attacchi: lungo e ripetitivo |
| Orologio Rovescio | Campanile | 2 | lancette (spiral), lancetta (beam), scatto (charge) | la lancetta che spazza | fase 2 senza ingresso |
| Scampanio | Campanile | 2 (50%: crollo+evoca) | croce (cross), campanelle (summon), crollo (rain) | croce dritta/diagonale | poco legato alle campane |
| Prima Voce | Silenzio | 3 | scatto, strofa, canone, riflesso (mirror), coda | 3 fasi, lo specchio | le fasi aggiungono ma non trasformano |
| Silenzio | Silenzio | 3 | eco, zitto, canne, risucchio, rintocchi, girandola, caduta, diluvio, note cercanti | riassunto di tutto il gioco, ha senso come finale | 9 attacchi presi dagli altri: nessuna identità propria |
| *Mini-boss* (8) | vari | 2 (40%) | 3 attacchi ciascuno, fase 2 solo numeri | brevi | nessuna arte propria, fasi invisibili |

---

## 2. Metodo comune

Ogni boss rifatto rispetta queste regole. Valgono come lista di controllo per la scheda.

**Struttura**
1. **2 o 3 fasi** (3 per i boss di fine bioma, 2 per i mini-boss). Ogni fase **cambia qualcosa che si vede**: forma del boss, stanza, luce, musica. Una fase nuova non è mai solo "più proiettili".
2. **Cambio di fase scenico** di 2–3 s: il boss è invulnerabile, i proiettili spariscono, parte un'animazione dedicata (trasformazione), la stanza cambia (acqua, crolli, luce), stacco musicale e banner in font pixel.
3. **Sequenze, non sorteggio puro**: ogni fase ha un ciclo di 3–4 attacchi con un po' di caso dentro (es. due attacchi a caso, poi sempre il "grande"). Dalla fase 2 si possono avere **combo** (due attacchi legati senza pausa).
4. **Una finestra di punizione per fase**: dopo l'attacco più pesante il boss resta fermo e sfinito (~1 s). Lì si colpisce in sicurezza, ed è il posto naturale per gli Accordi con la Voce.

**Leggibilità**
5. **Ogni attacco ha la sua posa di carica.** Dalla sagoma si capisce cosa sta arrivando, prima ancora del telegrafo a terra.
6. **Il telegrafo ha la forma del colpo** (linea per raggio, corsia per corsia, cerchio per area) e dura almeno 30 tick in fase 1, almeno 24 in fase 3. Rosa `#ff5a7a` = danno; ciano = ambiente (acqua, correnti).
7. **Proiettili con identità**: ogni boss ha 1–3 forme di proiettile proprie (note, gocce, chiavi, pagine…) sempre con contorno scuro e nucleo chiaro, leggibili su ogni pavimento.
8. **Tetto di proiettili** a schermo: ~40 in fase 1, ~70 in fase 2, ~100 in fase 3. Ogni pattern ha un varco o una via d'uscita visibile.

**Tema**
9. Ogni attacco è **un gesto musicale o liturgico** del personaggio (un registro dell'organo, un'antifona, un rintocco) e il pattern ne riprende la forma (scala, accordo, canone, fuga).
10. Dove ha senso, un attacco **gioca col canone** (la Voce che ripete due battute dopo): un pattern che torna uguale, sfasato.

**Difficoltà**
11. La fase 1 insegna (pause lunghe, un pattern alla volta), la fase 2 combina, la fase 3 accelera senza regole nuove. Durata di riferimento: 90–120 s con una build media, misurata col bot.
12. Danno: proiettili 10–14, zone 16–24, corpo a corpo 18–24 (prima del moltiplicatore del boss).

**Arte e codice**
13. Boss maggiori a **64×64** (oggi 48×48), mini-boss a 48×48. Stile degli eroi: contorno scuro, ombreggiatura a 3 toni, palette del bioma più un accento.
14. Tag di Aseprite per **forma** (fase) e **posa** (`idle`, `cast_<gesto>`, `act_<gesto>`, `spent`, `trans`, `death`), generati da Lua headless come gli eroi.
15. I dati dei boss rifatti vivono in Godot (vedi *Golden e versione TS*); i verbi nuovi stanno in `boss_sys.gd`, i telegrafi in `_draw_boss_telegraph`, gli effetti in `fx.gd`.

---

## 3. Scheda: l'Organaro Annegato

Primo perché è il boss della Navata, il primo bioma: è il primo che il giocatore incontra e fissa il livello per gli altri.

### Concetto

L'organista della cattedrale è annegato alla consolle e l'organo gli è cresciuto addosso. Le canne gli escono dalla schiena come una cresta, l'acqua gocciola dalle bocche delle canne, le mani verdi pallide non smettono di suonare. Non attacca: **suona**, e ogni registro che tira è un attacco.

**Palette**: blu e verde acqua della Navata, ottone ossidato per le canne, viso color osso, accento ambra per i registri accesi e ciano per l'acqua.

### Scenografia

- **La consolle** diventa un oggetto della stanza: un organo largo (96×48) contro il muro in alto, con le canne che si accendono a una a una. Resta in scena per tutto lo scontro e partecipa agli attacchi in fase 2 e 3.
- Pavimento della stanza del boss: due file di **bocchette** (grate) da cui escono le canne. Solo decorative: le canne possono uscire ovunque, ma le grate dicono che la stanza è un organo.

### Fasi

| | Fase 1 — *Preludio* | Fase 2 — *Fuga* | Fase 3 — *Toccata* |
|---|---|---|---|
| Vita | 100% → 65% | 65% → 30% | 30% → 0 |
| Forma | seduto alla consolle, canne sulla schiena spente | si strappa dalla consolle e galleggia sull'acqua, canne accese d'ambra | riemerge rotto: tre canne spezzate, gocciola, occhi accesi |
| Movimento | fermo alla consolle | galleggia, lento verso di te | galleggia più veloce |
| Pausa tra attacchi | 70 tick | 50 | 36 |
| Stanza | asciutta | allagata: correnti ai lati, onde ogni 5,5 s | allagata e buia (velo al 40%): fanno luce solo le canne e i proiettili |
| Musica | preludio lento, solo organo | entra il ritmo | tutti i registri, più veloce |

### Move set

**Fase 1 — Preludio** (ciclo: due a caso tra *Principale* e *Accordo*, poi sempre *Pedale*)

1. **Principale** (canne) — *posa*: tira un pomello del registro con la sinistra. *Telegrafo*: 5 cerchi a terra con bolle che salgono, 50 tick. *Colpo*: una fila di 5 canne d'acqua perpendicolare alla linea boss→giocatore, poi una seconda fila 28 px più vicina a te dopo 40 tick ("scala"). Danno 18.
2. **Accordo** (ventaglio) — *posa*: alza le due mani sopra la tastiera, i tasti si illuminano. *Telegrafo*: 7 linee sottili verso di te, la mira si blocca 8 tick prima. *Colpo*: 3 ventagli da 7 **crome** (proiettili a forma di nota), alternati di mezzo passo. Danno 12.
3. **Pedale** (anello) — *posa*: solleva la gamba, la pedaliera trema. *Telegrafo*: cerchio a terra attorno alla consolle (r 42), 45 tick. *Colpo*: schianto più un anello di 18 **goccioloni** lenti e grandi. Danno 20 / 10.
   - **Finestra**: dopo il Pedale resta curvo sulla consolle, *sfinito*, per 60 tick (posa `spent`).

**Cambio 1 — "Tutti i registri"** (150 tick, invulnerabile). Tira tutti i pomelli (volano via come particelle), le canne sulla schiena si accendono una dopo l'altra su una scala ascendente, la consolle si crepa e lui si stacca galleggiando. L'acqua sale: correnti e onde (l'attuale `flood`). Banner **IL DILUVIO**. Stacco musicale.

**Fase 2 — Fuga** (ciclo: *Fuga* ogni tre attacchi; combo *Accordo → Principale* senza pausa)

4. **Fuga** *(nuovo, gioca col canone)* — *posa*: dirige con le braccia aperte. *Colpo*: il **soggetto** è una spirale a 2 bracci dal boss per 90 tick; due battute dopo (60 tick) la **consolle risponde** con la stessa spirale, specchiata, dal suo punto fisso. *Telegrafo*: le canne della consolle che risponderanno si accendono del colore della spirale durante il soggetto. Danno 10. Si legge così: "quello che hai appena schivato torna da lassù".
5. **Tastiera** *(nuovo)* — *posa*: le mani battono sulla tastiera, la consolle vibra. *Telegrafo*: il pavimento si divide in 8 strisce verticali disegnate come tasti; prima si riempiono i **tasti bianchi** (strisce pari, 40 tick) e colpiscono, poi i **neri** (dispari). Basta spostarsi di una striscia al momento giusto. Danno 16.
6. **Accordo II** — come l'Accordo, 5 ventagli da 9.
7. **Pedale II** — 2 anelli sfasati più un'onda dal lato del giocatore. Sempre seguito da *sfinito* (50 tick).

**Cambio 2 — "Sott'acqua"** (120 tick). Affonda: restano a galla solo le canne, la luce cala, le bocche della consolle si accendono come candele. Riemerge rotto. Banner **SOTT'ACQUA**.

**Fase 3 — Toccata** (ciclo veloce: *Toccata*, uno a caso, *Ripieno*)

8. **Toccata** — *posa*: le mani corrono sulla tastiera, la testa scatta. *Colpo*: spirale a 2 bracci che **inverte il verso** ogni 40 tick (la figura veloce della toccata), per 150 tick. *Telegrafo*: i bracci di partenza disegnati 30 tick prima. Danno 10.
9. **Ripieno** — *posa*: tira insieme tutti i registri rimasti. *Colpo*: le canne della consolle sparano verso l'alto e ricadono: 12 canne sparse per la stanza più una su di te, una ogni 4 tick. *Telegrafo*: cerchi a terra, 40 tick. Danno 18. Poi *sfinito* 40 tick.
10. **Accordo tenuto** — *posa*: mani premute giù, il corpo trema. *Colpo*: 4 anelli da 24 note a 20 tick l'uno dall'altro, con **un varco** che ruota piano: si segue il varco. Danno 11.
11. Restano *Fuga* e *Tastiera* (strisce più strette: 10).

**Morte** (2 s): suona un ultimo accordo che si spegne, l'acqua lo scioglie, le canne della consolle crollano una per una. Poi le ricompense.

### Telegrafi e proiettili nuovi

| Elemento | Forma | Colore |
|---|---|---|
| Canne (Principale, Ripieno) | cerchio a terra + bolle che salgono, poi colonna d'acqua con la canna (anim. 6 fotogrammi, 16×24) | rosa il cerchio, ciano la colonna |
| Tastiera | strisce verticali disegnate come tasti, riempimento che cresce | bianco sporco / nero-blu, bordo rosa |
| Fuga | canne della consolle accese, linea tenue dalla canna nella direzione del braccio | ambra |
| Accordo tenuto | varco segnato da due note più chiare ai lati | — |
| Croma (Accordo) | nota 5×7, contorno scuro, nucleo chiaro | ciano |
| Gocciolone (Pedale) | goccia 7×7 | blu chiaro |
| Semiminima (Toccata, Fuga) | nota 5×5 | ambra |

### Pose e animazioni (Aseprite, Lua headless)

- **Organaro 64×64**, 3 forme (seduto / galleggiante / rotto). Per ogni forma: `idle` (8 f, suona: mani alternate, testa che ondeggia), `cast_registro`, `cast_mani`, `cast_pedale`, `cast_dirige` (6 f ciascuna), gli `act_*` corrispondenti (4–6 f), `spent` (6 f, curvo e ansimante).
- `trans1` (16 f: pomelli che volano, canne che si accendono, si stacca), `trans2` (12 f: affonda e riemerge), `death` (16 f).
- **Consolle 96×48**: integra / crepata / spezzata, più una maschera per accendere le singole canne.
- Proiettili e colonna d'acqua delle canne.
- `art/aseprite/bosses.lua` si estende per avere taglia e pose per boss; gli altri boss restano come sono finché non tocca a loro.

### Numeri

Vita 6200 come oggi (le due transizioni invulnerabili allungano già lo scontro). Moltiplicatore di danno 1. Obiettivo: 90–110 s con la build di partenza, misurati col bot; si ritocca dopo.

### Cosa cambia nel codice

- `boss_sys.gd`: sequenze per fase (`cycle`), combo, posa `spent`, cambio di fase con forma nuova e animazione, verbi nuovi `fugue` (spirale + risposta da un punto fisso), `keys` (strisce alternate), `held` (anelli con varco rotante), `pipes` a file in scala, effetti d'ingresso `sink` / `dim`.
- `world_view.gd`: consolle come oggetto della stanza, telegrafi nuovi, proiettili con forma per tipo, posa per gesto.
- `fx.gd` e `music.gd`: stacco per i cambi di fase, morte.
- `i18n`: banner **SOTT'ACQUA** e nomi delle fasi.

---

## 4. Golden e versione TS (deciso: strada A)

Il golden `runs.json` contiene run del bot che arrivano all'Organaro (lo cita 26 volte), e `test_bosses` controlla che usi tutti gli attacchi. Cambiare il boss rompe quei confronti. Due strade:

- **A — I boss rifatti vivono solo in Godot** (consigliata). I dati dei boss rifatti stanno in un file solo di Godot (`godot/data/json/bosses_gd.json`) che si sovrappone a quello esportato da TS, così `export-data.ts` non li sovrascrive. In `test_runs` le run si confrontano con TS fino all'ingresso in una stanza di boss rifatto; dopo valgono nuovi vettori registrati da Godot (`golden/bosses_gd.json`, rigenerati apposta da uno script, mai a mano). `test_bosses` si aggiorna ai nuovi attacchi. La versione TS resta com'è, come archivio.
- **B — Si rifà ogni boss anche in TS** (`src/game/sim/boss.ts`) e si rigenera tutto con `npm run golden`. Tiene la parità completa, ma raddoppia il lavoro per ogni boss e obbliga a rifare anche i telegrafi del lato TS.

### Com'è implementato (Organaro)

- **Dati**: `godot/data/json/bosses_gd.json` sostituisce la voce esportata da TS (`GameData._bosses()`), con i testi nuovi in `I18N`. Campi nuovi: `gd`, `console`, `home`; per fase `form`, `move`, `speedMul`, `transition`, `cycle`; per attacco `gesture`, `look`, `bulletR`, `spent`, `then`, `wave`, `flip`.
- **Sim** (`boss_sys.gd`): cicli per fase, combo (`then`), sfinimento (`spent`), invulnerabilità durante le trasformazioni (solo boss `gd`), verbi nuovi `rows`, `fugue`, `keys`, `held`; zone rettangolari in `env_sys.gd` e il bot che ne esce di lato. I boss non rifatti si comportano come prima (stessi vettori TS).
- **Vista** (`view/boss_view.gd`): pose per gesto, trasformazioni, morte, consolle, buio della terza fase, tasti, colonne d'acqua, proiettili croma / goccia / nota. `world_view.gd` lo chiama in sei punti.
- **Arte**: `art/aseprite/organaro.lua` → `boss2_organaro.png/.json` (33 animazioni 80×72), `organaro_console.png`, `organaro_fx.png`.
- **Ritocchi dopo la scheda**: il boss siede più in basso (y 86) e la consolle è più scura, perché si staccasse dal fondo; nel cambio "Sott'acqua" affonda dritto nell'acqua a livello del pavimento e riemerge (prima la linea dell'acqua saliva sul corpo fermo); la musica usa le tre fasi già previste da `music.gd`.
- **Vita 6200 → 9000**: con 6200 lo scontro durava 36–54 s nelle run del bot (obiettivo 90–110). Con 9000 dura 48–77 s; con 11000 62–93 s ma il bot moriva. I danni subiti dal bot sono alti (27–95 su 100): la taratura va confermata giocando, il bot non legge bene Tastiera e Fuga.
- **Screenshot**: `docs/plan/boss-shots/organaro/` (fasi 1–3, i due cambi, morte, fogli dell'arte).
- **Golden**: `test_runs` e `test_configs` confrontano con TS fino alla stanza del boss rifatto, poi con `golden/runs_gd.json` (8 run) e `golden/configs_gd.json` (4 run), registrati da `tests/gen_runs_gd.gd`. Suite completa: 150 test passati. Tutte le run di `runs.json` hanno seed `RUN-G3`, che porta all'Organaro nella Navata: da lì in poi quelle run sono verificate contro Godot, non più contro TS.

---

## 5. Scheda: l'Acquasantiera (approvata, implementata)

Secondo boss della Navata: uno dei tre che possono chiudere il bioma, quindi 3 fasi come l'Organaro. Deve essere **diverso dall'Organaro**: lui sta fermo e suona, i suoi attacchi sono canne, tasti e spirali. Lei è il **rito dell'aspersione**: gocce lanciate ad arco, pozze d'acqua benedetta che restano a terra, anelli d'acqua che si allargano. Lui scurisce la stanza; lei la riempie di riflessi.

### Concetto

Un angelo di marmo, come quelli che reggono le acquasantiere all'ingresso delle chiese. Regge una grande **conchiglia di marmo** piena d'acqua e un **aspersorio** (il bastone con la sfera bucata). L'acqua della Navata l'ha svegliato. Ripete all'infinito il gesto dell'aspersione: tre colpi a croce, a sinistra, a destra e in basso, mentre si sente l'antifona *Asperges me*. Ogni fase toglie un pezzo di pietra. Alla fine resta solo l'acqua che c'era nella conchiglia, in piedi, con l'aureola dell'angelo che le galleggia sopra.

**Palette**: marmo bianco-grigio con venature e muschio, oro sbiadito per l'orlo della conchiglia e l'aureola, acqua ciano chiaro. Accento: riflessi bianco-oro sull'acqua benedetta, per distinguerla dall'acqua sporca della Navata.

### Scenografia

- **Il fonte**: una vasca battesimale rotonda (96×40) al centro-alto della stanza, con il bordo di marmo intarsiato. In fase 1 l'angelo ci sta dentro. Resta in scena per tutto lo scontro: in fase 2 trabocca, in fase 3 è asciutto e crepato.
- **Pozze benedette** (fase 2): quattro pozze rotonde d'acqua con riflessi dorati, sempre negli stessi punti della stanza. Sono ambiente (ciano), non fanno danno: da lì escono gli attacchi.
- **Riflessi** (fase 3): luce d'acqua che ondeggia sul pavimento e sui pilastri. La stanza diventa più chiara, non più buia.

### Fasi

| | Fase 1 — *Asperges* | Fase 2 — *Il fonte trabocca* | Fase 3 — *Acqua viva* |
|---|---|---|---|
| Vita | 100% → 65% | 65% → 30% | 30% → 0 |
| Forma | angelo di marmo intero nel fonte, conchiglia e aspersorio | esce dal fonte, crepato, un'ala spezzata, la conchiglia che trabocca | il marmo crolla: una figura velata d'acqua, l'aureola sopra la testa |
| Movimento | fermo nel fonte | si sposta solo tuffandosi da una pozza all'altra | scivola veloce per la stanza |
| Pausa tra attacchi | 70 tick | 50 | 36 |
| Stanza | asciutta, fonte pieno | quattro pozze benedette, il fonte trabocca | riflessi d'acqua ovunque, fonte vuoto |
| Musica | antifona lenta | entra il ritmo | più veloce, coro pieno |

### Move set

**Fase 1 — Asperges** (ciclo: due a caso tra *Aspersione* e *Conchiglia*, poi sempre *Battesimo*)

1. **Aspersione** — *posa*: alza l'aspersorio e lo scuote tre volte. *Colpo*: tre archi di 7 gocce lanciate in alto, in sequenza: verso sinistra, verso destra e verso di te (il segno di croce). Le gocce cadono a terra. *Telegrafo*: un piccolo cerchio dove cadrà ogni goccia, 36 tick. Danno 12. Si legge come "tre strisce di cerchi, una dopo l'altra", e il varco sta tra un arco e l'altro.
2. **Conchiglia** — *posa*: inclina la conchiglia verso di te con tutte e due le mani. *Colpo*: l'acqua si rovescia in un ventaglio di 11 gocce a **velocità diverse**, più veloci al centro e più lente ai lati. Così il ventaglio si piega in una curva (un *glissando*). Il varco è ai lati. *Telegrafo*: lingua d'acqua a terra nella direzione del getto, 34 tick. Danno 11.
3. **Battesimo** — *posa*: immerge la conchiglia nel fonte e la solleva. *Colpo*: un anello di 28 gocce lente che si allarga dal fonte, con **un varco** rivolto lontano da te. Dopo 30 tick ne parte un secondo con il varco dall'altra parte: devi passare attraverso il primo e poi girare. *Telegrafo*: il fonte ribolle e il bordo si illumina dove ci sarà il varco, 40 tick. Danno 11.
   - **Finestra**: dopo il Battesimo resta curvo sul fonte, *sfinito*, per 60 tick.

**Cambio 1 — "Trabocca"** (150 tick, invulnerabile). Si appoggia al bordo e il fonte si crepa. Mentre l'angelo esce, l'acqua trabocca in quattro rivoli che si fermano in quattro pozze. Gli si spezza un'ala, che cade nell'acqua. Banner **TRABOCCA**.

**Fase 2 — Il fonte trabocca** (ciclo: due a caso tra *Aspersione II* e *Conchiglia II*, poi *Tuffo*, poi *Canone delle fonti*; dalla fase 2 il *Tuffo* lega subito una *Conchiglia*)

4. **Tuffo** — *posa*: si tuffa a testa in giù nella pozza sotto di lui. *Colpo*: sparisce e riemerge dalla pozza **più vicina a te**: schianto (r 34) più un anello di 10 gocce. *Telegrafo*: la pozza d'arrivo ribolle e il cerchio rosa si stringe, 44 tick. Danno 20 / 10. Così si vede in anticipo da dove esce.
5. **Canone delle fonti** *(gioca col canone)* — *posa*: braccia aperte, l'aureola si accende. *Colpo*: la prima pozza spara una raffica a 8 direzioni. Due battute dopo (30 tick) la seconda pozza spara **la stessa raffica ruotata di mezzo passo**, poi la terza e la quarta, in senso orario. Sono quattro voci che entrano una dopo l'altra. *Telegrafo*: la pozza che sta per sparare si illumina d'oro 24 tick prima. Danno 10.
6. **Aspersione II** — quattro archi (la croce più uno verso di te), 9 gocce ciascuno.
7. **Conchiglia II** — due ventagli a curva, uno a sinistra e uno a destra, che si incrociano davanti a lui.
8. **Battesimo II** — da una pozza a caso, 3 anelli con il varco che gira. Poi *sfinito* 50 tick.

**Cambio 2 — "Acqua viva"** (120 tick). Si ferma al centro e il marmo si crepa dal basso. La pietra cade a pezzi nell'acqua. Dalla conchiglia rotta si alza in piedi l'acqua, in forma di figura velata. L'aureola si stacca dall'angelo caduto e le si posa sopra. Le pozze si prosciugano e la stanza si riempie di riflessi. Banner **ACQUA VIVA**.

**Fase 3 — Acqua viva** (ciclo veloce: uno a caso tra *Scia* e *Pioggia benedetta*, poi *Gorgo*, poi *Battesimo III*)

9. **Scia** — *posa*: si piega in avanti come un'onda. *Colpo*: tre scatti verso di te. Ogni scatto lascia una **scia di 6 gocce ferme** che dopo 20 tick schizzano ai lati, perpendicolari alla scia. *Telegrafo*: linea sottile della corsa, 30 tick il primo scatto e 20 i successivi. Danno 18 al contatto, 10 le gocce.
10. **Pioggia benedetta** — *posa*: alza le braccia e l'aureola si alza. *Colpo*: 16 gocce grandi cadono dall'alto in tutta la stanza, una su di te, una ogni 4 tick. *Telegrafo*: cerchio con riflesso dorato, 36 tick. Danno 16.
11. **Gorgo** — *posa*: gira su sé stessa, il velo si avvolge. *Colpo*: un mulinello ti **tira verso di lei** per 90 tick mentre lancia due spirali lente di gocce. Lo scatto annulla il risucchio. Alla fine c'è uno schianto attorno a lei (r 40). *Telegrafo*: cerchi concentrici che ruotano sul pavimento, rosa al bordo dello schianto. Danno 10 / 18.
12. **Battesimo III** — anelli con **due** varchi opposti che girano in versi contrari. Poi *sfinito* 40 tick.

**Morte** (2 s): la figura d'acqua si accascia nel fonte vuoto e lo riempie. L'aureola cade nell'acqua e si spegne. Restano solo il fonte pieno e immobile e i riflessi che si calmano.

### Telegrafi e proiettili nuovi

| Elemento | Forma | Colore |
|---|---|---|
| Gocce lanciate (Aspersione, Pioggia) | cerchio piccolo a terra che si stringe, poi schizzo (anim. 5 f) | rosa il cerchio, bianco-ciano lo schizzo |
| Conchiglia | lingua d'acqua a terra a ventaglio | ciano, bordo rosa |
| Pozze benedette | ovale con riflesso dorato che pulsa; si illumina d'oro quando sta per sparare | ciano + oro |
| Battesimo | il bordo del fonte (o della pozza) illuminato nel punto del varco | oro |
| Gorgo | cerchi concentrici che ruotano, bordo dello schianto | ciano, bordo rosa |
| Goccia benedetta (proiettile principale) | goccia 6×7 con un riflesso dorato a croce, contorno scuro | bianco-ciano |
| Spruzzo (Conchiglia, Scia) | goccia 4×4 | ciano |

### Pose e animazioni (Aseprite, Lua headless)

- **Acquasantiera 64×64**, 3 forme (angelo intero / crepato con un'ala sola / figura d'acqua). Per ogni forma: `idle` (8 f: l'acqua della conchiglia ondeggia, l'aspersorio dondola; in fase 3 il velo scorre), `cast_asperge`, `cast_versa`, `cast_immerge`, `cast_alza` (6 f), gli `act_*` corrispondenti (4 f), `spent` (6 f).
- `trans1` (16 f: il fonte si crepa, esce, l'ala cade), `trans2` (14 f: il marmo crolla, l'acqua si alza in piedi, l'aureola passa sopra), `death` (16 f).
- **Fonte 96×40**: pieno / traboccante / vuoto e crepato. **Pozza** 32×14 (4 f di riflesso più lo stato acceso). Proiettili e schizzi.
- File nuovo `art/aseprite/acquasantiera.lua`, sullo stampo di `organaro.lua`.

### Numeri

Vita **9000**, come l'Organaro dopo la misura col bot. Moltiplicatore di danno 1. Obiettivo: 90–110 s. Lo misuro col bot dopo averla fatta e ritocco come per l'Organaro.

### Cosa cambia nel codice

- **Verbi nuovi**:
  - `sprinkle` (archi di gocce lanciate che cadono in sequenza);
  - `glissando` (ventaglio con velocità diverse);
  - `pools` (raffiche dalle pozze in canone);
  - `dive` (tuffo da pozza a pozza);
  - `wake` (scatti che lasciano una scia).
- **Riuso, con i parametri del boss**: `held` (anelli con varco, che deve poter partire da un fonte o da una pozza), `rain` (pioggia), `pull` più `spiral` (gorgo).
- **Nuovo nello stato del boss**: le pozze (quattro punti fissi della stanza, salvati nella stanza e non casuali) e l'effetto d'ingresso `pools`.
- **Vista**: `boss_view.gd` disegna fonte, pozze, riflessi della fase 3 e i nuovi telegrafi; nessun aggancio nuovo in `world_view.gd`.
- **Golden**: come per l'Organaro. Le run dei golden che incontrano l'Acquasantiera passano a `runs_gd.json` / `configs_gd.json` da quella stanza.

### Com'è implementata (Acquasantiera)

- **Dati** in `bosses_gd.json`: `font` (centro del fonte), `home`, `pools` (le quattro pozze, punti fissi in senso orario). Fasi con `move` `console` / `still` / `float`, ingressi `pools` e `dry`.
- **Sim**: verbi nuovi `sprinkle`, `glissando`, `pools`, `wake` (con le gocce in `BossState.trail`), `whirl`. Il Tuffo è `leap` con `pool: 1`. `held` ha in più `holeAt`, `holes: 2` e `bulletR`, `rain` ha `kind`. Tutto è attivo solo se l'attacco ha quei campi, quindi gli altri boss non cambiano.
- **Vista** (`boss_view.gd`): fonte pieno / traboccante / vuoto, con il bordo davanti disegnato sopra l'angelo quando ci sta dentro. Poi pozze che si accendono d'oro prima di sparare, riflessi della fase 3, gocce lanciate (cerchio rosa e goccia che cade, poi lo schizzo), lingua d'acqua della Conchiglia, linea della Scia, cerchi del Gorgo, proiettili benedetta / spruzzo.
- **Ritocchi dopo la misura col bot** (Acquasantiera al posto dell'Organaro nelle run RUN-G3):
  - con i numeri della scheda il bot moriva in 2 run su 4. Il danno veniva dalle gocce lente rimaste in giro e dalla Scia;
  - Battesimo: 24 gocce per anello invece di 28, più veloci (72–74);
  - Conchiglia: 9 e 7 gocce, lati meno lenti;
  - Scia: più lenta e annunciata prima.
- **Esito**: 50–85 s, ancora 2 morti su 4 con armi diverse da run a run. La misura col bot è rumorosa: la difficoltà va confermata giocando. Vita 9000 come l'Organaro.
- **Screenshot**: `docs/plan/boss-shots/acquasantiera/`.

---

## 6. Scheda: il Corale Affogato (approvata, implementata)

Terzo boss della Navata, 3 fasi. Deve distinguersi dagli altri due e dalla cantoria (mini-boss):
- **l'Organaro** suona: canne, tasti, spirali;
- **l'Acquasantiera** benedice: gocce ad arco, pozze, anelli;
- **la cantoria** ha tre coristi, ognuno con il suo attacco;
- **il Corale** è **lo spartito**: il pavimento diventa un rigo musicale e i proiettili sono note che scorrono sulle sue linee. Gli attacchi sono melodie (un serpente di note), righi da attraversare e cadenze lungo le linee.

### Concetto

In italiano *corale* è anche il **libro corale**: l'antifonario enorme da cui cantava tutto il coro, posato su un leggio al centro del presbiterio. Questo è annegato con il coro. Le pagine fradice sono piene di **neumi**, le note quadrate del canto gregoriano, che colano via come inchiostro. Il leggio d'ottone ha la forma di un **pellicano**, simbolo antico delle chiese. Il libro canta sbattendo le pagine come una bocca. Il coro annegato gli risponde dagli stalli.

**Palette**: pergamena ingiallita e bagnata, inchiostro nero e rosso (i neumi e le rubriche), ottone del leggio, acqua verde-blu della Navata. Accento: rosso delle rubriche, che segna gli attacchi.

**Proiettili**: il gregoriano si scrive su **quattro** linee, non cinque. Il rigo del Corale ha quindi 4 corsie, ed è un dettaglio che lo distingue dal pentagramma comune.

### Scenografia

- **Il leggio-pellicano** (fase 1) al centro-alto, con il libro aperto sopra.
- **Gli stalli del coro** (dalla fase 2): due file di stalli di legno lungo le pareti sinistra e destra. Dietro ci sono teste e mani di coristi annegati che emergono dall'acqua. Si accendono quando il coro risponde.
- **Il rigo** (fase 3): le quattro linee restano disegnate sul pavimento per tutta la fase, come guide in inchiostro. È la stanza stessa a diventare uno spartito.

### Fasi

| | Fase 1 — *Introito* | Fase 2 — *Responsorio* | Fase 3 — *Dies irae* |
|---|---|---|---|
| Vita | 100% → 65% | 65% → 30% | 30% → 0 |
| Forma | libro aperto sul leggio, pagine che respirano | il leggio cade e il libro vola sbattendo le pagine come ali | la rilegatura si spezza: le pagine sciolte girano attorno al dorso |
| Movimento | fermo sul leggio | vola lento, alto nella stanza | vola più veloce, verso di te |
| Pausa tra attacchi | 64 tick | 48 | 36 |
| Stanza | asciutta | gli stalli con il coro annegato | il rigo inciso sul pavimento, luce rossa delle rubriche |
| Musica | canto gregoriano a una voce | il coro risponde (due voci alternate) | tutto il coro, veloce |

### Move set

**Fase 1 — Introito** (ciclo: due a caso tra *Melisma* e *Tetragramma*, poi sempre *Amen*)

1. **Melisma** — *posa*: le pagine si gonfiano, i neumi si staccano dalla pagina. *Colpo*: un **serpente** di 24 neumi verso di te, sparati uno ogni 3 tick. L'angolo ondeggia come una melodia, su e giù, quindi la scia disegna una linea ondulata da attraversare negli avvallamenti. *Telegrafo*: una linea tratteggiata rossa (la rubrica) traccia la melodia per 30 tick. Danno 11.
2. **Tetragramma** — *posa*: il libro batte il tempo chiudendosi a metà. *Colpo*: le 4 corsie orizzontali della stanza si accendono, 3 su 4. Quella libera si sposta di una corsia a ogni battuta, come una melodia che sale e scende, per 3 battute. *Telegrafo*: le linee del rigo e la chiave di do all'inizio della corsia; la libera resta senza segno. 40 tick la prima, 32 le altre. Danno 16.
3. **Amen** — *posa*: il libro si spalanca, tutte le pagine in piedi. *Colpo*: la cadenza a due accordi. Nel primo, i neumi corrono **lungo le corsie** 1 e 3 da sinistra a destra; nel secondo, lungo la 2 e la 4 da destra a sinistra. Ci si salva stando **tra** le linee e spostandosi al secondo accordo. *Telegrafo*: le corsie si colorano dal lato da cui partono, 36 tick. Danno 12.
   - **Finestra**: dopo l'Amen il libro si richiude a metà, *sfinito*, per 60 tick.

**Cambio 1 — "Responsorio"** (150 tick, invulnerabile). Il pellicano del leggio si piega e cade. Il libro si stacca e prende il volo sbattendo le pagine. Lungo le pareti salgono dall'acqua gli stalli, con il coro annegato. Banner **RESPONSORIO**.

**Fase 2 — Responsorio** (ciclo: *Versetto*, uno a caso tra *Melisma II* e *Tetragramma II*, *Coro*, uno a caso, *Amen II*)

4. **Versetto e risposta** *(gioca col canone)* — *posa*: il libro canta verso di te. *Colpo*: il **versetto** è un ventaglio di 7 neumi dal libro. 40 tick dopo **il coro risponde dagli stalli**: lo stesso ventaglio parte da sinistra e da destra, mirato a dove sei. Sono tre frasi uguali da tre punti diversi, e si incrociano. *Telegrafo*: lo stallo che risponderà si accende di rosso durante il versetto. Danno 11.
5. **Melisma II** — due serpenti che si inseguono, sfasati di mezza melodia.
6. **Tetragramma II** — la corsia libera fa 4 passi più rapidi (28 tick).
7. **Coro** — *posa*: il libro chiama, le pagine indicano gli stalli. *Colpo*: dagli stalli escono 2 coristi annegati (i nemici `corista` / `sordina` di oggi). Al massimo 4 in campo.
8. **Amen II** — tre accordi invece di due. Poi *sfinito* 50 tick.

**Cambio 2 — "Dies irae"** (120 tick). Il libro si ferma al centro e la rilegatura si spezza con uno schiocco. Le pagine si sciolgono e prendono a girare attorno al dorso. Le quattro linee del rigo si incidono sul pavimento in inchiostro rosso. Gli stalli tacciono e affondano. Banner **DIES IRAE**.

**Fase 3 — Dies irae** (ciclo veloce: *Pagine*, uno a caso tra *Contrappunto* e *Tetragramma III*, *Amen III*)

9. **Pagine** — *posa*: il dorso gira e le pagine si allargano. *Colpo*: 10 pagine in orbita attorno al libro (verbo `orbit` di oggi). Partono **una alla volta** verso di te, ogni 8 tick, non tutte insieme. *Telegrafo*: la pagina che sta per partire si piega verso di te, 20 tick. Danno 12.
10. **Contrappunto** — due melismi **speculari**: uno sale mentre l'altro scende, e si incrociano a metà della stanza. Il varco è nei punti in cui le due linee si allontanano. Danno 11.
11. **Tetragramma III** — corsie sul rigo inciso, passo di 24 tick.
12. **Amen III** — quattro accordi alternati, il secondo e il quarto con le corsie scambiate. Poi *sfinito* 40 tick.

**Morte** (2 s): il libro si chiude di colpo e le pagine sciolte ci ricadono dentro. Il rigo sul pavimento sbiadisce e il libro affonda in una pozza d'inchiostro.

### Telegrafi e proiettili nuovi

| Elemento | Forma | Colore |
|---|---|---|
| Rigo (Tetragramma, Amen) | 4 linee orizzontali, chiave di do a sinistra; la corsia che colpisce si riempie | inchiostro scuro, riempimento rosa |
| Melisma | linea tratteggiata ondulata dal libro verso di te | rosso rubrica |
| Stallo che risponde | lo stallo si accende, i coristi aprono la bocca | rosso + ambra |
| Pagina in partenza | la pagina si piega e trema | pergamena, bordo rosa |
| Neuma *punctum* (proiettile principale) | quadratino 6×6, contorno scuro, nucleo chiaro | pergamena con bordo nero |
| Neuma *virga* (Amen) | quadratino con l'asta, 6×8 | pergamena, asta rossa |
| Pagina (Pagine) | foglio 8×10 con due righe di neumi | pergamena |

### Pose e animazioni (Aseprite, Lua headless)

- **Corale 64×64**, 3 forme: libro sul leggio-pellicano, libro in volo con le pagine come ali, libro sciolto con le pagine in orbita. Per ogni forma: `idle` (8 f: le pagine respirano, gocce d'inchiostro), `cast_canta`, `cast_batte`, `cast_chiama`, `cast_amen` (6 f), gli `act_*` (4 f), `spent` (6 f: libro mezzo chiuso, pagine flosce).
- `trans1` (16 f: il pellicano cade, il libro vola), `trans2` (14 f: la rilegatura si spezza, le pagine si allargano), `death` (16 f: si chiude, affonda nell'inchiostro).
- **Leggio-pellicano** 48×48 (in piedi / caduto). **Stalli** 32×96, uno per lato (spenti / accesi), con le teste dei coristi. **Rigo** sul pavimento disegnato da `boss_view.gd`. Proiettili: punctum, virga, pagina.
- File nuovo `art/aseprite/corale.lua`, sullo stampo degli altri due.

### Numeri

Vita **9000**, come gli altri due. Danni secondo la regola 12. Misura col bot e ritocco come per l'Acquasantiera.

### Cosa cambia nel codice

- **Verbi nuovi**:
  - `melisma` (serpente di proiettili ad angolo ondulato; `mirror: 1` per il Contrappunto);
  - `respond` (ventaglio dal boss, poi lo stesso dagli stalli, fissi in `def.stalls`);
  - `cadence` (proiettili lungo le corsie, a coppie alternate).
- **Verbi esistenti allargati**:
  - `staff`: con `lanes` (4) e `walk`, la corsia libera si sposta di un passo invece di essere casuale. Il comportamento di oggi resta quando mancano;
  - `orbit`: con `stagger`, partono una alla volta;
  - `summon` con un tetto.
- **Effetti d'ingresso**: `stalls` (fase 2) e `staff` (fase 3, il rigo inciso, solo vista).
- **Vista**: leggio, stalli, rigo, telegrafi nuovi, proiettili; tutto in `boss_view.gd`.
- **Golden**: come per gli altri due.

### Implementazione

- **Dati**: `godot/data/json/bosses_gd.json`, voce `corale`, vita 9000. Fissi: `lectern` [240,80] e `stalls` (due punti, uno per parete, a y 138).
- **Sim** (`boss_sys.gd`):
  - verbi nuovi `melisma` (serpente ondulato; `snakes`, `delay`, `mirror`), `respond` (ventaglio dal libro, poi dagli stalli) e `cadence` (accordi lungo le corsie, alternati da sinistra e da destra);
  - `staff` accetta `lanes` e `walk`: la corsia libera parte da quella del giocatore e si sposta di un passo a ogni battuta, rimbalzando sui bordi;
  - `orbit` accetta `stagger` (le pagine partono una alla volta, mirate) e `look`;
  - `summon` accetta `max` (tetto agli evocati vivi) e `fromStalls` (i coristi escono dagli stalli);
  - effetti d'ingresso `stalls` e `staff`, con i campi `stalls_on` e `staff_on` in `BossState`.
- **Arte**: `art/aseprite/corale.lua` scrive:
  - `boss2_corale.png/.json` (33 animazioni, gesti `canta`, `batte`, `chiama`, `amen`);
  - `corale_stalls.png` (stalli spenti e accesi);
  - `corale_fx.png` (punctum, virga, pagina, chiave di do, leggio caduto).
- **Vista** (`boss_view.gd`):
  - stanza del coro: leggio caduto, stalli che salgono dall'acqua e si accendono quando rispondono o evocano, rigo rosso inciso nella fase 3;
  - corsie del Tetragramma come rigo che si riempie e poi si copre d'inchiostro con i neumi;
  - telegrafi della melodia, del versetto, dell'Amen (corsie colorate dal lato di partenza) e della pagina in partenza.
- **Test**: `test_corale_rigo_responsorio_e_dies_irae` verifica che:
  - la corsia libera si sposti di un passo;
  - l'Amen corra lungo le corsie e la finestra di sfinimento arrivi solo dopo l'Amen;
  - il coro risponda dagli stalli e i coristi siano al massimo 4;
  - nella fase 3 il rigo sia inciso e gli stalli spenti, si vedano tutti e quattro gli attacchi e le pagine partano una alla volta.
- **Misura col bot** (seed RUN-G3, valori della scheda):

  | Arma | Durata | Vita persa | Esito |
  |---|---|---|---|
  | diapason | 59 s | 23 | vinto |
  | arco | 52 s | 22 | vinto |
  | campane | 94 s | 33 | vinto |
  | metronomo | 71 s | 22 | vinto |

  È il più clemente dei tre boss della Navata. I danni sono sparsi tra melisma, contrappunto, versetto e pagine. Va confermato giocando.
- **Screenshot**: `docs/plan/boss-shots/corale/` (11: tre attacchi per fase, i due cambi, la morte).

---

## 7. Scheda: il Sagrestano (mini-boss, approvata, implementata)

Mini-boss della Navata: 2 fasi, scontro breve (35–50 s). L'arte delle pose di base è della sessione della Navata (`art/aseprite/navata_minibosses.lua`, 48×48 in celle 64×60): tonaca viola, mazzo di chiavi d'oro alla cintura, asta col pomo d'ottone. Nella forma 2 ha gli occhi accesi e la croce verde. Questa scheda aggiunge il move set e la lista dei gesti da disegnare.

### Concetto

Il sagrestano è il **custode**: ha le chiavi di ogni porta e l'asta per accendere e spegnere le candele. Non canta e non suona. Il suo tema è **chiudere**: lancia le chiavi, sbarra le porte, spegne la luce. Le sue chiavi sono chiavi di porta; i "tasti" dell'Organaro sono un'altra cosa.

**Proiettili**: il **mazzo** (8×8, anello d'ottone con tre chiavi, ruota su sé stesso) e la **chiave** singola (6×3). Ottone con contorno scuro.

### Fasi

| | Fase 1 — *Le chiavi* | Fase 2 — *Serrata* |
|---|---|---|
| Vita | 100% → 45% | 45% → 0 |
| Forma | curvo, l'asta in mano | occhi viola accesi, la croce verde sul petto (arte già fatta) |
| Movimento | ti insegue piano | ti insegue più deciso |
| Pausa tra attacchi | 56 tick | 40 |
| Stanza | come sempre | metà della stanza può essere sbarrata (vedi *Serrata*) |

### Move set

**Fase 1** (ciclo: uno a caso tra *Affondo* e *Campanello*, poi sempre *Mazzo*)

1. **Affondo** — *posa*: arretra con l'asta abbassata come una lancia. *Colpo*: due cariche in linea retta (verbo `charge` di oggi). *Telegrafo*: la linea della corsa, 40 tick. Danno 18.
2. **Campanello** — *posa*: suona il campanello della sagrestia. *Colpo*: arrivano 2 `sordina`, al massimo 3 vive. Nessun danno diretto.
3. **Mazzo** — *posa*: fa roteare il mazzo di chiavi sopra la testa. *Colpo*: lancia il mazzo verso di te. Il mazzo va lontano, curva e **torna da lui** passando di lato, come un boomerang. Lungo l'andata perde 4 chiavi singole che restano ferme per 1 s, poi partono verso di te. *Telegrafo*: un arco tratteggiato rosa con il percorso di andata e ritorno, 36 tick. Danno: mazzo 14, chiave 10.
   - **Finestra**: quando il mazzo torna, lui lo afferra goffamente e resta *sfinito* 60 tick.

**Cambio — "Serrata"** (90 tick, invulnerabile). Gira una chiave nell'aria e si sente il rumore di tutte le serrature della chiesa. Gli si accendono gli occhi e compare la croce verde. Banner **SERRATA**.

**Fase 2** (ciclo: *Serrata*, uno a caso tra *Affondo II* e *Campanello*, *Mazzo II*)

4. **Serrata** — *posa*: alza la chiave e la gira. *Colpo*: una cancellata di ferro cala su **un terzo della stanza**, a sinistra o a destra, e resta chiusa per 4 s. Chi ci resta dentro prende danno a ogni secondo. Si combatte nei due terzi rimasti. *Telegrafo*: l'ombra delle sbarre sul pavimento, rosa, 48 tick. Danno 16 al secondo.
   - **Combo**: subito dopo la Serrata parte l'attacco successivo, con la stanza più stretta.
5. **Affondo II** — tre cariche, la terza più lunga.
6. **Mazzo II** — **due** mazzi, uno curva a sinistra e uno a destra. Si incrociano al ritorno e ti stringono a tenaglia. Poi *sfinito* 50 tick.

**Morte**: animazione già fatta. Cade in avanti, l'asta rotola via e le chiavi si spargono nell'acqua.

### Pose da disegnare (alla sessione della Navata, dopo l'ok)

Per `f1_` e `f2_`, `cast_` 6 f e `act_` 4 f:
- `lancia`: fa roteare il mazzo, poi lo lancia;
- `affonda`: abbassa l'asta, poi la spinge;
- `suona`: alza il campanello, poi lo scuote;
- `chiude`: alza la chiave, poi la gira (solo `f2_`).

Proiettili `mazzo` e `chiave` e l'ombra della cancellata li disegno io in `boss_view.gd` / Lua.

### Numeri

Vita **2400** (oggi 1500), da misurare col bot per stare tra 35 e 50 s.

---

## 8. Scheda: la Cantoria (mini-boss, approvata, implementata)

Mini-boss della Navata: 2 fasi, scontro breve. L'arte di base è già fatta: un balcone di legno sospeso con tre coristi annegati, sinistro, centrale e destro. Nella forma 2 il corista di sinistra non c'è più: è caduto in acqua.

### Concetto

Tre voci, ognuna con **il suo attacco** (proposta della sessione della Navata). Chi canta si **illumina**, ed è questo il telegrafo principale: si legge chi sta per cantare guardando il balcone. È un'idea diversa dal Corale: lì il libro canta e gli stalli ripetono la stessa frase; qui ogni voce ha una frase diversa e il grande attacco è il **canone a tre**.

**Proiettili**: la **nota** (5×5, testa di nota verde-acqua con contorno scuro) e la **goccia di nota** che cade (cerchio a terra, verbo `rain` con `kind` proprio).

### Le tre voci

| Voce | Attacco | Forma | Telegrafo |
|---|---|---|---|
| Sinistra (soprano) | **Acuto** | ventaglio stretto di 5 note veloci, mirato, 3 raffiche | il corista si accende, bocca aperta; linee del ventaglio |
| Centrale (contralto) | **Eco** | anello di 14 note con un varco di 3, poi un secondo anello girato di mezzo passo | si accende il centrale; cerchio che si allarga dal balcone |
| Destra (basso) | **Pioggia** | 8 note che cadono attorno a te, una ogni 6 tick | si accende il destro; cerchi rosa a terra |

Danni: note 11, pioggia 14.

### Fasi

| | Fase 1 — *A tre voci* | Fase 2 — *A due voci* |
|---|---|---|
| Vita | 100% → 45% | 45% → 0 |
| Forma | tre coristi | il sinistro è caduto, l'asse del balcone è rotta |
| Movimento | fermo, in alto al centro (è un balcone) | il balcone si stacca e va alla deriva per la stanza |
| Pausa tra attacchi | 56 tick | 40 |

### Move set

**Fase 1** (ciclo: due a caso tra *Acuto*, *Eco*, *Pioggia*, poi sempre *Canone*)

1. **Acuto**, 2. **Eco**, 3. **Pioggia**: come in tabella.
4. **Canone a tre** — *posa*: tutti e tre prendono fiato. *Colpo*: le tre voci cantano **una dopo l'altra**, a 24 tick di distanza: Acuto, poi Eco, poi Pioggia. I tre telegrafi si accendono in fila. *Telegrafo*: i tre coristi si accendono uno dopo l'altro.
   - **Finestra**: dopo il Canone i coristi chinano la testa, *sfiniti*, per 60 tick (arte già fatta).

**Cambio — "A due voci"** (90 tick, invulnerabile). L'asse sinistra del balcone si spezza e il soprano cade in acqua con uno spruzzo (arte già fatta). Il balcone si inclina e si stacca. Banner **A DUE VOCI**.

**Fase 2** (ciclo: uno a caso tra *Eco II* e *Pioggia II*, poi *Duetto*)

5. **Eco II** — due anelli più veloci, varco più stretto (2).
6. **Pioggia II** — 12 note, una ogni 5 tick.
7. **Duetto** — *posa*: le due voci rimaste cantano insieme. *Colpo*: Eco e Pioggia **nello stesso momento**. L'anello ha il varco dalla parte dove non cade la pioggia. Poi *sfinito* 45 tick.
8. **Lamento** (dal soprano caduto) — ogni tanto, durante la fase 2, nel punto in cui è caduto il soprano salgono 3 bolle che scoppiano in un piccolo ventaglio di 3 note. È la voce che manca, la fase si riconosce anche a orecchio. Non entra nel ciclo: parte ogni 5 s.

**Morte**: animazione già fatta. Il balcone crolla e affonda.

### Pose da disegnare (alla sessione della Navata, dopo l'ok)

`cast_` 6 f e `act_` 4 f:
- `sx`, `cx`, `dx`: si accende il corista di quel lato, bocca aperta;
- `tutti`: si accendono tutti quelli rimasti.

Per `f2_` non c'è `sx`.

### Numeri

Vita **2200** (oggi 1300), da misurare col bot.

---

### Cosa cambia nel codice (sezioni 7 e 8)

- **Verbi nuovi**:
  - `boomerang`: mazzi guidati tick per tick lungo un arco che torna al boss, con chiavi lasciate per strada;
  - `lock`: zona rettangolare di un terzo della stanza, con un avviso lungo e un danno a tempo;
  - `voices`: per la cantoria, lancia più attacchi del boss da tre punti del balcone con uno sfasamento (`canone`) o insieme (`duetto`). Ogni voce riusa `fan`, `ring` e `rain` di oggi, con il punto di partenza spostato;
  - `lament`: il colpo periodico che non entra nel ciclo.
- **Dati**: le due voci in `bosses_gd.json`, che cambiano i golden come per i boss maggiori (strada A).
- **Vista**: ombra della cancellata, mazzo e chiavi, note e luce dei coristi, in `boss_view.gd`. Le pose dei gesti arrivano dalla sessione della Navata in `mini_<id>.png`.

### Implementazione (sezioni 7 e 8)

- **Sim**:
  - `boomerang`: il mazzo segue un arco che torna al boss e lascia chiavi (`b.keys`) che partono dopo `delay`;
  - `lock`: la cancellata è una zona rettangolare con `rearm`, che `env_sys.gd` riarma ogni 60 tick finché resta chiusa. Con `combo` il prossimo attacco parte senza pausa;
  - `voice` e `voices`: le voci partono dai punti di `def.choir`. Il canone le sfasa, il duetto le fa cantare insieme;
  - `lament`: il lamento della fase 2, fuori dal ciclo, dal punto dove è caduto il soprano.
- **Vista**:
  - i mini-boss usano il foglio `mini_<id>` della sessione della Navata. Una posa che manca ripiega sull'attesa della stessa forma, finché non arrivano i gesti;
  - proiettili `mazzo`, `chiave` e `canto` in `minibosses_fx.png` (`art/aseprite/minibosses_fx.lua`);
  - ombra e sbarre della cancellata, note che cadono, luce sui coristi (`BossView.choir_lit`), bolle del lamento.
- **Numeri**:
  - **Sagrestano**: vita 3000; Affondo più lento (avviso 46, velocità 220, danno 16), perché il bot non schivava le cariche.
  - **Cantoria**: vita 2800.
  - Misurati col bot nella stanza del boss finale, quindi con la build di fine bioma: il Sagrestano dura 15–27 s, la Cantoria 17–36 s, e il bot vince sempre. A metà bioma, con una build più debole, dureranno di più. Da confermare giocando.
- **Screenshot**: `docs/plan/boss-shots/sagrestano/` (6) e `docs/plan/boss-shots/cantoria/` (7), rifatti con le pose dei gesti della sessione della Navata (`lancia`, `affonda`, `suona`, `chiude`; `sx`, `cx`, `dx`, `tutti`).

