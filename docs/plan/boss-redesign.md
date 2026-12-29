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
| Ottonaio (Canneto) | approvata, in gioco (§9) | `bosses_gd.json`, `boss_sys.gd`, `ottonaio.gd` (plant, pour, quench, scale; canne seminate, canali) | `art/aseprite/ottonaio.lua`, `ottonaio_room.lua` | `test_ottonaio`, `runs_gd.json` | `boss-shots/ottonaio/`: fasi 1–3, cambi, morte |
| Trombettiere (Canneto, mini) | approvata, in gioco (§10) | `bosses_gd.json`, `boss_sys.gd`, `trombettiere.gd` (rally, breath, ricochet; reclute in canone, canne che rispondono) | `art/aseprite/trombettiere.lua`, `trombettiere_room.lua` | `test_trombettiere`, `maps_gd.json` | `boss-shots/trombettiere/`: fasi 1–2, cambio, morte |
| Ventilabro (Canneto) | approvata, in gioco (§11) | `bosses_gd.json`, `boss_sys.gd`, `ventilabro.gd` (inhale, blow, gusts, vortex, valves, ances, apnea; vento, restituzione, strappi) | `art/aseprite/ventilabro.lua`, `ventilabro_room.lua` | `test_ventilabro`, `maps_gd.json` | `boss-shots/ventilabro/`: fasi 1–3, cambi, morte |
| Timpanista (Canneto, mini) | approvata, in gioco (§12) | `bosses_gd.json`, `boss_sys.gd`, `timpanista.gd` (halves, double, roll, stomp; smorzate, onde, caldaie, pausa) | `art/aseprite/timpanista.lua`, `timpanista_room.lua` | `test_timpanista`, `maps_gd.json` | `boss-shots/timpanista/`: pianta, mosse, cambio, morte |
| Fanfara (Canneto) | approvata, in gioco (§13) | `bosses_gd.json`, `boss_sys.gd`, `fanfara.gd` (volley, tread, countermarch, dacapo, crossing, muster, bassdrum, lastcall; strada, seconda fila, ascolto) | `art/aseprite/fanfara.lua`, `fanfara_room.lua` | `test_fanfara`, `maps_gd.json` | `boss-shots/fanfara/`: pianta, mosse, cambi, morte |
| Gran Bibliotecario (Biblioteca) | approvata, in gioco (§14) | `bosses_gd.json`, `boss_sys.gd`, `bibliotecario.gd` (shush, recall_cards, drawers, seize, patrol, shout, outcry; corridoi, cerchi che zittiscono anche lui, libro, ombre dei banchi, righe) | `art/aseprite/bibliotecario.lua`, `bibliotecario_room.lua` | `test_bibliotecario`, `runs_gd.json`, `maps_gd.json` | `boss-shots/bibliotecario/`: pianta, mosse, cambi, morte |
| Rilegatore (Biblioteca, mini) | approvata, in gioco (§15) | `bosses_gd.json`, `boss_sys.gd`, `rilegatore.gd` (sew, thimble, stitch, web; punti, nodi, angoli, spicchi, Voci cucite) | `art/aseprite/rilegatore.lua`, `rilegatore_room.lua` | `test_rilegatore`, `maps_gd.json` | `boss-shots/rilegatore/`: pianta, mosse, cambio, morte |
| Palinsesto (Biblioteca) | approvata, in gioco (§16) | `bosses_gd.json`, `boss_sys.gd`, `palinsesto.gd` (leaf, line, blots, rewrite, twodrafts, song; segni ricordati, fascia, note da leggere, Voci sbiadite, versi) | `art/aseprite/palinsesto.lua`, `palinsesto_room.lua` | `test_palinsesto`, `maps_gd.json` | `boss-shots/palinsesto/`: pianta, mosse, cambi, morte |
| Amanuense (Biblioteca, mini) | approvata, in gioco (§17) | `bosses_gd.json`, `boss_sys.gd`, `amanuense.gd` (trace, copy, spill, hum; passi ricalcati, colpi ricopiati, macchiato, nota che manca) | `art/aseprite/amanuense.lua`, `amanuense_room.lua` | `test_amanuense`, `maps_gd.json` | `boss-shots/amanuense/`: pianta, mosse, cambio, addio |
| Indice (Biblioteca) | approvata, in gioco (§18) | `bosses_gd.json`, `boss_sys.gd`, `indice.gd` (point, stamp, refer, forbid, enlist, errata, seealso; voce opposta, nome nell'elenco, riquadri proibiti) | `art/aseprite/indice.lua`, `indice_room.lua` | `test_indice`, `maps_gd.json` | `boss-shots/indice/`: pianta, mosse, cambio, addio |
| Campanone (Campanile) | approvata, in gioco (§19) | `bosses_gd.json`, `boss_sys.gd`, `campanone.gd` (peal, clapper, swoop, tumble, sevendays, unheard, counterpeal; anelli che tornano, aperture, battaglio a terra, buche fisse) | `art/aseprite/campanone.lua`, `campanone_room.lua` | `test_campanone`, `maps_gd.json` | `boss-shots/campanone/`: pianta, fase1, cambio1, fase2, fase3, addio |
| Contrappeso (Campanile, mini) | approvata, in gioco (§20) | `bosses_gd.json`, `boss_sys.gd`, `contrappeso.gd` (sway, twins, plumb, yank; specchio, catena, urto contro i pilastri) | `art/aseprite/contrappeso.lua`, `contrappeso_room.lua` | `test_contrappeso`, `maps_gd.json` | `boss-shots/contrappeso/`: pianta, fase1, cambio, fase2, addio |
| Carillonista (Campanile, mini) | approvata, in gioco (§21) | `bosses_gd.json`, `boss_sys.gd`, `carillonista.gd` (tune, notes, hops; Motivo, lastre, risposte) | `art/aseprite/carillonista.lua`, `carillonista_room.lua` | `test_carillonista`, `maps_gd.json` | `boss-shots/carillonista/`: pianta, fase1, cambio, fase2, addio |
| Orologio Rovescio (Campanile) | approvata, in gioco (§22) | `bosses_gd.json`, `boss_sys.gd`, `orologio.gd` (needles, rewind, hand, dash_hours, midnight, thirteen; orologio proprio, orme) | `art/aseprite/orologio.lua`, `orologio_room.lua` | `test_orologio`, `maps_gd.json` | `boss-shots/orologio/`: pianta, fase1, cambio1, fase2, cambio2, fase3, addio |
| Scampanio (Campanile) | approvata, in gioco (§23) | `bosses_gd.json`, `boss_sys.gd`, `scampanio.gd` (change, waves, stagger, await; movimento limp) | `art/aseprite/scampanio.lua`, `scampanio_room.lua` | `test_scampanio`, `maps_gd.json` | `boss-shots/scampanio/`: pianta, fase1, cambio1, fase2, cambio2, fase3, addio |
| Silenzio | approvata, in gioco (§24) | `bosses_gd.json`, `boss_sys.gd`, `silenzio.gd` (drone, bend, crown, fermata, shade, memories, breathe; varco, orma, risposte, pausa) | `art/aseprite/silenzio_boss.lua` | `test_silenzio`, `runs_gd.json` | `boss-shots/silenzio/`: pianta, fase1, fase2, fase3, fine, da_vicino |
| Prima Voce | approvata, in gioco (§25) | `bosses_gd.json`, `boss_sys.gd`, `prima_voce.gd` (fork, harp, chime, pulse, reflect, offer, follow, call, quartet; segni, sue Voci, nota accesa) | `art/aseprite/prima_voce.lua` | `test_prima_voce` | `boss-shots/prima_voce/`: pianta, fase1, fase2, fase3, fine, da_vicino |

---

Stanze dedicate e regola del movimento: `docs/plan/stanze-boss.md`.

Storia, fasi e mosse dei boss degli altri livelli: `docs/plan/storia-e-boss.md`.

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

---

## 9. Scheda: l'Ottonaio (approvata e realizzata)

> **Com'è in gioco, dove è diverso dalla scheda**
> - **Incudine e crogiolo** sono a (172, 88) e (308, 88), non a (196, 88) e (284, 88): lui è largo il doppio del previsto e ci finiva sopra. Al banco sta a y 92, x 196 o 284.
> - **Vita 34000** (25500 in gioco), non 22000: con 22000 il bot ci metteva 52 s di mediana. Ora 75 s su 16 scontri (43–145), senza accordare le canne. Proiettili insieme: al massimo 42, 18 e 45 nelle tre fasi.
> - **Decisi**: il Contrattempo resta (finestra di 100 tick con due canne accordate); durata cercata 70–100 s.
> - **Dopo la morte** il passaggio aspetta 270 tick (`passageWait`), così lo stampo fa in tempo a riempirsi e a suonare. Le canne restano in piedi, spente: sono ancora ostacoli.
> - **Canna accordata**: la linea di mira azzurra punta verso di lui.
> - **Gemello di `boss_view.gd`**: tutto il disegno della fonderia è in `view/ottonaio_view.gd`.

Primo boss del Canneto, 3 fasi. Storia approvata in `storia-e-boss.md` §3, stile in `canneto-art.md`. Deve essere diverso dai tre della Navata: loro suonano, benedicono e cantano **da soli**; lui ti riempie la stanza di canne **piantate dove sei passato**, e quelle canne puoi rubargliele.

### Concetto

Il fabbro che ha fuso ogni strumento della città. Quando arrivò il Silenzio cominciò a fondere canne senza fermarsi, perché finché l'ottone suona il Silenzio non entra. Lo stampo dell'unico strumento che contava, quello che sa quando smettere, è rimasto vuoto dietro di lui. Tutto lo scontro va verso quello stampo: ogni fase gli mette addosso più ottone, finché è lui il metallo che manca.

**Palette**: grembiule di cuoio bruciato, maschera da fonditore in ferro, camicia color cenere; ottone solo sul braccio. L'ottone sale di fase in fase, ma testa e grembiule restano scuri, così non si confonde con le canne. Accento: arancio-giallo del metallo fuso (`K.FIRE`).

### La regola dello scontro: le canne seminate

- **Nascono dove sei tu** quando lui batte. Il cerchio rosa resta lì 45 tick, poi la canna esce (danno 16, raggio 14). Chi continua a camminare non viene mai preso: è il consiglio della Custode, «le sue canne nascono sotto i tuoi piedi, non fermarti mai».
- **Suonano una alla volta, nell'ordine in cui sono nate**, una ogni due battiti (60 tick). Con 4 canne ognuna suona ogni 8 battiti, con 6 ogni 12. È il **canone**: il tuo percorso di prima ti spara addosso, in fila. Più canne vuol dire più punti di tiro, non più proiettili.
- **Ogni salva**: 3 note mirate (schema `mira`, danno del livello, circa 9). La prossima a suonare ha già le bocche socchiuse; nel battito prima della salva si accende d'arancio, come tutte le canne del livello.
- **Si accordano** con uno scatto nel battito della carica, come nel resto del Canneto. Una canna seminata e accordata però spara **3 note convergenti sull'Ottonaio**, ognuna **1% della sua vita**: una canna presa bene vale il 3%. Le canne comuni lasciano al boss meno dello 0,4% a nota.
- **Fanno da riparo**: fermano i colpi, anche quelli delle altre canne.
- **Al massimo 4** in fase 1 e **6** in fase 2. Oltre il limite, la più vecchia rientra nel pavimento quando esce la nuova.
- **Dove non possono nascere**: a meno di 36 px da un'altra canna, sui canali, contro lo stampo, sulla fila dove lui cammina, davanti all'ingresso. In quel caso nasce nel punto libero più vicino. Se è più lontano di 24 px, si sradica la canna più vicina a te e si ripianta quella: il cerchio rosa segna sempre il punto vero.

### Scenografia

Stanza dedicata `boss_ottonaio`, la fonderia. Pianta delle tre fasi: `boss-shots/ottonaio/pianta.png` (rosso lui, giallo le canne, azzurro la distanza per accordarle, bianco l'ingresso).

| Pezzo | Dove | Che cosa fa |
|---|---|---|
| **Stampo vuoto** | al centro contro la parete alta, 72×34, a (204, 22) | staffa di ferro in piedi con l'impronta di una tromba. Mobile dipinto: ferma chi cammina, non i colpi. Resta spento fino alla morte |
| **Incudine** | (196, 88), raggio 8 | ostacolo vero, ripara dai colpi. Da qui parte la Martellata |
| **Crogiolo** | (284, 88), raggio 9 | ostacolo vero, acceso in fase 1 e rovesciato dalla fase 2. Da qui parte la Colata |
| **Due canali** | x 140 e 340, larghi 12, da y 40 a 118 e da 158 a 236 | vuoti e scuri in fase 1: si vedono già. In fase 2 ci scorre il metallo |
| **Filo d'acqua** | angolo alto a sinistra | l'unica luce fredda: acqua della Navata. In fase 2 la usa per la Tempra |

Le quattro canne fisse di oggi spariscono: la stanza parte **vuota** e la riempie lui.

### Fasi

| | Fase 1 — *La fonderia* | Fase 2 — *Ottone fuso* | Fase 3 — *Lo stampo* |
|---|---|---|---|
| Vita | 100% → 65% | 65% → 30% | 30% → 0 |
| Forma | fabbro intero, un braccio d'ottone, martello in mano | maschera crepata e incandescente, ottone fino alla spalla e al petto, martello e secchio | quasi tutto d'ottone, senza martello: il braccio è una campana di tromba; restano di carne la testa e una mano |
| Movimento | cammina solo tra incudine e crogiolo (y 108) | lascia il banco e ti viene incontro, lento | più veloce, pesante: ogni passo lascia un'impronta calda (solo disegno) |
| Pausa tra attacchi | 64 tick | 48 | 36 |
| Stanza | canali vuoti | canali di metallo fuso, a intervalli | il metallo si raffredda: canali di ottone spento, si attraversano. Luce più bassa, brilla solo lui |
| Musica | il martello tiene il tempo | entrano gli ottoni | tutte le canne, più veloce |

### Move set

**Fase 1 — La fonderia** (ciclo fisso: *Semina* → *Martellata* all'incudine, *Semina* → *Colata* al crogiolo, poi *Martellata pesante*)

**Dove va dice che cosa farà**: se cammina verso l'incudine arriva il martello, se va al crogiolo arriva il metallo.

1. **Semina** (**nuovo**: `plant`) — *posa*: batte il tallone a terra e indica dove sei. *Colpo*: una canna, come sopra. *Telegrafo*: cerchio rosa, 45 tick, con l'ottone che ribolle nelle fughe. Danno 16.
2. **Martellata** — *posa*: martello sopra la testa con due mani. *Colpo*: schianto sull'incudine (raggio 38) e un anello di 16 scintille. *Telegrafo*: cerchio a terra, 44 tick. Danno 20 / 10.
3. **Colata** (**nuovo**: `pour`) — *posa*: infila il mestolo nel crogiolo e lo solleva. *Colpo*: 3 strisce di metallo fuso che partono dal crogiolo, a ventaglio verso di te, una ogni 16 tick. Ogni striscia scotta per 30 tick, poi si spegne in una crosta scura. *Telegrafo*: la striscia intera in rosa, 42 tick. Danno 18. Ci si salva **tra** le strisce.
4. **Martellata pesante** — *posa*: come la Martellata, ma gira su se stesso prima di colpire. *Colpo*: due anelli da 16, il secondo sfasato di mezzo passo dopo 30 tick. *Telegrafo*: 52 tick. Danno 22 / 10.
   - **Finestra**: il martello resta incastrato nell'incudine. *Sfinito* 60 tick.

**Cambio 1 — "Ottone fuso"** (150 tick, invulnerabile). Non riesce a staccare il martello, tira, e rovescia il crogiolo con la spalla. Il metallo corre nei canali da una parte e dall'altra. La maschera si crepa e dentro è incandescente. Le canne tacciono. Banner **OTTONE FUSO** (c'è già).

**I canali** (tutta la fase 2, fuori dal ciclo): si riempiono per 4 battiti e restano vuoti per 6, con 2 battiti di avviso rosa. Danno 14. Si passa sempre: in mezzo c'è un varco di 40 px, in alto e in basso altri 18, e lo scatto li attraversa.

**Fase 2 — Ottone fuso** (ciclo: *Semina doppia*, uno a caso tra *Ingranaggi* e *Martellata*, *Colata II*, *Tempra*)

5. **Semina doppia** — una canna dove sei, e 24 tick dopo una seconda dove sei arrivato. *Telegrafo*: 40 tick ciascuna.
6. **Ingranaggi** — *posa*: strappa una manciata di ruote dal petto e le lancia in aria. *Colpo*: 8 ingranaggi gli girano attorno per 70 tick, poi partono uno alla volta verso di te, ogni 10 tick. *Telegrafo*: quello che sta per partire si illumina. Danno 12.
7. **Colata II** — 5 strisce, dal mestolo che ora porta con sé.
8. **Tempra** (**nuovo**: `quench`) — *posa*: riempie il secchio al filo d'acqua e lo rovescia in aria. *Colpo*: **tutte le canne** si caricano insieme per **4 battiti**, poi sparano nello stesso istante. *Telegrafo*: vapore su ogni canna e bocche che si aprono in quattro scatti, uno per battito. Dopo, tacciono per 8 battiti.
   - **Finestra**: *sfinito* 60 tick.
   - **Contrattempo**: in quattro battiti si fa in tempo a scattare tre volte, quindi ad accordare fino a tre canne vicine. Se ne accordi **almeno due**, la salva lo piega: la finestra diventa di **100 tick**. È il momento migliore dello scontro.

**Cambio 2 — "Lo stampo"** (120 tick). Il martello gli si scioglie in mano. L'ottone risale dai canali e gli si chiude addosso, il braccio si apre in una campana di tromba. I canali si spengono. Se le canne sono meno di 6, ne spuntano altre in punti fissi. Banner nuovo **LO STAMPO**.

**Fase 3 — Lo stampo** (ciclo: *Colata viva*, uno a caso tra *Maglio* e *Ingranaggi*, *Ultima fusione*). Non semina più: restano le 6 canne, e continuano a suonare in fila.

9. **Colata viva** — *posa*: si piega in avanti, l'ottone gli cola dalle spalle. *Colpo*: tre scatti verso di te; ognuno lascia 6 gocce di metallo che dopo 24 tick schizzano ai lati. *Telegrafo*: linea della corsa, 36 tick il primo, 26 gli altri. Danno 18 / 10.
10. **Maglio** — *posa*: alza il braccio-campana, enorme. *Colpo*: balza dove eri e schiaccia (raggio 34), con un anello di 14 scintille. *Telegrafo*: cerchio a terra, 44 tick. Danno 22 / 10. È il «colpisce dove eri, non dove sei» della Custode.
11. **Ultima fusione** (**nuovo**: `scale`) — *posa*: si pianta a terra e soffia nel braccio. *Colpo*: le 6 canne suonano **in scala**, dalla più grave alla più acuta, una ogni 24 tick, ognuna con 5 note a ventaglio. *Telegrafo*: sopra ogni canna compare il suo posto nella scala, da 1 a 6 tacche, un battito prima che cominci; poi ciascuna si carica per un battito.
    - **Finestra**: *sfinito* 45 tick. Vale ancora il Contrattempo: con due canne accordate diventano 100.

**Morte** (150 tick): lascia cadere le mani. Cammina piano verso lo stampo mentre le canne si spengono una dopo l'altra, entra nell'impronta e la riempie di luce. La luce si raffredda: è una tromba. Suona **una nota sola**, piena, e poi smette. Resta il silenzio della stanza, senza esplosione.

### Regole di tutti i boss, qui

- **Senza Voci** (Solista): accordare dipende solo dallo scatto, quindi non cambia nulla.
- **Mai solo a orecchio**: ordine delle canne, Tempra e scala si leggono da bocche, vapore e tacche.
- **Zona dei colpi**: gli serve, perché è alto il triplo del suo cerchio. Proposta: raggio 14, zona `[8, 20]` (petto e grembiule; fuori martello, secchio e campana). La vita dei boss si tara a parte, quindi niente bonus.
- **Tetto di proiettili**: fase 1 circa 45, fase 2 circa 60, fase 3 circa 70. La Tempra ne fa 18 in un colpo.

### Telegrafi e proiettili nuovi

| Elemento | Forma | Colore |
|---|---|---|
| Semina | cerchio con ottone che ribolle dentro | bordo rosa |
| Canna seminata | come quelle del livello, più grezza: sbavature di fusione, senza base di ferro | ottone; arancio in carica, azzurro accordata |
| Colata | striscia piena, poi metallo, poi crosta | rosa → fuoco → nero |
| Canali | bordo che si accende prima del metallo | rosa → fuoco |
| Scintilla (Martellata, Maglio) | scheggia 5×5, contorno scuro | nucleo bianco-giallo |
| Ingranaggio | ruota dentata 8×8 che gira | ottone, bordo scuro |
| Goccia di metallo (Colata viva) | goccia 6×6 | fuoco |

### Pose e animazioni (Aseprite, Lua)

- **Ottonaio 64×64** in celle 88×80 (martello alzato e campana sporgono), 3 forme. Per ogni forma `idle` (8 f, respira e gocciola), `walk` (8 f, passo pesante), `spent` (6 f).
- Gesti, `cast_` 6 f e `act_` 4 f:

| Gesto | Fasi | Attacchi |
|---|---|---|
| `semina` | 1, 2 | Semina |
| `martello` | 1, 2 | Martellate |
| `mestolo` | 1, 2 | Colate |
| `ingranaggi` | 2, 3 | Ingranaggi |
| `tempra` | 2 | Tempra |
| `scatto` | 3 | Colata viva |
| `maglio` | 3 | Maglio |
| `soffia` | 3 | Ultima fusione |

- `trans1` (16 f), `trans2` (14 f), `death` (20 f, compreso il cammino).
- **Stanza**: fondale 480×270 e strato dei canali accesi. **Stampo**: vuoto / pieno di luce / tromba. **Crogiolo**: acceso / rovesciato. Incudine con e senza martello.
- File nuovo `art/aseprite/ottonaio.lua`.

### Numeri

- **Vita**: oggi 9000, che nel Canneto diventano 6750. Misurata col bot su 15 scontri, cade in **16–52 s, mediana 22**. Punto di partenza **22000** (16500 in gioco), poi si tara sul bot per stare fra 70 e 100 s.
- **Danni** secondo la regola 12. Moltiplicatore 1.
- **Quanto pesano le canne**: 8–12 accordate in uno scontro tolgono il 24–36% della vita. Chi le ignora vince lo stesso, ma ci mette di più.
- Il bot non sa accordare: la misura dirà la durata **senza** quel vantaggio, e la forza delle canne si prova con un test e giocando.

### Cosa cambia nel codice

- **Verbi nuovi**: `plant`, `pour`, `quench`, `scale`. **Riusati**: `ring`, `orbit` con `stagger`, `wake`, `leap`.
- **Movimento nuovo** `bench`: va al banco giusto per l'attacco che arriva e colpisce quando ci è arrivato.
- **Canne in corsa** (`env_sys.gd`): si aggiungono e si tolgono durante lo scontro, insieme al loro ostacolo; ordine di semina, carica più lunga per la Tempra, danno in percentuale quando sono accordate. Le canne delle altre stanze non cambiano.
- **Canali**: zone rettangolari a tempo, con l'effetto d'ingresso `channels`.
- **`HurtBox`**: ammette un boss che ha la sua voce.
- **Vista**: `boss_view.gd` e `canneto_env.gd`; stanza in `rooms_gd.json`, dati e testi in `bosses_gd.json`.
- **Golden**: strada A, come gli altri. Cambiano le run che incontrano l'Ottonaio.
- **Test**: la canna nasce dove eri e non dove sei; ordine di tiro; mai oltre 4 e 6; nessuna canna chiude un passaggio; Tempra e Contrattempo; canali sempre attraversabili; la morte non lascia canne che sparano.

### Testi

| Dove | Italiano | Inglese |
|---|---|---|
| Banner fase 3 | LO STAMPO | THE MOULD |
| Codex | Fuse ogni strumento della città, e nessuno gli venne mai male. Uno solo non lo colò mai: quello che doveva sapere quando smettere. Lo stampo è ancora lì, vuoto. | He cast every instrument in the city, and not one came out wrong. Only one he never poured: the one that had to know when to stop. The mould is still there, empty. |

Le battute della Custode restano come sono: le mosse le rispettano tutte.

### Che cosa è diverso dalla storia approvata

1. **«Suonano ogni due battute»**: si sente una salva ogni due battiti, ma da una canna diversa ogni volta. Se suonassero tutte ogni due battiti non ci sarebbe tempo per schivare né per accordarle.
2. **Le quattro canne già in stanza** spariscono, perché con le 6 seminate sarebbero dieci.
3. **Maglio** in fase 3 è un'aggiunta: riprende il balzo di oggi, di cui parla la Custode.

### Domande della scheda (chiuse: vedi in testa)

1. **Contrattempo**: la finestra lunga come premio per due canne accordate va bene, o basta il danno?
2. **Durata**: 70–100 s, cioè 3–4 volte quella di oggi. Va bene così lunga?

---

## 10. Scheda: il Trombettiere (mini-boss, approvata e realizzata)

Approvata il 2026-12-23 con le due proposte: reclute in canone come anticipo della Fanfara, durata 35–50 s. Differenze fra scheda e gioco:

- **Vita**: 10500 nei dati, 7875 in gioco (la scheda partiva da 8000). Durata col bot: 21–84 s, mediana 38 su 11 scontri.
- **Celle** 104×100 e non 112×72: la tromba puntata in alto e in basso ha bisogno di altezza.
- **Sette inclinazioni della tromba** per ogni gesto che mira, così il getto esce davvero dalla campana.
- **Getto** disegnato dalla vista, non da un foglio: deve allungarsi e fermarsi contro le canne.
- **Cambio** in 12 fotogrammi e **morte** in 14 (la scheda diceva 14 e 18).
- **Verbi** chiamati `rally`, `breath`, `ricochet`: `charge` e `beam` degli altri boss non cambiano.
- **Partite registrate**: nessuna lo incontra. Cambia solo il nome della sua stanza in 16 mappe del Canneto.

Mini-boss del Canneto: 2 fasi, scontro breve (35–50 s). Storia approvata in `storia-e-boss.md` §3, stile in `canneto-art.md`. Il Sagrestano chiude, la Cantoria canta; lui **dà ordini**: ogni squillo muove qualcosa nella stanza.

### Concetto

L'araldo della banda. Doveva dare due segnali: partenza e alt. Il secondo non lo trova più, così continua a dare il primo. Le reclute partono, sbattono, ripartono. È magrissimo, col petto enorme di chi soffia da secoli e una tromba più lunga di lui. Tutto lo scontro sta nel suo **fiato**: lo tiene finché può, poi gli manca, e lì si colpisce.

**Palette**: giubba da parata rosso vino con spalline, come le Trombe che comanda, ma con mantella chiara e pennacchio per distinguerlo. Ottone solo sulla tromba. Petto e guance si gonfiano prima di ogni squillo.

### Le due regole dello scontro

**1. Le reclute ripetono il segnale.** Quando lui parte, ogni Tromba viva rifà **la stessa corsa, nella stessa direzione, due battiti dopo** (60 tick), da dove si trova. È il canone: la corsa che hai schivato torna in file parallele. Le loro linee restano a terra per tutto il ritardo.
   - Fuori dal segnale le Trombe si comportano come sempre.
   - Al massimo 3 vive. Senza reclute il segnale muove solo lui.

**2. Le canne rispondono alla nota.** Nella torretta ci sono due canne. Tacciono sempre, tranne quando lui comincia la Nota tenuta: allora si caricano insieme per due battiti e poi sparano 3 note verso di te.
   - Uno scatto durante la carica ne accorda una, come nel resto del Canneto. La canna accordata mira **a lui**, non al nemico più vicino.
   - Se una nota accordata lo colpisce mentre soffia, gli **spezza il fiato**: il getto si interrompe e la finestra passa da 60 a **90 tick**. Ogni nota toglie anche il 2% della sua vita.
   - Le canne fermano il getto: dietro una canna si è al riparo.

### Scenografia

Stanza dedicata `boss_trombettiere`, la **torretta del segnale**: un terrazzo in cima alla fonderia. Pianta: `boss-shots/trombettiere/pianta.png` (rosso lui, giallo le canne, arancio le reclute, rosa getto e corse, bianco l'ingresso).

| Pezzo | Dove | Che cosa fa |
|---|---|---|
| **Parapetto** | tutto il bordo | merli di mattoni e ottone; oltre si vedono buio, vapore e le luci dei crogioli in basso |
| **Due canne** | (132, 96) e (348, 180), raggio 8 | canne d'allarme: ostacoli, riparo, arma |
| **Riga PARTENZA** | x 76, verticale | dipinta a terra, consumata dai passi, ancora leggibile |
| **Riga ALT** | x 404, verticale | quasi cancellata: solo decorazione, fino alla morte |
| **Rastrelliera** | muro alto, x 200–280 | trombe appese, una mancante; dipinta, non ferma nessuno |

### Fasi

| | Fase 1 — *Il segnale* | Fase 2 — *Senza fiato* |
|---|---|---|
| Vita | 100% → 45% | 45% → 0 |
| Forma | dritto, tromba lunga e tesa | curvo, tromba piegata a gomito, mantella strappata, occhi accesi |
| Movimento | ti gira attorno a circa 110 px, come una sentinella | più vicino (80 px) e più veloce, a scatti |
| Pausa tra attacchi | 56 tick | 40 |
| Stanza | luce calda dal basso | il vapore sale oltre il parapetto; dalla tromba piegata escono sbuffi |

### Move set

**Fase 1** (ciclo fisso: *Adunata*, *Partenza*, *Nota tenuta*; con 3 reclute vive l'Adunata si salta)

1. **Adunata** — *posa*: tromba verso il cielo, tre squilli corti. *Colpo*: arrivano 2 Trombe, al massimo 3 vive. Nessun danno diretto. *Telegrafo*: i cerchi di comparsa di sempre, 40 tick.
2. **Partenza** (`charge`) — *posa*: abbassa la tromba come una lancia, il petto si gonfia. *Colpo*: due corse in linea retta; si fermano contro muri e canne. Due battiti dopo ognuna, le reclute la ripetono. *Telegrafo*: linea della corsa, 40 tick la prima, 26 la seconda; quelle delle reclute 60. Danno 16, reclute 12.
3. **Nota tenuta** (`beam`) — *posa*: pianta i piedi, guance piene, il petto si svuota piano: **si vede quanto fiato gli resta**. *Colpo*: un getto dritto, largo 10 px, che parte di lato e ruota di 110° in 150 tick, spazzandoti addosso. *Telegrafo*: la linea di partenza e una freccia nel verso in cui ruoterà, 44 tick. Danno 16.
   - **Come se ne esce**: gli si corre attorno nello stesso verso, si scatta attraverso il getto, ci si ripara dietro una canna, oppure se ne accorda una.
   - **Finestra**: *senza fiato*, piegato sulle ginocchia, 60 tick (90 se il fiato è spezzato).

**Cambio — "Senza fiato"** (90 tick, invulnerabile). Prova a suonare il secondo segnale: due note. La prima esce, sulla seconda la tromba si piega. Le reclute cadono a terra. Si vede la riga ALT accendersi per un istante e spegnersi. Banner nuovo **SENZA FIATO**.

**Fase 2** (ciclo fisso: *Adunata*, *Partenza II*, *Nota spezzata*)

4. **Partenza II** — tre corse. *Telegrafo*: 36 tick la prima, 24 le altre. Le reclute ripetono solo la prima e la terza: la seconda gli esce muta.
5. **Nota spezzata** (**nuovo**: `ricochet`) — *posa*: tre colpi di petto, ognuno più debole. *Colpo*: tre getti brevi verso di te, uno ogni 36 tick; ognuno **rimbalza due volte** sulle pareti e dura 12 tick. Le canne lo fermano. *Telegrafo*: il percorso intero, rimbalzi compresi, 34 tick. Danno 16.
   - Le canne rispondono anche qui. Il fiato spezzato **cancella i colpi che restano**.
   - **Finestra**: 60 tick (90).

**Morte** (120 tick): resta in piedi, raddrizza la tromba con le mani e suona **due note brevi**. È l'alt. Le reclute si fermano e si siedono, la riga ALT si accende e resta accesa. Lui posa la tromba a terra e si siede accanto.

### Regole di tutti i boss, qui

- **Senza Voci** (Solista): canne e scatto bastano, non cambia nulla.
- **Mai solo a orecchio**: gli squilli si riconoscono da come tiene la tromba (in alto, a lancia, piantata) e dal petto.
- **Zona dei colpi**: raggio 9, zona proposta `[5, 18]` (petto e testa; fuori la tromba). La vita si tara a parte, niente bonus.
- **Tetto di proiettili**: circa 15. Il pericolo qui sono linee e corse, non note.

### Spazi e tempi (provati con uno script sulla pianta)

- **Canne**: da qualunque punto se ne raggiunge una entro i due battiti di carica; a piedi nell'80% dei casi, con uno scatto sempre.
- **Nota tenuta**: su 3000 casi simulati chi gira nel verso giusto non viene mai preso; nel 14% serve uno scatto.
- **Nota spezzata**: su 2000 casi, dal percorso si esce a piedi prima del colpo.
- La prova non conta le reclute: quelle si misurano in gioco.

### Pose e animazioni (Aseprite, Lua)

- **Trombettiere 48×48** in celle 112×72 (la tromba sporge), 2 forme. Per ogni forma `idle` (8 f), `walk` (8 f), `spent` (6 f).
- Gesti, `cast_` 6 f e `act_` 4 f: `aduna`, `parte`, `nota` (con 5 gradi di petto, da pieno a vuoto), `spezza` (solo forma 2).
- `trans` (14 f), `death` (18 f).
- **Getto**: bocca, tratto ripetibile, punta che sbatte. **Stanza**: fondale 480×270 e strato delle righe accese.
- File nuovi `art/aseprite/trombettiere.lua` e `trombettiere_room.lua`.

### Numeri

- **Vita**: oggi 2000 (1500 in gioco). Misurata col bot su 11 scontri, cade in **5–16 s, mediana 9**. Punto di partenza **8000** (6000 in gioco), poi si tara per stare fra 35 e 50 s.
- **Confronto**: i due mini-boss della Navata, stesso bot, durano 29 s di mediana ciascuno (Sagrestano 20–43, Cantoria 15–57).
- Il bot non accorda le canne: la misura dice la durata senza quell'aiuto.

### Cosa cambia nel codice

- **File nuovo** `sim/trombettiere.gd`: segnale alle reclute, canne che rispondono, fiato spezzato, `ricochet`.
- **`charge`**: si ferma anche contro le canne (solo per lui). **`beam`**: si ferma contro le canne, finestra finale.
- **Movimento**: `chase` con la distanza a cui girare come parametro.
- **Canne** (`env_sys.gd`): canne che non suonano da sole e accordate mirano al boss. Le altre stanze non cambiano.
- **Vista** in `view/trombettiere_view.gd`; dati e testi in `bosses_gd.json`, stanza in `rooms_gd.json`.
- **Golden**: strada A. Cambiano le run che lo incontrano.
- **Test**: reclute nella stessa direzione dopo 60 tick; mai più di 3; canne mute fuori dalla nota; il fiato si spezza solo mentre soffia; riparo dietro la canna; rimbalzi dentro la stanza; dopo la morte nessuna recluta attacca.

### Testi

| Dove | Italiano | Inglese |
|---|---|---|
| Banner fase 2 | SENZA FIATO | OUT OF BREATH |
| Codex | Doveva dare due segnali alla banda: partenza e alt. Il secondo non lo trova più. | He had two signals to give the band: march and halt. He can no longer find the second. |

### Che cosa è diverso dalla storia approvata

1. **Le reclute che ripetono la corsa** e **il fiato che si spezza** sono aggiunte: la storia dava solo le mosse. Servono a dargli una cosa che fa solo lui e a rendere le canne un'arma anche contro di lui.
2. **Fanfara**: il suo *Da capo* usa la stessa idea (chi sta dietro ripete due battiti dopo). Qui la si impara in piccolo, con lei torna in grande.
3. **Il balzo di oggi** (`leap`) sparisce: non c'entra con un araldo.

### Domande (chiuse: vedi in testa)

1. **Reclute in canone**: va bene che anticipi la Fanfara, o preferisci tenerlo solo per lei? In quel caso qui partirebbero insieme a lui.
2. **Durata**: 35–50 s, un po' più dei 29 misurati nella Navata. Va bene?

---

## 11. Scheda: il Ventilabro (approvata e realizzata)

Approvata il 2026-12-23 con le due proposte: il vento muove le tue note a metà forza, l'Apnea senza riparo fa 26 danni. Differenze fra scheda e gioco:

- **Vita**: 30000 nei dati, 22500 in gioco, come da scheda. Durata col bot: 43–153 s, mediana 84 su 14 scontri.
- **Un foglio solo** (celle 200×104), con la bocca già nel corpo: 4 bocche × 12 gradi di respiro per ognuna delle 3 forme.
- **Gesti** (tosse, vibra, vortice, blocca) ottenuti dal respiro: la vista sceglie grado, bocca e tremito. Non hanno fogli loro.
- **Cambi e morte** in 12 fotogrammi (la scheda diceva 14 e 20).
- **Verbi** chiamati `inhale`, `blow`, `gusts`, `vortex`, `valves`, `ances`, `apnea`: quelli degli altri boss non cambiano.
- **Ombra dell'Apnea azzurra**, non scura: si vede subito dove mettersi.
- **Partite registrate**: nessuna lo incontra. Cambia solo il nome della sua stanza in 14 mappe del Canneto.

Secondo boss grande del Canneto, 3 fasi, 70–100 s. Storia approvata in `storia-e-boss.md` §3, stile in `canneto-art.md`. L'Ottonaio ti riempie la stanza; lui **muove tutto quello che c'è dentro**, te compreso.

### Concetto

Era il polmone di un organo grande come una collina. L'organo è crollato da secoli, ma nessuno gli ha detto che poteva smettere di respirare. Non è una persona e non ce l'ha con te: respira, e tu sei nell'aria. Teme l'ultimo respiro. Ogni fase il respiro è più rotto, fino all'apnea.

**Palette**: cuoio bruno-rosso e costole di legno (`K.WOOD`), cinghie nere, valvole d'ottone come occhi. L'aria si vede come polvere e filacci chiari, mai rosa: rosa è solo ciò che ferisce.

### Le due regole dello scontro

**1. L'aria muove tutto.** Quando inspira tira verso la bocca, quando espira spinge lontano. Muove te, le note in volo e le valvole a terra.
   - Tira a 70 px/s e spinge a 110. Tu cammini a 98: contro l'inspirazione si guadagna terreno, contro l'espirazione se ne perde poco.
   - Lo scatto ignora il vento.
   - **Ombra del vento**: dietro un ostacolo, dalla parte opposta alla bocca, l'aria non arriva. A terra si vede la striscia ferma, senza polvere.

**2. Ciò che inspira lo restituisce**, due battiti dopo (60 tick), **dal lato opposto**: quello che entra da sinistra esce a destra, alla stessa altezza specchiata. È il canone del gioco, fatto con l'aria.
   - Vale anche per te. Nella stanza ci sono **due canne** che prendono aria da lui: si caricano solo mentre inspira. Se ne accordi una con lo scatto, le sue 3 note azzurre finiscono nella bocca (1% della vita l'una) e **tornano fuori azzurre**: escono dalle canne in parete e lo colpiscono di nuovo (un altro 1%). Una canna accordata vale il 6%.
   - Il fiato non si interrompe: quello è del Trombettiere. Qui lo si avvelena.

### Scenografia

Stanza dedicata `boss_ventilabro`, **dentro l'organo crollato**. Pianta delle tre fasi: `boss-shots/ventilabro/pianta.png` (cuoio e arancio lui, giallo le canne, azzurro aria e distanza per accordare, rosa i pericoli, petrolio l'ombra del vento, bianco l'ingresso).

| Pezzo | Dove | Che cosa fa |
|---|---|---|
| **Il mantice** | parete alta, x 160–320 | è lui: si gonfia e si affloscia davvero. Dipinto e animato; ferma chi cammina |
| **La bocca** | (240, 74), raggio 22 | la grande valvola: l'unico punto che si colpisce |
| **Otto canne in parete** | x 40, 72, 104, 136 e 344, 376, 408, 440 | chiuse in fase 1; da lì esce ciò che restituisce |
| **Due canne** | (112, 136) e (368, 136), raggio 8 | riparo e arma. Si spezzano al cambio 2 |
| **Squarci** | pareti laterali, y 112, 162, 212 | toppe di cuoio cucite. In fase 3 si strappano |
| **Rovine** | bordi | tasti, listelli e mantici minori schiacciati: solo dipinti |

### Movimento

Sta fermo: è incastrato nella parete, non ha gambe. Si muove il suo respiro. Il corpo dice sempre che cosa sta per fare: **gonfio** vuol dire che sta per espirare, **floscio** che sta per inspirare.

### Fasi

| | Fase 1 — *Respiro* | Fase 2 — *Tutti i registri* | Fase 3 — *Affanno* |
|---|---|---|---|
| Vita | 100% → 65% | 65% → 30% | 30% → 0 |
| Forma | cuoio intero, valvole socchiuse | valvole spalancate, cinghie tese, luce calda fra le costole | cuoio strappato, costole in vista, una valvola penzola |
| Respiro | regolare | più profondo | irregolare: lungo o corto, si legge da quanto si gonfia |
| Pausa tra attacchi | 56 tick | 44 | 32 |
| Stanza | canne in parete chiuse | canne in parete aperte e accese | getti dagli squarci |

### Move set

**Fase 1 — Respiro** (ciclo fisso: *Grandine*, *Inspira*, *Espira*)

1. **Grandine** (`rain`) — *posa*: un colpo di tosse, le valvole saltano. *Colpo*: 10 valvole d'ottone cadono, la prima su di te, e **restano a terra**. *Telegrafo*: cerchi rosa, 44 tick. Danno 16.
2. **Inspira** (`pull`) — *posa*: le costole si aprono, il cuoio si tende. *Colpo*: tira per 90 tick; le valvole scivolano verso la bocca; alla fine la valvola si chiude di schianto (raggio 50). *Telegrafo*: cerchio dello schianto e polvere che corre verso di lui. Danno 24, valvole 12.
3. **Espira** (**nuovo**: `blow`) — *posa*: gonfio al massimo, trema per due battiti. *Colpo*: spinge per 75 tick e **sputa le valvole che ha ingoiato**, una ogni 5 tick, dal lato opposto a quello da cui sono entrate. *Telegrafo*: una linea rosa per ogni valvola, 60 tick. Danno 12.
   - **Finestra**: *sgonfio* 60 tick, bocca aperta e molle. Resta vero il consiglio della Custode: «quando inspira, scappa; quando espira, colpisci».

**Cambio 1 — "Tutti i registri"** (120 tick, invulnerabile). Inspira così forte che le otto canne in parete si raddrizzano, stappano e si accendono una dopo l'altra. Banner della fase 2 (c'è già).

**Fase 2 — Tutti i registri** (ciclo fisso: *Ance*, *Inspira e restituisce*, *Vortice*, *Grandine II*, *Espira*)

4. **Ance** (`ring`) — *posa*: le valvole vibrano. *Colpo*: due anelli da 14 note lente. *Telegrafo*: 36 tick. Danno 10. Servono anche a lui: sono quelle che inspirerà.
5. **Inspira e restituisce** (**nuovo**: `recall`) — *Colpo*: tira per 90 tick te e le note in volo. Quelle che arrivano in bocca spariscono. Due battiti dopo tornano dalle canne in parete, **specchiate**, in colonne dritte verso il basso. *Telegrafo*: le canne che suoneranno si accendono appena la nota entra e la colonna si disegna a terra, 60 tick. Al massimo 6 colonne su 8, e mai tutte e quattro dallo stesso lato. Danno 10.
6. **Vortice** (`whirl`) — *Colpo*: tira più piano (45 px/s) per 100 tick, girando a spirale 3 bracci di note. *Telegrafo*: 30 tick, la polvere comincia a girare. Danno 10.
7. **Grandine II** e **Espira** — 14 valvole; l'espirazione le rende in due ondate.
   - **Finestra**: *sgonfio* 60 tick.

**Cambio 2 — "Affanno"** (120 tick). Il cuoio cede. Tre squarci si aprono nelle pareti, le due canne si spezzano, un pezzo di soffitto cade. Per la prima volta il suo respiro si ferma a metà. Banner nuovo **AFFANNO**.

**Fase 3 — Affanno** (ciclo fisso: *Fiato corto*, *Grandine*, *Fiato corto*, *Apnea*)

8. **Strappi** (tutta la fase, fuori dal ciclo; **nuovo**: `rips`) — getti d'aria orizzontali dagli squarci a y 112, 162 e 212, larghi 14 px. Soffiano per 4 battiti: prima il primo e il terzo, poi il secondo, con 2 battiti di avviso rosa. Danno 12. Dividono la stanza in corridoi; lo scatto li attraversa. Tacciono durante l'Apnea.
9. **Fiato corto** — inspirazioni ed espirazioni brevi (40 tick) in fila, tre in tutto. L'ordine cambia e si legge dal corpo un battito prima. Niente schianto: il pericolo è essere spinti in un getto.
10. **Apnea** (**nuovo**: `apnea`) — *posa*: si gonfia oltre il possibile e si blocca. *Colpo*: **sei battiti di quiete totale**: niente getti, niente vento, la musica si ferma. Dal soffitto cade **un pezzo di canna**, raggio 14: è l'unico riparo. Poi espira tutto in una volta: danno 26 ovunque, **tranne nella sua ombra**. *Telegrafo*: la stanza si tinge di rosa battito dopo battito, l'ombra resta scura.
    - Il pezzo cade in uno di tre punti: (120, 150), (240, 176), (360, 150). Sempre uno dei due più vicini a te, e mai due volte di fila lo stesso, se si può.
    - **Si accorda anche lui**, con uno scatto: allora l'espirazione ci suona dentro e gli tornano 3 note (6%).
    - **Finestra**: *sgonfio* 80 tick. Poi il pezzo va in polvere.

**Morte** (180 tick): niente esplosione. Un ultimo respiro lungo: tutta la polvere della stanza va verso di lui e si ferma. Le otto canne suonano insieme **un accordo**, che cala piano mentre il cuoio si adagia sulle costole. Poi l'aria è ferma: per la prima volta la polvere cade dritta.

### Regole di tutti i boss, qui

- **Senza Voci** (Solista): canne e ombra del vento bastano, non cambia nulla.
- **Le tue Voci** non sono mosse dal vento: ripetono dove eri davvero. Le tue note invece sì, più piano (metà forza).
- **Mai solo a orecchio**: il respiro si legge dal corpo, dalla polvere e dalle strisce d'ombra.
- **Zona dei colpi**: la bocca, un cerchio di raggio 22 al posto di 14. Niente zona allungata: è una valvola, non un busto.
- **Tetto di proiettili**: circa 25, 55 e 30 nelle tre fasi.

### Spazi e tempi (provati con uno script sulla pianta)

- **Inspira**: chi cammina via non viene mai preso dallo schianto; chi resta fermo entro 220 px sì, nel 68% dei casi.
- **Espira**: da fermi si perdono 137 px, camminando contro 15. Serve a restare nel corridoio in fase 3.
- **Strappi**: i corridoi lasciano 26 px liberi oltre al corpo, e l'avviso basta sempre per entrarci a piedi.
- **Apnea**: con quattro battiti e un riparo a caso, il 16% delle volte non ci si arriva nemmeno con lo scatto. Con **sei battiti** e uno dei due punti più vicini ci si arriva sempre, anche a piedi.
- **Colonne**: fra due canne vicine restano 14 px oltre al corpo. Stretto, ma si passa.
- **Valvole**: un giocatore simulato attento non viene mai colpito, nemmeno da 14. Da sole sono facili: contano insieme al vento e agli altri colpi, e questo si misura solo in gioco.

### Pose e animazioni (Aseprite, Lua)

- **Mantice 176×88**, 3 forme. Il respiro è un'animazione sola di 12 gradi, da floscio a gonfio: la vista sceglie il grado secondo la mossa. Così è sempre il corpo a dire la verità, anche nei respiri corti.
- **Bocca** a parte, 56×56: chiusa, socchiusa, aperta, schianto, molle (*sgonfio*).
- Gesti, 6 f: `tosse` (Grandine), `vibra` (Ance), `vortice`, `blocca` (Apnea).
- `trans1` (14 f), `trans2` (14 f), `death` (20 f).
- **Stanza**: fondale 480×270, strato delle canne accese, squarci chiusi e aperti. **Pezzi**: valvola che rotola (4 f), pezzo di canna (caduta, intero, polvere).
- **Aria**: polvere e filacci disegnati dalla vista, con un numero fisso di particelle.
- File nuovi `art/aseprite/ventilabro.lua` e `ventilabro_room.lua`.

### Numeri

- **Vita**: oggi 9400 (7050 in gioco). Misurata col bot su 14 scontri, cade in **15–55 s, mediana 28**. Punto di partenza **30000** (22500 in gioco), poi si tara fra 70 e 100 s.
- **Danni**: moltiplicatore 1, non più 0,85: i numeri sopra sono quelli veri.
- Il bot non accorda e non conosce l'ombra del vento. Per l'Apnea gli serve almeno il riparo, altrimenti prende sempre il colpo: la misura della durata resta valida, quella dei danni no.

### Cosa cambia nel codice

- **File nuovo** `sim/ventilabro.gd`: vento, ombra del vento, valvole, restituzione, strappi, apnea.
- **Verbi**: nuovi `blow`, `recall`, `rips`, `apnea`; `pull`, `rain`, `whirl` con parametri in più, senza cambiare gli altri boss.
- **Canne** (`env_sys.gd`): si riusa ciò che c'è per il Trombettiere (canne che suonano solo quando lui lo decide).
- **Vista** in `view/ventilabro_view.gd`; dati e testi in `bosses_gd.json`, stanza in `rooms_gd.json`.
- **Golden**: strada A. Cambiano le partite che lo incontrano.
- **Test**: il vento non passa gli ostacoli; lo scatto lo ignora; ciò che entra a sinistra esce a destra dopo 60 tick; mai più di 6 colonne; note azzurre che tornano azzurre; il pezzo dell'Apnea è sempre raggiungibile e la sua ombra salva; dopo la morte niente vento.

### Testi

| Dove | Italiano | Inglese |
|---|---|---|
| Banner fase 3 | AFFANNO | GASPING |
| Codex | Era il polmone di un organo grande come una collina. L'organo è crollato da secoli, ma nessuno gli ha detto che poteva smettere di respirare. | It was the lung of an organ as big as a hill. The organ fell centuries ago, but no one told it that it could stop breathing. |

Le battute della Custode restano come sono.

### Che cosa è diverso dalla storia approvata

1. **L'Apnea dura sei battiti**, non due: in due non si fa in tempo a raggiungere il riparo.
2. **Le canne che gli avvelenano il fiato** e **l'ombra del vento** sono aggiunte. Danno al giocatore un modo per usare la sua regola contro di lui.
3. **Fiato corto** è un'aggiunta: rende l'affanno una mossa e non solo un numero.
4. **La Grandine lascia le valvole a terra**: così c'è sempre qualcosa da inspirare, anche in fase 1.

### Domande (risposte: sì a tutte e due)

1. **Vento sulle tue note**: propongo che le muova a metà forza. Premia chi spara mentre inspira, ma penalizza un po' l'Arco quando espira. Va bene, o le tue note devono restare immuni?
2. **Apnea senza riparo**: propongo 26 danni, cioè un quarto della vita iniziale. Dolorosa, ma non letale da sola. Va bene?

---

## 12. Scheda: il Timpanista (mini-boss, approvata e realizzata)

Approvata il 2026-12-24 con le due proposte: si sfonda il timpano smorzato di più (a parità il destro), e dopo la battuta saltata il battito riprende da solo. Differenze fra scheda e gioco:

- **Vita**: 15500 nei dati, 11625 in gioco (la scheda partiva da 9500, ma cadeva in 25 s). Durata col bot: 31–74 s, mediana 40 su 16 scontri.
- **Verbi suoi** anche per *Rullata* e *Tonfo* (`roll`, `stomp`), così `ring` e `leap` degli altri boss non cambiano.
- **Il primo colpo aspetta il battito** della musica: l'avviso può durare fino a mezzo secondo in più, mai di meno. Atterra anche sempre fra y 90 e 220.
- **Timpani fuori dal foglio**: la vista ne sceglie la pelle. Celle 88×80, la forma 2 si specchia invece di avere due versioni. Cambio 12 fotogrammi, morte 14 (la scheda diceva 14 e 16).
- **Sei forni** invece di undici, e le due canne a x 100 e 380: agli angoli finivano sotto l'interfaccia.
- **In più**: scritta «TEMPO PERSO» quando ne smorzi due, anello azzurro dove lo scatto smorza, ombra azzurra dietro la caldaia che regge.
- **Partite registrate**: nessuna lo incontra. Cambia solo il nome della sua stanza in 13 mappe del Canneto.

Mini-boss del Canneto: 2 fasi, scontro breve (35–50 s). Storia approvata in `storia-e-boss.md` §3, stile in `canneto-art.md`. Il Trombettiere comanda, il Ventilabro respira; lui **tiene il tempo**: ogni suo colpo cade su un battito della musica, e si schiva a ritmo.

### Concetto

Tutto il Canneto va a tempo perché lui batte. Ha provato a riposare una volta: per un istante ha sentito il Silenzio, e da allora non smette. È esausto e terrorizzato dalle pause. Lo scontro è fatto dei suoi colpi e, alla fine, dell'unica cosa che teme: **un vuoto**. È lì che lo si colpisce.

**Palette**: grembiule di cuoio scuro, braccia rosse di fatica, timpani di rame ossidato fatti con caldaie, pelli chiare. Fuoco caldo solo nelle bocche delle caldaie.

### Le due regole dello scontro

**1. Una linea divide la stanza, e la linea è lui.** Ha un timpano a sinistra e uno a destra. Quando batte quello di sinistra trema tutto ciò che sta **alla sua sinistra**; lo stesso a destra. La linea passa per il suo corpo e si sposta quando salta.
   - Vicino a lui bastano due passi per cambiare lato; lontano serve lo scatto attraverso il tremito. Chi rischia da vicino si muove meno.
   - **Prima mostra, poi suona**: accenna la sequenza con quattro tocchi leggeri, poi la ripete forte. È il canone, fatto col ritmo. Non serve impararla: ogni colpo ha comunque il suo avviso a terra.

**2. Un timpano si può smorzare.** Mentre la pelle si carica, uno scatto a 19 px o meno dal timpano la **accorda**, come le canne del resto del Canneto. Quel colpo non fa tremare la tua metà: torna indietro azzurro e gli toglie il **3%** della vita.
   - **Due smorzate nella stessa sequenza** gli fanno perdere il tempo: si ferma, e la finestra passa da 40 a **80 tick**.
   - Il timpano che smorzi di più è quello che **si sfonda** al cambio di fase.

### Scenografia

Stanza dedicata `boss_timpanista`, la **sala delle caldaie**. Pianta delle due fasi: `boss-shots/timpanista/pianta.png` (rosso lui, giallo i timpani, arancio le caldaie, azzurro la distanza per smorzare, rosa i pericoli, petrolio il riparo, bianco l'ingresso).

| Pezzo | Dove | Che cosa fa |
|---|---|---|
| **Due caldaie** | (72, 150) e (408, 150), raggio 14 | ostacoli; in fase 2 riparano dalle onde |
| **Forni** | parete alta, uno ogni 40 px | si accendono insieme a ogni battito: tutta la stanza pulsa con lui |
| **Pavimento di lamiera** | tutta la stanza | a giunti verticali; la metà che sta per tremare vibra e perde polvere |
| **Due canne** | ai lati della parete alta | dipinte: sbuffano a ogni battito, saltano una battuta alla sua morte |

### Movimento

Pianta i piedi e batte. Si sposta solo col *Tonfo*, coi timpani in spalla. Atterra sempre fra x 120 e 360: nessuna delle due metà diventa più stretta di 104 px.

### Fasi

| | Fase 1 — *Il battito* | Fase 2 — *Doppio tempo* |
|---|---|---|
| Vita | 100% → 40% | 40% → 0 |
| Forma | in piedi fra due timpani, bacchette alte | un timpano sfondato, pelle a brandelli; batte per terra con la mano libera, occhi sbarrati |
| Ritmo | un colpo ogni due battiti | un colpo a ogni battito, poi silenzio |
| Pausa tra attacchi | 50 tick | 34 |
| Stanza | forni regolari | forni al doppio del ritmo, bulloni che saltano |

### Move set

**Fase 1** (ciclo fisso: *Colpo*, *Rullata*, *Tonfo*)

1. **Colpo** (**nuovo**: `halves`) — *posa*: quattro tocchi leggeri che mostrano la sequenza (48 tick), poi alza una bacchetta alla volta. *Colpo*: 4 colpi, uno ogni 60 tick, a sinistra o a destra; mai tre di fila sullo stesso lato. Il tremito dura 5 tick e lo scatto lo attraversa. *Telegrafo*: la metà colpita si riempie di rosa per 44 tick e la pelle si gonfia. Danno 16.
   - **Finestra**: tira il fiato 40 tick (80 se ha perso il tempo).
2. **Rullata** (`ring`) — *posa*: rulla su tutti e due i timpani, sempre più forte. *Colpo*: tre anelli in crescendo, 8, 12 e 16 note, uno ogni 20 tick. *Telegrafo*: 38 tick. Danno 10.
3. **Tonfo** (`leap`) — *posa*: si carica i timpani in spalla e piega le ginocchia. *Colpo*: salta dove sei, raggio 32, con un anello di 10 note. Da lì passa la nuova linea. *Telegrafo*: ombra e cerchio, 48 tick. Danno 20.

**Cambio — "Doppio tempo"** (90 tick, invulnerabile). Batte sempre più in fretta finché la pelle di un timpano si sfonda. Per un istante tutto tace: forni spenti, musica ferma. Si guarda intorno, spaventato, e ricomincia al doppio. Banner nuovo **DOPPIO TEMPO**.

**Fase 2** (ciclo fisso: *Doppio tempo*, *Rullata*, *Tonfo II*)

4. **Doppio tempo** (**nuovo**: `double`) — *Colpo*: otto battiti di fila. Sui dispari il pugno a terra lancia un'**onda** che si allarga per tutta la stanza (200 px/s, spessa 10); sui pari batte il timpano rimasto, e trema quella metà. *Telegrafo*: 44 tick per il tremito, la prima onda 40; le altre sono sempre a due battiti l'una dall'altra. Danno 14.
   - **Come se ne esce**: si sta dalla parte del timpano rotto e si scatta attraverso le onde, oppure dietro una caldaia. Ogni caldaia regge **due onde** per sequenza, poi sfiata e quella dopo la scavalca.
   - Il timpano rimasto si può ancora smorzare.
   - **Finestra — *la pausa***: all'ottavo battito si ferma **di colpo**. La musica tace, la luce cala, lui trema con le bacchette a mezz'aria: 80 tick (110 con due smorzate). Poi riparte di scatto.
5. **Rullata** — come prima, ma i tre anelli escono ogni 15 tick.
6. **Tonfo II** — raggio 32, 14 note. *Telegrafo*: 40 tick.

**Morte** (130 tick): posa le bacchette, una alla volta. La stanza **salta una battuta**: forni e canne spenti, nessun suono. Poi il battito riprende **da solo**, piano, senza di lui. Lui lo ascolta, capisce che non toccava a lui tenerlo, si siede contro il timpano e si addormenta.

### Regole di tutti i boss, qui

- **Senza Voci** (Solista): scatto e caldaie bastano, non cambia nulla.
- **Le tue Voci** non smorzano i timpani quando ripetono il tuo scatto: come per le canne, conta solo il tuo.
- **Mai solo a orecchio**: ogni colpo ha rosa a terra, pelle che si gonfia e bacchetta alzata da quella parte. Chi gioca senza audio non perde nulla.
- **Zona dei colpi**: raggio 10, zona proposta `[4, 14]` (busto e testa, tozzo). I timpani non si colpiscono.
- **Tetto di proiettili**: circa 36. Oggi arriva a 52.

### Spazi e tempi (provati con uno script sulla pianta)

- **Colpo**: con un colpo ogni 60 tick chi reagisce non viene mai preso, dovunque passi la linea; in circa un caso su tre serve lo scatto. Con uno ogni 30 il 10% dei colpi non si schiverebbe: per questo il doppio tempo alterna due pericoli diversi.
- **Onde**: a ogni battito la metà non si schiva, perché lo scatto non torna in tempo. Ogni due battiti a 200 px/s si passano tutte, stando dalla parte sicura.
- **Smorzare**: partendo da un punto a caso si arriva al timpano nel 34% dei casi. Va cercato stando vicino: è una scelta, non un regalo.
- **Tonfo**: dal cerchio si esce a piedi, con 19 px di margine nel primo e 5 nel secondo.
- La prova non mescola le mosse fra loro e non conta le caldaie: quello si misura in gioco.

### Pose e animazioni (Aseprite, Lua)

- **Timpanista 48×48** con i due timpani, in celle 112×80, 2 forme (la seconda in due versioni: rotto a sinistra o a destra, speculari). Per ogni forma `idle` (8 f, a tempo coi battiti), `spent` (6 f).
- Gesti, `cast_` 6 f e `act_` 4 f: `sinistro`, `destro`, `rulla`, `salta`; solo forma 2 `terra` e `pausa` (6 f, trema).
- **Pelli dei timpani** a parte: ferma, che si gonfia (4 gradi), colpita, azzurra, sfondata.
- `trans` (14 f), `death` (16 f).
- **Stanza**: fondale 480×270, strato dei forni accesi, caldaie (piena, che sfiata).
- File nuovi `art/aseprite/timpanista.lua` e `timpanista_room.lua`.

### Numeri

- **Vita**: oggi 2300 (1725 in gioco). Misurata col bot su 28 scontri, cade in **4–14 s, mediana 10**. Punto di partenza **9500** (7125 in gioco), poi si tara fra 35 e 50 s.
- Il bot non smorza i timpani: la misura dice la durata senza quell'aiuto.

### Cosa cambia nel codice

- **File nuovo** `sim/timpanista.gd`: sequenze, metà della stanza, smorzate, onde e riparo delle caldaie.
- **Verbi**: nuovi `halves` e `double`; `ring` e `leap` si riusano, con il crescendo e i limiti di atterraggio come parametri.
- **Musica**: tace nella pausa, nel cambio e nella battuta saltata, con lo stesso aggancio usato per l'Apnea del Ventilabro.
- **Vista** in `view/timpanista_view.gd`; dati e testi in `bosses_gd.json`, stanza in `rooms_gd.json`.
- **Golden**: strada A. Cambiano le partite che lo incontrano.
- **Test**: trema solo la metà giusta, rispetto a dove si trova lui; mai tre colpi di fila dallo stesso lato; lo scatto attraversa tremito e onde; un timpano smorzato non ferisce; due smorzate allungano la finestra; si sfonda il timpano giusto; la caldaia ripara da due onde e non dalla terza; atterra sempre fra 120 e 360; dopo la morte nessun colpo.

### Testi

| Dove | Italiano | Inglese |
|---|---|---|
| Banner fase 2 | DOPPIO TEMPO | DOUBLE TIME |
| Codex | Tutto il Canneto va a tempo perché lui batte. Ha provato a riposare una volta: per un istante ha sentito il Silenzio. | The whole Brass Reedbed keeps time because he beats. He tried to rest once: for an instant he heard the Silence. |

### Che cosa è diverso dalla storia approvata

1. **La linea che si sposta con lui** è un'aggiunta: la storia diceva «quella metà della stanza», come se fosse fissa.
2. **Smorzare i timpani** è un'aggiunta: nel Canneto si accordano le canne, qui non ce ne sono e la stessa regola passa ai timpani.
3. **La morte** va un passo oltre: dopo la battuta saltata il battito riprende da solo.
4. **La Grandine di oggi** (`rain`) sparisce: ora è la mossa del Ventilabro.

### Domande

1. **Il timpano che si sfonda** è quello che hai smorzato di più, così la scelta è tua. Va bene, o preferisci che si rompa sempre lo stesso, più facile da ricordare?
2. **La battuta saltata**: dopo la morte il battito riprende da solo, un piccolo sollievo prima della Fanfara. Va bene, o il Canneto deve restare muto fino all'uscita dalla stanza?

---

## 13. Scheda: la Fanfara (approvata e realizzata)

Approvata il 2026-12-24 con le due proposte: la seconda fila non si colpisce, una nota accordata la ferma una volta per ciclo. Differenze fra scheda e gioco:

- **Vita 28000** (21000 in gioco), non 26000: col bot 20 scontri durano 44–185 s, mediana 79. Il bot non accorda le canne.
- **Alleggerita il 2026-12-28** (`bilanciamento-stanze.md`, «Boss del Canneto»): vita **22000** (16500 in gioco); note di ventagli, *Grancassa* e *Ultimo squillo* da 10 a **8**, onda da 14 a **12**; le due canne sparano ogni **8 battiti** invece di 4, sempre alternate. Mosse, avvisi, varchi e corse (18) sono quelli della scheda.
- **Verbi suoi anche per Squillo, Passo di marcia e Chiamata** (`volley`, `tread`, `muster`): il varco si annuncia a terra prima del muro, e i rinforzi arrivano dalla strada, dalla parte lontana da te.
- **La nota accordata mira a dove lei sarà** quando arriva: mirando a dov'era, da una canna lontana la mancava.
- **Se resta stordita**, corse, ventagli e battiti slittano di altrettanto e riprendono da dov'erano.
- **Cambio 2, «L'ultimo giro»** (rifatto il 2026-12-24 su richiesta: prima gli strumenti volavano a posto). Dura 216 tick invece di 120. La fila si ferma e il mazziere posa la mazza; i sei musicisti si dividono, tre per verso, e camminano lungo la strada fino al loro posto; ognuno segna il passo, dà un'ultima nota storta e si affloscia, uno alla volta, sui mezzi battiti. A ogni caduta la grancassa batte un colpo. Il titolo SENZA PIAZZA arriva quando sono caduti tutti. È solo disegno (`FanfaraView.plan`, foglio `fanfara_solo.png`): nella sim cambia soltanto la durata. L'onda usa `batte`.
- **Alla fine si ferma accanto allo stemma**, non al centro: lì si apre la Scala dei Libri.
- **Quando la seconda fila raggiunge la prima** ferma, si accoda dietro invece di sovrapporsi (solo disegno).
- **Musica del cambio 2**: non si sfalda uno strumento alla volta. Tace solo all'alt.

Terzo boss grande del Canneto, 3 fasi, 70–100 s. Storia approvata in `storia-e-boss.md` §3, stile in `canneto-art.md`. L'Ottonaio riempie la stanza e il Ventilabro la muove; lei la **attraversa**: non ti insegue mai, segue la sua strada.

### Concetto

La banda del paese, il giorno della festa. L'ordine di marcia dice «parte dalla piazza e vi ritorna», ma l'ultima parola è cancellata: senza quella il giro non si chiude, e loro girano. Dentro le divise non c'è più nessuno, le tiene in piedi il suono. Non ce l'hanno con te: sei sulla strada. In fondo aspettano una sola cosa, che qualcuno dica **alt**.

**Palette**: divise rosso vino con spalline e alamari d'oro, guanti e ghette chiari, elmetti d'ottone con pennacchio. Dove dovrebbero esserci i volti, buio e un filo di luce calda. Ottone lucido solo sugli strumenti. Più lo scontro va avanti, più le divise si svuotano.

### Le due regole dello scontro

**1. Il corteo segue la strada, non te.** Il percorso è segnato a terra: un rettangolo da (96, 84) a (384, 212), sempre in senso orario, un passo a ogni battito. Sai sempre dove sarà. Lascia la strada solo con la *Contromarcia*, e ci rientra dove arriva.
   - Camminando non ferisce: chi è sulla strada viene spinto da parte. Feriscono solo le corse.
   - In fase 2 la **seconda fila** si stacca e fa le stesse cose **due battiti dopo** (60 tick), negli stessi punti e nelle stesse direzioni. È lo stesso ritardo delle tue Voci: lei ha un'eco come te.
   - Si colpisce solo chi guida: il mazziere con la prima fila. La seconda fila è vuota e trasparente, i colpi la attraversano.

**2. Una nota giusta la fa voltare.** Ci sono due canne ai lati della piazza, fuori dalla strada. Si caricano e sparano verso di te come nel resto del Canneto, e si accordano con lo scatto. Se una nota accordata la colpisce, per un istante crede di sentire la piazza: **si ferma e ascolta** per 50 tick. L'attacco in corso si interrompe, tranne una corsa già partita.
   - Ogni nota toglie anche l'1% della vita, 3% per canna.
   - Può fermarsi così **una volta per ciclo** di attacchi, altrimenti basterebbe questo per tenerla ferma.
   - Prepara la sua morte, e lo Scampanio: due livelli più su c'è la piazza che la aspetta.

### Scenografia

Stanza dedicata `boss_fanfara`, la **piazza d'armi**. Pianta delle tre fasi: `boss-shots/fanfara/pianta.png` (rosso la banda, rosa scuro la seconda fila, giallo canne e strumenti a terra, arancio i rinforzi, azzurro la distanza per accordare, rosa i pericoli, bianco un esempio di dove sei tu).

| Pezzo | Dove | Che cosa fa |
|---|---|---|
| **La strada** | rettangolo (96, 84)–(384, 212) | frecce e orme dipinte, consumate. Manca un tratto in basso, fra x 206 e 274: è la parola cancellata |
| **Due canne** | (48, 148) e (432, 148), raggio 8 | riparo e arma, fuori da ogni corsa |
| **Tribune vuote** | parete alta | gradoni, festoni stinti, leggii: solo dipinti |
| **Portabandiera** | angoli | stendardi della festa, in fase 3 cadono |
| **Selciato** | tutta la stanza | lastre a scacchi larghi; niente ostacoli nel mezzo |

### Fasi

| | Fase 1 — *La parata* | Fase 2 — *A piena banda* | Fase 3 — *Senza piazza* |
|---|---|---|---|
| Vita | 100% → 65% | 65% → 30% | 30% → 0 |
| Forma | mazziere davanti, due file compatte | la seconda fila si stacca, divise strappate | restano la grancassa e chi la porta |
| Movimento | la strada, 48 px/s | la strada, 72 px/s; la seconda fila 72 px indietro | un cerchio intorno a (240, 148) che si stringe con la sua vita, da raggio 64 a 36 |
| Pausa tra attacchi | 54 tick | 42 | 34 |
| Stanza | lampioni accesi, festoni | la strada si spezza, le frecce si contraddicono | divise e strumenti a terra, luce solo sulla grancassa |

### Move set

**Fase 1 — La parata** (ciclo fisso: *Squillo*, *Passo di marcia*, *Contromarcia*)

1. **Squillo** (`fan`) — *posa*: la prima fila alza le trombe continuando a marciare. *Colpo*: 3 ventagli da 7 note verso di te, uno ogni 14 tick. *Telegrafo*: 36 tick, le campane si accendono. Danno 10.
2. **Passo di marcia** (`wall`) — *posa*: pestano i piedi insieme. *Colpo*: 2 muri di note da un lato all'altro, a 80 px/s, uno ogni 70 tick, con un varco di 46 px. *Telegrafo*: il varco si illumina a terra **prima** che il muro parta, 40 tick. Danno 12.
   - Il varco non è più a caso in tutta la stanza: sta sempre entro **90 px** da te o dal varco di prima.
3. **Contromarcia** (**nuovo**: `countermarch`) — *posa*: il mazziere alza la mazza, dietrofront. *Colpo*: tutta la banda taglia la piazza in linea retta passando per dove sei, larga 40 px, a 300 px/s, fino al lato opposto della strada. *Telegrafo*: la striscia intera, 44 tick. Danno 18.
   - **Finestra**: *si riallineano* 50 tick, fermi.

**Cambio 1 — "A piena banda"** (110 tick, invulnerabile). Il mazziere non trova più la freccia successiva. La seconda fila si scontra con la prima, si stacca e le va dietro da sola. Banner della fase 2 (c'è già).

**Fase 2 — A piena banda** (ciclo fisso: *Da capo*, *Incrocio*, *Passo II*, *Chiamata*)

4. **Da capo** (**nuovo**: `dacapo`) — *Colpo*: la prima fila fa *Squillo* (2 ventagli) e poi *Contromarcia*; due battiti dopo la seconda fila rifà tutto, uguale. *Telegrafo*: 36 e 44 tick. La striscia della corsa **resta a terra** fino al secondo passaggio. Danno 10 e 18.
5. **Incrocio** (**nuovo**: `crossing`) — *Colpo*: due contromarce ad angolo retto, la seconda parte da dove finisce la prima. Poi le ripete la seconda fila. *Telegrafo*: 44 e 40 tick. Danno 18.
   - **Come se ne esce**: ti scansi di lato dalla prima; per evitare la seconda ti muovi lungo la prima, quindi non ci rientri quando torna.
   - **Finestra**: *si scontrano* 60 tick. Le due file si ammucchiano e devono rimettersi in ordine.
6. **Passo II** — 3 muri, uno ogni 56 tick, 90 px/s, varco 42.
7. **Chiamata** (`summon`) — arrivano dalla strada una Tromba e un Ottavino. Al massimo 3 vivi; se sono già 3, la salta.

**Cambio 2 — "Senza piazza"** (216 tick, vedi «L'ultimo giro» sopra). Le divise cadono vuote, una alla volta, e lasciano **sei strumenti** sulla strada. Resta la grancassa, che continua a battere. Banner nuovo **SENZA PIAZZA**.

**Fase 3 — Senza piazza** (ciclo fisso: *Grancassa*, *Ultimo squillo*)

8. **Grancassa** (**nuovo**: `bassdrum`) — *Colpo*: otto battiti. A ogni battito un anello di 8 note a 90 px/s; al quarto e all'ottavo, al suo posto, **un'onda** da attraversare con lo scatto (200 px/s). *Telegrafo*: 30 tick, e la pelle si tende un battito prima dell'onda. Danno 10 e 14.
9. **Ultimo squillo** (**nuovo**: `lastcall`) — *Colpo*: i sei strumenti a terra si rialzano uno dopo l'altro e suonano, uno ogni 20 tick: 3 note a ventaglio verso dove eri. *Telegrafo*: lo strumento si accende e disegna la sua linea, 50 tick. Danno 10. Poi ricadono.
   - **Finestra**: *non sa dove andare* 70 tick. Si ferma, gira su se stesso, cerca la strada.

**Morte** (170 tick): niente esplosione. La grancassa arriva al centro, alza la mazza e per la prima volta fa l'**alt**. Il battito si ferma. A terra si ridisegna il tratto di strada che mancava, e il giro si chiude. Le divise si piegano da sole una dopo l'altra, in ordine, con lo strumento sopra. Resta un silenzio buono.

### Regole di tutti i boss, qui

- **Senza Voci** (Solista): la strada è segnata e ogni corsa si schiva a piedi, non cambia nulla.
- **Le tue Voci** colpiscono bene chi passa sempre dagli stessi punti: qui l'eco è un vantaggio tuo quanto suo.
- **Mai solo a orecchio**: ogni mossa ha una posa e un segno a terra.
- **Consiglio della Custode** ancora vero: «le cariche arrivano dritte: muoviti di lato, non indietro».
- **Zona dei colpi**: raggio 14, zona proposta `[10, 16]` (larga quanto la prima fila). In fase 3 la stessa, sulla grancassa.
- **Tetto di proiettili**: circa 60, 60 e 35 nelle tre fasi. Oggi arriva a 76.

### Spazi e tempi (provati con uno script sulla pianta)

- **Contromarcia**: dalla striscia si esce sempre a piedi, con 24 px di margine.
- **Incrocio**: per la seconda corsa 34 tick lasciavano 8 px di margine; con **40** sono 17.
- **Muri**: con il varco a caso in tutta la stanza, il 3–5% delle volte serve lo scatto per arrivarci. Entro 90 px ci si arriva sempre a piedi.
- **Grancassa**: un giocatore simulato attento prende in media un colpo ogni quattro mosse con 8 note per anello, uno ogni tre con 10. Per questo sono 8.
- **Ultimo squillo**: un colpo ogni quattro mosse con ventagli da 3, uno ogni tre con ventagli da 5.
- La prova non mescola le mosse e non conta la seconda fila e i rinforzi: quello si misura in gioco.

### Pose e animazioni (Aseprite, Lua)

- **Prima fila** (mazziere e due trombe) in celle 120×88, 2 forme (intera, strappata), in quattro versi: destra, sinistra, su, giù. Sinistra è la destra specchiata.
- Per ogni verso `marcia` (8 f, un passo per battito), `squillo` (cast e act), `corsa` (4 f). In un verso solo `dietrofront`, `spent`, `ascolta`.
- **Seconda fila** (due ottoni e la grancassa) a parte, stesse pose, con la versione vuota e trasparente.
- **Grancassa** da sola per la fase 3: `marcia`, `batte`, `onda`, `cerca`.
- `trans1` (14 f), `trans2` (16 f), `death` (18 f), divise che si piegano (6 f).
- **Stanza**: fondale 480×270, strato dei lampioni accesi, strada intera, spezzata e completa. **Pezzi**: sei strumenti a terra (spenti, accesi, in piedi).
- File nuovi `art/aseprite/fanfara.lua` e `fanfara_room.lua`.

### Numeri

- **Vita**: oggi 7800 (5850 in gioco). Misurata col bot su 20 scontri, cade in **11–49 s, mediana circa 20**. Punto di partenza **26000** (19500 in gioco), poi si tara fra 70 e 100 s.
- **Danni**: moltiplicatore 1, non più 0,75: i numeri sopra sono quelli veri.
- Il bot non accorda le canne: la misura dice la durata senza quell'aiuto.

### Cosa cambia nel codice

- **File nuovo** `sim/fanfara.gd`: strada, seconda fila (rilegge posizioni e mosse della prima di 60 tick prima), corse, ascolto, grancassa, strumenti a terra.
- **Movimento** nuovo `parade`; **verbi** nuovi `countermarch`, `dacapo`, `crossing`, `bassdrum`, `lastcall`. `fan`, `wall` e `summon` si riusano, il varco vicino come parametro.
- **Musica**: tace all'alt, con lo stesso aggancio del Timpanista.
- **Vista** in `view/fanfara_view.gd`; dati e testi in `bosses_gd.json`, stanza in `rooms_gd.json`.
- **Golden**: strada A. Cambiano le partite che la incontrano.
- **Test**: resta sulla strada fuori dalle corse; ogni corsa finisce sulla strada; la seconda fila passa negli stessi punti 60 tick dopo e non prende colpi; il varco è sempre entro 90 px; mai più di 3 rinforzi; la nota accordata la ferma una volta sola per ciclo; il cerchio si stringe con la vita; dopo la morte tacciono strumenti e seconda fila.

### Testi

| Dove | Italiano | Inglese |
|---|---|---|
| Banner fase 3 | SENZA PIAZZA | NO WAY BACK |
| Codex | L'ordine diceva: parte dalla piazza e vi ritorna. L'ultima parola è stata cancellata, e nessuno ha mai dato l'alt. | The order read: leave the square, and return to it. The last word was struck out, and no one ever called the halt. |

Le battute della Custode restano come sono.

### Che cosa è diverso dalla storia approvata

1. **La seconda fila** segue di due battiti e passa negli stessi punti: la storia diceva due battute. È lo stesso ritardo delle tue Voci, e la striscia si ricorda meglio.
2. **La nota che la fa voltare** è un'aggiunta: usa le canne del Canneto e anticipa sia l'alt sia lo Scampanio.
3. **La grancassa** alterna note e onde: un'onda a ogni battito, come diceva la storia, nella prova del Timpanista non si schivava una volta su due.
4. **La strada che si chiude alla morte** è un'aggiunta: la parola cancellata torna al suo posto.

### Domande

1. **La seconda fila non si colpisce**: propongo che i colpi la attraversino, così il bersaglio è sempre uno e si legge subito. Va bene, o preferisci che colpirla tolga vita come la prima? → **I colpi la attraversano.**
2. **La canna accordata la ferma** per 50 tick, una volta per ciclo. Va bene, o preferisci che tolga solo vita, senza interrompere l'attacco? → **La ferma.**

---

## 14. Scheda: il Gran Bibliotecario (approvata e realizzata)

Approvata il 2026-12-24 con le due proposte: il cerchio lo ferma per 60 tick una volta per ciclo, la Confisca non si evita e il rimedio è solo il libro. Differenze fra scheda e gioco:

- **Vita 29000** (la scheda partiva da 23000). Col bot, 18 scontri: 37–114 s, mediana 78. Il bot non attira nei cerchi e non rompe il libro apposta. Proiettili insieme: 15, 20 e 60 circa.
- **Cambio 2** dura 180 tick, non 156: prima torna al centro camminando (90 tick), poi posa la lampada a terra e abbassa il dito. La lampada resta accesa accanto a lui per tutta la fase 3.
- **Cammina anche mentre prepara** Zitto, Richiamo e Catalogo, a 0,6 del passo.
- **Il cerchio cade in modo che lui parta fuori**: se gli sei troppo vicino si sposta quanto basta. Dentro ci entra solo con i suoi passi.
- **La parete dei cassetti** chiude tutta la larghezza (x 16–464), con gli scaffali ai lati, così nessuno si ripara dalle parole negli angoli. I cassetti sono sempre 24.
- **Il libro è largo quanto il banco** per i colpi, e i tuoi proiettili passano sopra quel banco: si rompe da ogni lato con tutti gli Strumenti (provato in `test_bibliotecario`).
- **Catalogo** usa un verbo suo, `drawers`: i cassetti che si aprono sono quelli più lontani da te.
- **Morte**: dopo il gesto chiude il registro e fa gli ultimi passi lungo la corsia, a sinistra. Il centro resta libero, perché lì si apre il passaggio per il Campanile. Il registro resta a terra accanto alla pila, non su un banco. Si riaccendono tre lampade: la quarta è quella che ha con sé.
- **Ronda** ha tre versi (di lato, di fronte, di schiena), specchiati, invece di cinque direzioni.

Primo boss grande della Biblioteca Muta, 3 fasi, 70–100 s. Storia approvata in `storia-e-boss.md` §4, stile in `biblioteca-art.md`. Gli altri boss riempiono la stanza di rumore. Lui te lo **toglie**, lo mette da parte, e alla fine te lo rende tutto insieme.

### Concetto

Fratello dell'Archivista. Cominciò chiedendo di abbassare la voce, per amore dei libri, e il Silenzio gli diede ragione. Da allora ogni voce che ha zittito è in un cassetto, con la sua etichetta: non ne ha buttata via nessuna. Non è crudele. È stanco, e non sa più come si fa a smettere.

**Figura**: altissimo e curvo, il più alto del livello. Toga fatta di schede di catalogo, occhiali tondi senza occhi, gli stessi dell'Archivista. Tiene sempre un dito dove dovrebbe esserci la bocca. La bocca non c'è, come in tutti nella Biblioteca: quando toglie il dito si vede un foglio bianco, e le parole escono da lì.

**Palette**: viola della toga (qui è permesso, porta il silenzio), schede avorio, legno scuro, ottone degli occhiali. Azzurro solo per le voci chiuse nei cassetti e nel libro. Rosa solo per ciò che ferisce.

### Le due regole dello scontro

**1. Dentro un cerchio di silenzio tace anche lui.** I suoi cerchi spengono le tue Voci, come nel resto del livello. Ma se è lui a finirci dentro, resta **senza parole** per 60 tick: fermo, l'attacco in corso si interrompe.
   - Il cerchio cade su di te e lui ti segue camminando. Se esci dalla parte opposta alla sua, per raggiungerti ci passa in mezzo.
   - Succede **una volta per ciclo** di attacchi. Poi il cerchio in cui è caduto si consuma.
   - Per colpirlo bene bisogna restare **fuori** dal cerchio, con le Voci fuori: è il consiglio dell'Archivista, alla lettera.

**2. Quello che ti toglie sta in un posto preciso.** Con la *Confisca* chiude una tua Voce in un libro, su uno dei quattro banchi. Il libro si vede sempre, anche al buio.
   - Se lo rompi (tre colpi) la Voce torna subito, e il suo ritorno gli toglie il 3% della vita.
   - Se lo lasci stare, si riapre da solo dopo 480 tick (8 secondi), senza danno.
   - Mai più di una Voce alla volta.

### Scenografia

Stanza dedicata `boss_bibliotecario`, la **sala di lettura grande**. Pianta delle tre fasi: `boss-shots/bibliotecario/pianta.png` (viola lui e i cerchi, rosa i pericoli, marrone i banchi, azzurro le voci chiuse, tratteggio i corridoi, nero le ombre dei banchi, giallo la lampada, arancio i tarli, bianco un esempio di dove sei tu).

| Pezzo | Dove | Che cosa fa |
|---|---|---|
| **Quattro banchi** | (120, 104), (360, 104), (120, 188), (360, 188), 40×14 | riparo dalle schede e dalla lampada; ci poggia il libro della Confisca |
| **Lampade verdi** | una per banco | si spengono al cambio 1, tornano alla morte |
| **Parete dei cassetti** | in alto, x 64–416 | 24 cassetti. Le etichette si accendono di azzurro: nessuna all'inizio, 5 in fase 2, 12 in fase 3 |
| **I corridoi** | croce fra i banchi: x 240 e y 146 | il tappeto consumato dai suoi passi, dice dove può andare |
| **Cartelli** | pareti laterali | solo dipinti, senza scritte leggibili |

### Fasi

| | Fase 1 — *Regolamento* | Fase 2 — *Silenzio in sala* | Fase 3 — *Ad alta voce* |
|---|---|---|---|
| Vita | 100% → 65% | 65% → 30% | 30% → 0 |
| Forma | toga chiusa, dito alle labbra, registro sotto il braccio | lampada in mano, schede che si staccano dalla toga | dito abbassato, foglio bianco, toga che si sfoglia |
| Movimento | cammina nei corridoi verso di te, 36 px/s, si ferma a 40 px | uguale, 40 px/s | fermo al centro (240, 146) |
| Pausa tra attacchi | 56 tick | 44 | 34 |
| Stanza | lampade accese, cassetti chiusi | buio, luce solo dalla sua lampada e dal libro | cassetti aperti, luce azzurra dalla parete |

Camminando non ferisce: chi gli sta davanti viene spostato.

### Move set

**Fase 1 — Regolamento** (ciclo fisso: *Zitto*, *Richiamo*, *Zitto*, *Catalogo*)

1. **Zitto** (**nuovo**: `shush`) — *posa*: si china, il dito si alza davanti al viso. *Colpo*: un cerchio di silenzio di raggio 52 dove sei tu. Resta 300 tick e non ferisce. *Telegrafo*: il contorno viola già usato nel livello, 40 tick. Al massimo due cerchi insieme.
2. **Richiamo** (**nuovo**: `recall_cards`) — *posa*: apre il registro e ne sfila un mazzo. *Colpo*: 3 file di 5 schede verso di te, una ogni 16 tick, larghe 0,7 radianti. I banchi le fermano. *Telegrafo*: le schede si aprono a ventaglio nella mano, 36 tick. Danno 11.
3. **Catalogo** (`summon`) — *posa*: indica la parete. *Colpo*: tre cassetti si aprono ed escono tarli; in fase 1 al massimo 3 vivi. *Telegrafo*: i cassetti tremano, 40 tick.
   - **Finestra**: *cerca il segno nel registro* 60 tick, chino sul libro.

**Cambio 1 — "Silenzio in sala"** (120 tick, invulnerabile). Resta dov'è e chiude la mano quattro volte: a ogni battito una lampada si spegne e la sala si fa più buia. L'ultima non si spegne, si stacca dal banco e gli viene in mano. Banner della fase 2 (c'è già).

**Fase 2 — Silenzio in sala** (ciclo fisso: *Confisca*, *Ronda*, *Zitto II*, *Richiamo II*)

4. **Confisca** (**nuovo**: `seize`) — *posa*: tende la mano aperta verso una tua Voce, poi la chiude. *Colpo*: la Voce diventa un segno azzurro e vola in un libro, su un banco ad almeno 90 px da te. *Telegrafo*: un filo fra la sua mano e la Voce scelta, 44 tick. Nessun danno. Non si evita: si rimedia al libro.
   - Se c'è già una Voce nel libro, salta la mossa.
5. **Ronda** (**nuovo**: `patrol`) — *posa*: alza la lampada e si gira piano. *Colpo*: un cono di luce largo 12 gradi spazza 200 gradi in 170 tick, partendo di lato rispetto a te. **I banchi fanno ombra**: dietro non arriva. *Telegrafo*: tutto il settore che coprirà si tinge di rosa, 44 tick, e le ombre dei banchi restano scure. Danno 18.
   - Il libro della Confisca non fa ombra e la luce non lo rompe.
   - **Finestra**: *la lampada fuma* 60 tick, la regola a testa bassa.
6. **Zitto II** — due cerchi: uno su di te, l'altro **sul libro**, se c'è, così le Voci rimaste non ti aiutano a romperlo. Se non c'è, a caso.
7. **Richiamo II** — 4 file di 5 schede, una ogni 14 tick.

**Cambio 2 — "Ad alta voce"** (156 tick). Porta il dito alle labbra e la mano gli trema. Lo abbassa. I cerchi di silenzio si restringono e spariscono, il libro si apre da solo e la tua Voce torna. Poi i cassetti già accesi si aprono uno alla volta, da sinistra a destra, e le voci chiuse lì dentro scendono verso di lui in fili azzurri. Banner nuovo **AD ALTA VOCE**.

**Fase 3 — Ad alta voce** (ciclo fisso: *Grido*, *Tutte insieme*)

Niente più silenzio: le tue Voci suonano sempre, per tutta la fase.

8. **Grido** (**nuovo**: `shout`) — *posa*: braccia aperte, il foglio si riempie di segni. *Colpo*: 3 righe di parole scendono dalla parete a 80 px/s, una ogni 110 tick. Ogni riga ha due spazi bianchi larghi 46 px. Due battiti dopo la stessa riga ripassa, **uguale, con gli spazi negli stessi punti**: è il canone. *Telegrafo*: i due spazi si illuminano a terra prima che la riga parta, 44 tick. Danno 12.
   - Uno dei due spazi sta sempre entro **90 px** da te o dallo spazio di prima.
   - Le parole passano sopra i banchi. Sono larghe 16 px, una ogni 20: poche e grandi, perché fino a quattro righe stanno in sala insieme.
9. **Tutte insieme** (**nuovo**: `outcry`) — *posa*: si piega in avanti, le voci escono a fiotti. *Colpo*: una spirale di 4 bracci, una nota ogni 6 tick a 95 px/s, che cambia verso ogni 60 tick. A ogni cambio **si spezza**: un vuoto di 16 tick, il momento per passare. 180 tick in tutto. I banchi fermano le note. *Telegrafo*: 30 tick. Danno 11.
   - **Finestra**: *senza fiato* 80 tick, si appoggia alle ginocchia.

**Morte** (170 tick): niente esplosione. La sala tace. Porta piano il dito alle labbra, per abitudine. Si ferma a metà, ci ripensa, lo abbassa. Chiude il registro e lo posa sul banco più vicino. Le lampade verdi si riaccendono una dopo l'altra e le etichette dei cassetti sono tutte spente: vuoti. La toga si affloscia in una pila di schede ordinate, con gli occhiali sopra.

### Regole di tutti i boss, qui

- **Senza Voci** (Solista): la Confisca chiude nel libro un suo **sigillo**. Finché il libro è intero lui subisce metà danno; romperlo toglie il sigillo e il 3%, come per tutti. Si riapre da solo dopo 480 tick.
- **Con una Voce sola** resti qualche secondo senza eco: è il cuore dello scontro. La Ronda, che viene subito dopo, non la richiede.
- **Mai solo a orecchio**: ogni mossa ha una posa e un segno a terra.
- **Consiglio dell'Archivista** ancora vero: «Combattilo fuori dai cerchi scuri, e lascia che le Voci lavorino per te».
- **Zona dei colpi**: raggio 13, zona proposta `[7, 24]`: è stretto e molto alto.
- **Tetto di proiettili**: circa 20, 25 e 75 nelle tre fasi. Oggi arriva a 99.

### Spazi e tempi (provati con uno script sulla pianta)

- **Attirarlo nel cerchio**: chi ci prova ci riesce nel 92% dei casi, chi si muove a caso nel 17%. Con il passo e il raggio di oggi (24 px/s, 46 px) sarebbe il 63%.
- **Ronda**: nella prova un banco che fa ombra si raggiunge sempre a piedi. Lo script però non conta schede, tarli e cerchi.
- **Libro**: per arrivarci servono 58 tick in media, 181 nel caso peggiore, su 480.
- **Grido**: con gli spazi entro 90 px ci si arriva sempre a piedi. Entro 120 px serve lo scatto una volta su nove, a caso in tutta la stanza una volta su tre è impossibile.
- **Righe insieme**: al massimo quattro, circa 70 parole. Con il passo fitto del muro di oggi (12 px) sarebbero più di 110, oltre il tetto.
- **Tutte insieme**: un giocatore simulato attento prende un colpo ogni 50 mosse circa. Da sola è facile: se in gioco annoia si stringe.
- La prova guarda una mossa alla volta. La difficoltà vera si misura in gioco.

### Pose e animazioni (Aseprite, Lua)

- **Lui** in celle 96×112, 3 forme (toga chiusa, con lampada, sfogliata). Di fronte e di schiena; di lato si specchia.
- Fase 1: `idle`, `passo` (8 f), `zitto`, `registro`, `indica`, `cerca`. Fase 2: `passo`, `mano`, `ronda` (5 direzioni), `fumo`. Fase 3: `idle`, `grido`, `insieme`, `fiato`. In tutte `muto` (senza parole).
- `trans1` (12 f), `trans2` (16 f), `death` (18 f).
- **Stanza**: fondale 480×270, strato delle lampade accese, strato del buio, parete dei cassetti chiusa, accesa e aperta.
- **Pezzi**: banco con e senza lampada, libro chiuso, incrinato e rotto, scheda in volo, sei parole senza lettere vere, filo di voce.
- File nuovi `art/aseprite/bibliotecario.lua` e `bibliotecario_room.lua`. Da `sagrato_npcs.lua` prende gli occhiali dell'Archivista, senza gli occhi.

### Numeri

- **Vita**: oggi 10400. Misurata col bot su 12 scontri, cade in **15–63 s, mediana 39**. Punto di partenza **23000**, poi si tara fra 70 e 100 s.
- **Danni**: quelli scritti sopra, moltiplicatore 1.
- Il bot non attira nei cerchi e non rompe il libro apposta: la misura dice la durata senza questi due aiuti.

### Cosa cambia nel codice

- **File nuovo** `sim/bibliotecario.gd`: corridoi, cerchi, libro, lampada con ombre, righe di parole.
- **Movimento** nuovo `aisles`; **verbi** nuovi `shush`, `recall_cards`, `seize`, `patrol`, `shout`, `outcry`. `summon` si riusa.
- **Voce confiscata**: usa `stolen_by`, già fatto per i ladri. Torna sempre: libro rotto, tempo scaduto, cambio 2, morte del boss.
- **Vista** in `view/bibliotecario_view.gd`; dati e testi in `bosses_gd.json`, stanza in `rooms_gd.json`. `boss_biblioteca` resta per gli altri boss del livello.
- **Golden**: strada A. Cambiano le partite che lo incontrano.
- **Test**: resta nei corridoi; entra in un cerchio e tace una volta per ciclo; mai più di due cerchi e di una Voce chiusa; la Voce torna in tutti e quattro i modi; il sigillo c'è solo senza Voci; dietro un banco la lampada non ferisce; la riga che ripassa ha gli stessi spazi, sempre entro 90 px; in fase 3 nessun silenzio.
- **Prestazioni**: fotogrammi misurati con 5 Voci, al buio e durante il Grido.

### Testi

| Dove | Italiano | Inglese |
|---|---|---|
| Banner fase 3 | AD ALTA VOCE | OUT LOUD |

Le battute dell'Archivista e la voce del codex restano come sono.

### Che cosa è diverso dalla storia approvata

1. **Il cerchio zittisce anche lui**: la storia diceva solo che i suoi cerchi ti tolgono le Voci. È la regola generale del §2: la meccanica del livello serve a entrambi.
2. **Il libro rotto gli toglie il 3%**: dà un motivo per andarci, oltre a riavere la Voce.
3. **I banchi fanno ombra** alla lampada: senza, la Ronda si schiverebbe solo con lo scatto.
4. **Il Grido ripassa due battiti dopo**: è un'aggiunta, il canone del gioco detto da chi lo aveva proibito.
5. **Il libro sta su un banco**, non su uno scaffale: si raggiunge da ogni lato.

### Domande

1. **Il cerchio lo ferma** per 60 tick, una volta per ciclo. Va bene, o preferisci che gli tolga solo l'attacco in corso, senza fermarlo?
2. **La Confisca non si può evitare**: propongo che il rimedio sia solo il libro, così la mossa si vede sempre. Va bene, o preferisci che tagliare il filo con lo scatto la annulli?

---

## 15. Scheda: il Rilegatore (mini-boss, approvata e realizzata)

Approvata il 2026-12-24 con le due proposte: se lo Strappo o il Cucito stretto ti prendono le Voci restano cucite 120 tick, e alla morte si scuce le labbra ma resta zitto. Differenze fra scheda e gioco:

- **Vita 11000** (la scheda partiva da 14000). Col bot, 13 scontri: 19–137 s, mediana 46. Il bot non cerca i nodi. Nessun proiettile.
- **Il Cucito stretto apre la fase 2** invece di chiuderne il ciclo: era l'ultima di quattro mosse, e col bot in 10 scontri su 14 non arrivava mai. Ora si vede appena dopo il titolo.
- **Cucito stretto, uscita dallo spicchio**: con lui in un angolo del riquadro, dal punto più lontano servono il passo e uno scatto (129 px in 60 tick). Da quasi tutta la stanza basta il passo.
- **I punti sulle labbra sono di filo scuro**, non avorio: chiari sembravano denti. Resta d'avorio il capo che pende.
- **Il rocchetto sta di traverso** sulla schiena, così si vede anche di fronte. Quando il filo si richiude addosso a lui scorre lungo la stessa cucitura, partendo dal primo punto.
- **Celle 96×72** invece di 80×64, per farci stare l'ago. Il Punto ha tre versi (di lato, di fronte, di schiena), specchiati.
- **I libri** sono dodici, sulla parete alta: durante lo scontro li copre in parte la barra della vita, alla morte sono liberi e si aprono tutti.

Mini-boss della Biblioteca Muta: 2 fasi, scontro breve (35–50 s). Storia approvata in `storia-e-boss.md` §4, stile in `biblioteca-art.md`. Il Gran Bibliotecario ti toglie le voci e le conserva. Lui le **chiude**: cuce tutto quello che trova aperto.

### Concetto

I libri cancellati si aprivano da soli, come per farsi vedere. Lui li ha cuciti tutti, anche quelli che piangevano. Le labbra dei Lettori sono opera sua, e anche le proprie: è stato il primo punto che ha imparato. Non odia nessuno. Per lui una cosa aperta è una cosa rotta, e lui ripara.

**Figura**: basso e largo, il contrario del Gran Bibliotecario. Grembiule di cuoio con le tasche piene di fili, maniche rimboccate, labbra cucite a punti grossi, ditale d'ottone. In mano un ago ricurvo grande come una spada; sulla schiena un rocchetto alto quanto il busto, che gira quando il filo scorre.

**Palette**: cuoio bruno, ferro dell'ago, ottone di ditale e occhielli, filo avorio cerato. Niente viola: non porta silenzio. Rosa solo quando il filo si tende per colpire. Azzurro solo per i nodi, che sono a tuo favore.

### Le due regole dello scontro

**1. Il filo a terra non fa male. Fa male quando lui tira.** Ogni sua carica è un punto di cucito: pianta l'ago dove si ferma e il filo resta a terra, teso fra un punto e l'altro. Con lo *Strappo* lo tira, e la cucitura si chiude **un angolo alla volta, nell'ordine in cui l'ha cucita**.
   - È il canone, fatto col filo: quello che hai visto cucire torna uguale, un angolo per battito.
   - Per salvarsi basta non stare dentro un angolo. Passare sopra il filo non costa niente.

**2. Dove il filo si incrocia si fa un nodo.** Se una carica attraversa un filo già a terra, lì resta un nodo. Dopo lo *Strappo* il filo gli si impiglia addosso: è la **finestra**, 50 tick più 20 per ogni nodo, fino a **110**.
   - La carica punta te, quindi i nodi li decidi tu: mettiti in modo che per raggiungerti debba ripassare sul suo filo.
   - Più nodi vuol dire anche più angoli addosso a te. È una scommessa, non un regalo.

### Scenografia

Stanza dedicata `boss_rilegatore`, la **legatoria chiusa**. Pianta delle due fasi: `boss-shots/rilegatore/pianta.png` (cuoio lui, avorio il filo, giallo i punti e gli occhielli, azzurro il nodo, rosa gli angoli e gli spicchi che si chiudono, più scuro quello che viene dopo, marrone le presse, arancio i tarli, bianco un esempio di dove sei tu; il tratteggio è la zona da cui parte il *Cucito stretto*).

| Pezzo | Dove | Che cosa fa |
|---|---|---|
| **Due presse a vite** | (96, 84) e (384, 196), raggio 9 | ostacoli: una carica ci si ferma contro, e il punto viene più corto |
| **Sei occhielli d'ottone** | pareti: (16, 100), (464, 192), (150, 22), (330, 22), (150, 254), (330, 254) | ci passa il filo del *Cucito stretto*; si vedono fin dall'ingresso; lontani dalle porte |
| **Libri cuciti** | scaffali della parete alta | solo dipinti: tremano quando tira, si aprono alla sua morte |
| **Rocchetti e matasse** | pareti laterali | solo dipinti |

La stanza non ha una zona di silenzio.

### Fasi

| | Fase 1 — *Il filo* | Fase 2 — *Cucito stretto* |
|---|---|---|
| Vita | 100% → 40% | 40% → 0 |
| Forma | grembiule allacciato, rocchetto pieno | rocchetto quasi vuoto, grembiule scucito che pende, filo avvolto alle braccia |
| Movimento | fermo mentre cuce; dopo lo *Strappo* cammina verso di te, 32 px/s | uguale, 40 px/s |
| Pausa tra attacchi | 50 tick | 36 |
| Fili a terra | al massimo 4 | al massimo 5, o i 3 grandi |

### Move set

**Fase 1** (ciclo fisso: *Punto*, *Chiamata*, *Punto*, *Strappo*)

1. **Punto** (**nuovo**: `sew`, sulla carica di oggi) — *posa*: abbassa la spalla, l'ago dietro. *Colpo*: due cariche di fila verso di te, 270 px/s, lunghe fino a 140 px. Alla fine pianta l'ago e il filo resta a terra. *Telegrafo*: la corsia rosa, 38 tick la prima e 26 la seconda; la mira si blocca negli ultimi 8. Danno 16.
   - Il secondo *Punto* continua la stessa cucitura: quattro tratti in tutto.
2. **Chiamata** (`summon`) — *posa*: batte due volte il ditale sull'ago. *Colpo*: 2 tarli, al massimo 3 vivi. *Telegrafo*: 40 tick.
3. **Strappo** (**nuovo**: `stitch`) — *posa*: pianta i piedi, si passa il filo dietro la schiena. *Colpo*: tira, e i punti saltano dal primo in poi. Ogni volta il filo scatta dritto e chiude l'angolo: tre angoli, uno a battito (30 tick). *Telegrafo*: il filo trema e si tinge di rosa, l'angolo che sta per chiudersi si riempie di rosa, i seguenti in rosa più scuro; 44 tick prima del primo. Danno 16.
   - **Se ti prende, ti cuce**: le tue Voci tacciono per 120 tick, con due punti di filo sopra. Una volta per *Strappo*.
   - **Finestra — *impigliato***: 50 tick, più 20 per nodo.

**Cambio — "Cucito stretto"** (100 tick, invulnerabile). Gira il rocchetto: è finito. Resta un momento a guardarlo. Poi trova il capo dell'orlo del suo grembiule e lo tira: si scuce da solo per continuare a cucire. Il filo rimasto a terra si riavvolge scivolando sul pavimento, non sparisce. Banner nuovo **CUCITO STRETTO**.

**Fase 2** (ciclo fisso: *Punto II*, *Strappo II*, *Chiamata II*, *Cucito stretto*)

4. **Punto II** — tre cariche: 34, 24 e 24 tick di avviso.
5. **Strappo II** — due angoli, 40 tick prima del primo. Stessa finestra coi nodi.
6. **Chiamata II** — 3 tarli, al massimo 4 vivi.
7. **Cucito stretto** (**nuovo**: `web`) — *posa*: cammina svelto verso il centro (90 px/s, al massimo 110 tick) e lancia l'ago. *Colpo*: l'ago corre da un occhiello all'altro passando per le sue mani: tre fili da parete a parete, sei spicchi. L'ago in volo non ferisce. Poi tira tre volte: si chiudono **uno spicchio sì e uno no**, poi gli altri, poi di nuovo i primi. *Telegrafo*: i tre spicchi si riempiono di rosa per 60 tick; ogni tirata è a due battiti dalla precedente. Danno 18.
   - **C'è sempre un'apertura**: metà degli spicchi è libera, e quello accanto al tuo lo è sempre. I fili non fermano chi cammina.
   - Anche qui, se ti prende ti cuce le Voci, una volta per mossa.
   - **Finestra — *avvolto***: 90 tick. I tre fili gli tornano addosso tutti insieme.

**Morte** (150 tick): niente esplosione. Il filo si sfila: prima dagli occhielli, poi dal grembiule, dalle maniche, dal rocchetto. I libri alle pareti si aprono uno dopo l'altro, e su ogni pagina si legge per un momento una riga di musica. L'ultimo filo è quello delle sue labbra. Si siede, si tocca la bocca col ditale e resta lì, con l'ago posato accanto.

### Regole di tutti i boss, qui

- **Senza Voci** (Solista): non c'è niente da cucire, resta solo il danno.
- **Mai due volte senza Voci**: se sono già cucite, un altro colpo non allunga il tempo.
- **Mai solo a orecchio**: angoli e spicchi hanno il rosa a terra; l'ordine si vede dal rosa più chiaro e più scuro.
- **Nessuna sovrapposizione**: durante *Strappo* e *Cucito stretto* lui sta fermo. Restano solo i tarli.
- **Zona dei colpi**: raggio 9, zona proposta `[6, 14]`: largo e basso.
- **Proiettili**: nessuno. Oggi arriva a 30, con una spirale che non c'entra col filo.

### Spazi e tempi (provati con uno script sulla pianta)

- **Strappo**: quando parte, chi si muove a caso è dentro un angolo nel 36% dei casi. A piedi si esce sempre da tutti e tre, senza scatto. Gli angoli coprono in media il 9% della stanza, al massimo il 37%.
- **Nodi**: in quattro cariche chi si muove a caso ne fa almeno uno nel 41% dei casi. Chi li cerca ci riesce sempre, e ne fa quasi sempre tre. La prova non conta tarli e danni: in gioco sarà più difficile.
- **Cucito stretto**: con 60 tick di avviso si cambia spicchio a piedi da ogni punto provato. Con 44 tick, nel 5% dei casi servirebbe lo scatto.
- La prova guarda una mossa alla volta. La difficoltà vera si misura in gioco.

### Pose e animazioni (Aseprite, Lua)

- **Lui** in celle 80×64, 2 forme. Di fronte e di schiena; di lato si specchia.
- Per ogni forma: `idle` (6 f), `passo` (8 f), `cast`/`act` di `punto`, `tira`, `chiama`, e `spent` (6 f, impigliato). Solo forma 2: `cast`/`act_lancia` e `avvolto` (6 f).
- `trans` (14 f), `death` (18 f).
- **Filo**: disegnato dal gioco, non dal foglio: lento a terra, che trema, teso, che si riavvolge. Punto piantato e nodo sono due pezzi piccoli.
- **Pezzi**: ago in volo in otto direzioni, occhiello vuoto e infilato, pressa, punti sopra una Voce cucita.
- **Stanza**: fondale 480×270 e strato dei libri aperti.
- File nuovi `art/aseprite/rilegatore.lua` e `rilegatore_room.lua`.

### Numeri

- **Vita**: oggi 2600. Misurata col bot su 14 scontri, cade in **4–31 s, mediana 10**. Punto di partenza **14000**, poi si tara fra 35 e 50 s.
- Il bot non cerca i nodi: la misura dice la durata senza quell'aiuto.

### Cosa cambia nel codice

- **File nuovo** `sim/rilegatore.gd`: punti, fili, nodi, angoli, spicchi, Voci cucite.
- **Verbi** nuovi `sew`, `stitch`, `web`; `summon` si riusa. `charge` degli altri boss non cambia.
- **Voci cucite**: stesso effetto di una zona di silenzio, ma a tempo. Finisce sempre: allo scadere, al cambio, alla sua morte.
- **Vista** in `view/rilegatore_view.gd`; dati e testi in `bosses_gd.json`, stanza in `rooms_gd.json`.
- **Golden**: strada A. Cambiano le partite che lo incontrano e il nome della sua stanza nelle mappe.
- **Test**: il filo a terra non ferisce; gli angoli si chiudono nell'ordine in cui sono stati cuciti; fuori da un angolo nessun danno; i nodi allungano la finestra fino a 110 e non oltre; la pressa ferma la carica; nel *Cucito stretto* metà degli spicchi è sempre libera, e quello accanto è libero; le Voci cucite tornano in tutti i modi; dopo la morte nessun filo ferisce.
- **Prestazioni**: fotogrammi misurati con 5 Voci, durante *Strappo* e *Cucito stretto*.

### Testi

| Dove | Italiano | Inglese |
|---|---|---|
| Banner fase 2 | CUCITO STRETTO | SEWN SHUT |
| Codex | I libri cancellati si aprivano da soli, come per farsi vedere. Lui li ha cuciti tutti. Anche quelli che piangevano. | The erased books kept opening on their own, as if to be seen. He sewed them all shut. Even the ones that wept. |

### Che cosa è diverso dalla storia approvata

1. **Lo Strappo chiude angoli, non linee**: la storia diceva che i fili colpiscono lungo la linea. Una linea sottile si evita stando fermi; un angolo chiede di spostarsi.
2. **I nodi** sono un'aggiunta: la storia lo faceva impigliare solo dopo lo Strappo grande. Così la finestra dipende da te.
3. **Le Voci cucite** sono un'aggiunta: la regola del livello è che il nemico ti toglie il coro, e lui non lo faceva.
4. **I fili non fermano chi cammina**: l'«apertura» della storia diventa lo spicchio libero accanto al tuo.
5. **Le labbra cucite**, sue e dei Lettori, sono un'aggiunta: la regola visiva del livello è che nessuno ha la bocca.

### Domande

1. **Le Voci cucite**: se lo *Strappo* ti prende, tacciono per 2 secondi oltre al danno. Va bene, o preferisci che faccia solo danno, e che il coro lo tocchino soltanto gli altri boss del livello?
2. **La morte**: si scuce anche le labbra, ma resta zitto. Va bene, o preferisci che gli esca una nota sola, la prima voce che si sente nella Biblioteca?

---

## 16. Scheda: il Palinsesto (approvata, in gioco)

Approvata con le due proposte delle Domande: leggere le quattro note lo ferma 90 tick; alla morte la canzone suona intera. In gioco cambia questo:

- **Vita 36000**, non 30000: col bot 11 scontri durano 36–139 s, mediana 81. Il bot non cerca le note: chi le legge finisce prima.
- **In fase 3 *La canzone* viene prima di *Due stesure***: con le armi più forti la fase finiva senza che si sentisse un verso.
- **Zona dei colpi** 30 px di mezza larghezza e 44 di altezza.
- **Proiettili**: al massimo 67.
- **I banner aspettano il gesto**: stanno sopra di lui, quindi RISCRITTURA esce quando la lama gli è già passata addosso e IL TESTO SOTTO quando compare l'oro.
- **Note della canzone**: se arrivano più file insieme si illumina a terra solo il varco della prossima che ti raggiunge; delle altre si vede la soglia chiara sulla fila.
- **Raschietto spezzato**: i pezzi restano distesi sotto di lui e non fermano nessuno.
- **Prestazioni** con 5 Voci: mediana 1,4–1,5 ms a fotogramma, 99% entro 2,5 ms.
- **Da giudicare a orecchio**: la melodia, che è composta apposta.

Secondo boss grande della Biblioteca Muta, 3 fasi, 70–100 s. Storia approvata in `storia-e-boss.md` §4, stile in `biblioteca-art.md`. Il Gran Bibliotecario conserva, il Rilegatore chiude. Lui è quello a cui l'hanno fatto: **una pagina cancellata mille volte, che vuole solo essere letta**.

### Concetto

La pergamena costava cara, così la si raschiava per scriverci sopra. Il Silenzio l'ha raschiata mille volte. Ogni raschiatura gli ha fatto male, e ogni testo nuovo ha coperto quello che era. Attacca perché è l'unico modo rimasto di farsi guardare. Sotto a tutto c'è una canzone di quattro righe, ancora intera.

**Figura**: una pergamena enorme appesa per tre uncini a una trave, alta quasi quattro volte l'eroe e larga altrettanto. I bordi si arricciano come dita. Sopra, tre strati di scritture che scorrono in direzioni diverse. Al centro il foglio è bucato: dal buco si vede il muro dietro, e da lì esce la sua voce. Non è una bocca, non ha labbra né denti: in Biblioteca nessuno ha la bocca. Il raschietto è piantato nel bordo destro, come una scheggia che non riesce a togliersi.

**Palette**: avorio sporco della pelle, inchiostro blu notte, ferro degli uncini, legno del manico. Oro solo nella fase 3 e per la canzone. Niente viola: non porta silenzio. Rosa solo per ciò che ferisce. **Azzurro solo per le note da leggere**, che sono a tuo favore.

### Le due regole dello scontro

**1. Quello che ha scritto torna, nello stesso punto.** Ogni attacco lascia sul pavimento un segno d'inchiostro sbiadito, che non fa male. In fase 2 il raschietto gratta via una fascia di pavimento, e lì **riaffiora l'ultimo attacco**, identico, con gli stessi varchi.
   - Riaffiora sempre e solo l'ultimo, e solo dentro la fascia. Quando ne scrive uno nuovo, i segni vecchi svaniscono.
   - È il canone del gioco fatto con l'inchiostro: chi ricorda dov'era al sicuro lo è ancora.

**2. Se lo leggi, si ferma.** Dentro la fascia raschiata affiorano anche **quattro note azzurre** della canzone. Restano 200 tick. Se le tocchi tutte e quattro, in qualunque ordine, lui resta **letto**: fermo 90 tick, le scritture si calmano, ed è la **finestra** migliore dello scontro.
   - Le note stanno negli spazi liberi dell'attacco che riaffiora, le due più vicine accanto a te.
   - Uscire dalla fascia è sempre facile e sicuro. Restarci per leggere è una scommessa.

### Scenografia

Stanza dedicata `boss_palinsesto`, la **raschiatoia**. Pianta delle tre fasi: `boss-shots/palinsesto/pianta.png` (avorio lui, che in fase 3 è dorato; rosa ciò che ferisce; scuro i segni sbiaditi; chiaro la fascia raschiata; azzurro le note; giallo i punti della melodia; bianco un esempio di dove sei tu).

| Pezzo | Dove | Che cosa fa |
|---|---|---|
| **La trave con gli uncini** | in alto al centro, x 188–292 | lo regge; lui sta lì davanti, dal muro fino a y 100 circa, e non si attraversa |
| **Il pavimento rigato** | tutta la stanza: 8 righe alte 29 px | è una pagina anche lui; le righe servono a *Riga* e dicono dove passerà |
| **Pergamene appese** | pareti laterali e alte | solo dipinte: una decina, più piccole, tutte bianche; alla sua morte si scrivono |
| **Vasca di calce, coltelli, telai** | angoli e pareti | solo dipinti |

Nessun ostacolo a terra: il pavimento deve restare una pagina leggibile. Nessuna zona di silenzio. Dalla porta in alto non si entra mai: le mappe lo escludono già per i boss appesi.

### Fasi

| | Fase 1 — *Prima stesura* | Fase 2 — *Riscrittura* | Fase 3 — *Il testo sotto* |
|---|---|---|---|
| Vita | 100% → 65% | 65% → 30% | 30% → 0 |
| Forma | foglio intero, inchiostro nero ordinato, raschietto piantato nel bordo | strisce raschiate, scritture storte una sull'altra, il buco più largo | strati sollevati come veli, sotto l'inchiostro è d'oro |
| Movimento | fermo; il foglio ondeggia piano sugli uncini | fermo; si tende verso la fascia che raschia | fermo; i veli si alzano a ogni verso |
| Pausa tra attacchi | 56 tick | 44 | 34 |
| Pavimento | pulito, con i segni dell'ultimo attacco | fasce più chiare dove ha raschiato | scuro, con le note d'oro che si accumulano |

### Move set

**Fase 1 — Prima stesura** (ciclo fisso: *Pagina*, *Riga*, *Macchie*). Tre attacchi semplici, da imparare a memoria.

1. **Pagina** (**nuovo**: `leaf`, dal `pages` di oggi) — *posa*: il foglio si solleva da un lato. *Colpo*: l'ombra di una pagina che si volta attraversa la stanza, una colonna di 28 px ogni 8 tick, da una parete all'altra, partendo dal lato opposto al tuo. Ha un varco alto 56 px che sale e scende piano. *Telegrafo*: ogni colonna diventa rosa 40 tick prima. Danno 16.
   - Oggi fra una colonna e l'altra resta uno spazio in cui stare fermi: qui le colonne si toccano, e il varco è l'unica via.
2. **Riga** (**nuovo**: `line`) — *posa*: le scritture scorrono di lato e escono dal bordo. *Colpo*: parole d'inchiostro lunghe 120 px corrono lungo le righe del pavimento a 240 px/s: prima le righe pari, poi le dispari al contrario, poi di nuovo le pari. Una passata ogni 44 tick. *Telegrafo*: le quattro righe si sottolineano di rosa, 40 tick. Danno 14.
3. **Macchie** (**nuovo**: `blots`, dalla pioggia di oggi) — *posa*: si scuote sugli uncini. *Colpo*: 12 gocce d'inchiostro larghe 32 px, una ogni 5 tick, la prima su di te. *Telegrafo*: l'ombra della goccia, 44 tick. Danno 16.
   - **Finestra — *asciuga***: 60 tick, il foglio pende molle.

**Cambio 1 — "Riscrittura"** (120 tick, invulnerabile). Il raschietto si stacca dal bordo da solo. Lui si ritrae, i bordi si chiudono come per coprirsi. Il raschietto gli passa addosso una volta, dall'alto in basso, e una striscia di scrittura cade a terra in polvere. Poi si gira verso il pavimento. Banner **RISCRITTURA** (c'è già).

**Fase 2 — Riscrittura** (ciclo fisso: *Riga II*, *Raschiatura*, *Macchie II*, *Raschiatura*, *Correzione*, *Raschiatura*)

4. **Raschiatura** (**nuovo**: `rewrite`) — *posa*: si tende e trema mentre il raschietto vola di lato. *Colpo*: la lama attraversa la stanza in 56 tick e gratta una fascia alta 64 px, quella in cui sei. Danno 18. Dopo 60 tick, nella fascia **riaffiora l'ultimo attacco** e colpisce di nuovo, danno 14. *Telegrafo*: la fascia si riempie di rosa per 48 tick. Poi i segni dell'attacco si riaccendono di rosa prima di colpire, con i loro soliti tempi.
   - **Raschia anche le Voci**: se una tua Voce è nella fascia quando passa la lama, resta sbiadita e tace per 120 tick. Te no: a te fa solo danno.
   - Le quattro note azzurre compaiono con i segni. **Finestra — *letto***: 90 tick se le prendi tutte, altrimenti nessuna.
5. **Riga II** e **Macchie II** — come prima: *Riga* con quattro passate, *Macchie* con 16 gocce.
6. **Correzione** (**nuovo**: `leaf` con ritorno) — la *Pagina* arriva in fondo, si ferma 12 tick e **torna indietro**, con lo stesso varco. Danno 16.
   - Quando riaffiora dopo la *Raschiatura* fa solo l'andata.
   - **Finestra — *asciuga***: 60 tick, prima dell'ultima *Raschiatura*.

**Cambio 2 — "Il testo sotto"** (150 tick, invulnerabile). Il raschietto torna per un'altra passata. Questa volta il foglio gli si arriccia attorno e lo tiene fermo, finché il manico si spezza. I pezzi cadono a terra e restano lì. Gli strati di scrittura si sollevano uno a uno come veli, e sotto c'è l'oro. Le note sbiadite tornano, le Voci anche. Banner nuovo **IL TESTO SOTTO**.

**Fase 3 — Il testo sotto** (ciclo fisso: *Due stesure*, *La canzone*). Niente più raschietto e niente più Voci cancellate.

7. **Due stesure** (**nuovo**: `twodrafts`) — *posa*: due veli si alzano insieme. *Colpo*: due attacchi vecchi uno sull'altro, uno d'inchiostro e uno d'oro, sfasati di 60 tick. Le coppie sono due e si alternano: *Riga* con *Macchie*, *Pagina* con *Macchie*. *Telegrafo*: rosa per tutti e due, il bordo dice quale stesura è. Danno 14.
   - Mai *Pagina* con *Riga*: nella prova è la coppia che più spesso non lascia una via a piedi.
8. **La canzone** (**nuovo**: `song`) — *posa*: i veli si aprono e dal buco esce la voce. *Colpo*: una riga di musica per volta. Otto file di note scendono a 90 px/s, una ogni 45 tick, con **un varco solo**, largo 48 px, che si sposta come la melodia: nota alta a destra, nota bassa a sinistra. Ogni fila suona la sua nota. *Telegrafo*: il varco si illumina a terra, 120 tick per il primo. Danno 12.
   - Dove passa il varco resta una nota d'oro. Alla fine del verso sul pavimento si legge la riga.
   - I versi sono quattro e vanno in ordine. Se lo scontro è lungo ricomincia, sempre uguale: si impara a memoria.
   - **Finestra — *ascolta***: 90 tick alla fine di ogni verso. Aspetta di sapere se l'hai sentita.

**Morte** (200 tick): niente esplosione. L'inchiostro scivola via strato dopo strato e gocciola dal bordo. Gli uncini si aprono e il foglio si posa piano, disteso contro la parete. Restano quattro righe di musica, intere, d'oro. Poi il passaggio si apre come sempre, e intanto la canzone suona una volta da sola, dall'inizio alla fine: 32 note, una ogni 15 tick, 8 secondi. A ogni riga si scrivono le pergamene appese attorno. Puoi uscire anche prima che finisca. Il foglio resta lì, leggibile, finché non esci.

### Regole di tutti i boss, qui

- **Senza Voci** (Solista): la *Raschiatura* fa solo danno. Tutto il resto è uguale.
- **Mai più Voci di quelle nella fascia**: se sono già sbiadite, il tempo non si allunga. Tornano allo scadere, al cambio 2 e alla morte.
- **Mai solo a orecchio**: ogni mossa ha il rosa a terra; la melodia si vede dal varco che si illumina.
- **Nessuna sovrapposizione** fuori da *Due stesure*, che è fatta apposta. La *Raschiatura* aspetta sempre che l'attacco prima sia finito.
- **Zona dei colpi**: raggio 14, zona proposta larga quanto il foglio e alta fino a metà (circa `[34, 44]`). Lo si colpisce da sotto e dai lati.
- **Proiettili**: solo nella *Canzone*, al massimo 75. Oggi arriva a 72 con gli anelli della vecchia *Raschiatura*, che non c'entrano con lui e spariscono.
- **Battuta dell'Archivista** dopo la vittoria, ancora vera: «Ho raccolto un frammento. Sotto c’era ancora una canzone.»

### Spazi e tempi (provati con uno script sulla pianta)

Partenze a caso, solo passo, senza scatto. Lo script cerca la strada migliore e conosce già tutto: dice che cosa è possibile, non quanto è facile.

| Mossa | Si evita a piedi |
|---|---|
| *Riga*, *Macchie*, e le loro versioni II | sempre |
| *Pagina* / *Correzione* | 98% / 97%: chi è accanto alla prima colonna, lontano dal varco, deve scattare |
| *Raschiatura*, con qualunque attacco sotto | sempre |
| *Riga* con *Macchie* | sempre |
| *Pagina* con *Macchie* | 95% |
| *Pagina* con *Riga* (scartata) | 93–96% |
| *La canzone*, tutti e quattro i versi | sempre, con il primo varco annunciato 120 tick prima; con 60 tick il primo verso scendeva all'85% |

- **Leggere le quattro note** in 200 tick riesce nel 92–100% delle prove. Con 150 tick, dopo una *Pagina*, solo nel 64%. Nella prova le note erano a distanze fisse, non ancora negli spazi liberi: in gioco dovrebbe essere un po' più facile.
- Lo script usa celle di 6 px, da 25 a 60 prove per mossa: qualche punto in più o in meno è rumore. La difficoltà vera si misura in gioco.

### Pose e animazioni (Aseprite, Lua)

- **Lui** in celle 128×112, 3 forme (intero, raschiato, a veli). Sempre di fronte: è appeso.
- In tutte `idle` (8 f, i tre strati scorrono). Fase 1: `cast`/`act` di `pagina`, `riga`, `macchie`, e `asciuga`. Fase 2: gli stessi, più `raschia` e `letto` (6 f, le scritture si fermano). Fase 3: `cast`/`act_stesure`, `canta` (8 f), `ascolta` (6 f).
- `trans1` (12 f), `trans2` (16 f), `death` (20 f).
- **Pezzi**: raschietto in volo e spezzato, parola d'inchiostro (6), goccia e macchia (fresca, sbiadita, riaffiorata), nota azzurra, nota d'oro, Voce sbiadita.
- **Stanza**: fondale 480×270, strato della fascia raschiata, strato delle pergamene scritte.
- File nuovi `art/aseprite/palinsesto.lua` e `palinsesto_room.lua`.

### Numeri

- **Vita**: oggi 11000. Misurata col bot su 10 scontri, cade in **11–47 s, mediana 25**. Punto di partenza **30000**, poi si tara fra 70 e 100 s.
- **Danni**: quelli scritti sopra, moltiplicatore 1.
- Il bot non legge le note apposta: la misura dice la durata senza quell'aiuto.

### Cosa cambia nel codice

- **File nuovo** `sim/palinsesto.gd`: segni dell'ultimo attacco, fascia, note da leggere, coppie, versi.
- **Verbi** nuovi `leaf`, `line`, `blots`, `rewrite`, `twodrafts`, `song`. `pages`, `ring` e `rain` restano per gli altri.
- **L'attacco si calcola tutto all'inizio** e resta in memoria: riaffiorando è lo stesso, non uno simile.
- **Voci sbiadite**: come le Voci cucite del Rilegatore, ma una per una.
- **Vista** in `view/palinsesto_view.gd`; dati e testi in `bosses_gd.json`, stanza in `rooms_gd.json`. `boss_biblioteca` resta solo per l'Indice.
- **Golden**: strada A. Cambiano le partite che lo incontrano e il nome della sua stanza nelle mappe.
- **Test**: i segni sbiaditi non feriscono; riaffiora solo l'ultimo attacco, con gli stessi varchi e solo nella fascia; quattro note lo fermano 90 tick e tre no; le note non stanno mai sotto un segno; le Voci fuori dalla fascia restano accese e quelle sbiadite tornano in tutti i modi; *Pagina* e *Riga* mai insieme; i varchi della canzone seguono la melodia; dopo la morte niente ferisce.
- **Prestazioni**: fotogrammi misurati con 5 Voci, durante *Due stesure* e *La canzone*.

### La melodia

Quattro righe di otto note in La minore, la tonalità dell'inno del titolo. **L'inno nel progetto c'è solo come registrazione, senza le note scritte**: la melodia la compongo io, imparentata per tonalità e carattere, non copiata. Si giudica a orecchio quando è in gioco. Se hai le note dell'inno, uso quelle, purché il varco non salti troppo lontano.

### Testi

| Dove | Italiano | Inglese |
|---|---|---|
| Banner fase 3 | IL TESTO SOTTO | THE TEXT BENEATH |
| Codex | La pergamena costava cara, così la si raschiava per scriverci sopra. Il Silenzio l'ha raschiata mille volte. Qualcosa, là sotto, si è arrabbiato. | Parchment was dear, so it was scraped clean and written over. The Silence scraped this one a thousand times. Something underneath grew angry. |

### Che cosa è diverso dalla storia approvata

1. **Si può leggere**: le quattro note azzurre sono un'aggiunta. La storia diceva che vuole solo essere letto, ma niente nello scontro te lo faceva fare.
2. **La Raschiatura cancella anche le Voci**: la regola del livello è che il nemico ti toglie il coro, e nella storia lui non lo faceva.
3. **Il buco non è una bocca**: la storia lo chiamava così, ma la guida approvata dopo dice che in Biblioteca nessuno ce l'ha.
4. **L'oro non è un pericolo da solo**: la stesura dorata ferisce come l'altra, quindi anche lei ha il rosa a terra.
5. **Il raschietto si spezza** al cambio 2: la storia non diceva che fine facesse.

### Domande

1. **Leggere le quattro note lo ferma** per 90 tick. Va bene, o preferisci che gli tolga vita (il 3%, come il libro del Gran Bibliotecario) senza fermarlo?
2. **Alla morte la canzone suona intera**, 8 secondi, ed è la prima musica vera che si sente nella Biblioteca. Va bene, o preferisci che resti scritta sul foglio, in silenzio?

---

## 17. Scheda: l'Amanuense (approvata, in gioco)

Mini-boss della Biblioteca Muta: 2 fasi, scontro breve (35–50 s). Storia approvata in `storia-e-boss.md` §4, stile in `biblioteca-art.md`. Il Rilegatore chiude, il Palinsesto è chiuso. Lui è l'unico che ha disobbedito: **ha tenuto un canto a mente**.

### Come è venuto in gioco

- **Approvate** le due proposte delle domande in fondo: l'ultima nota la metti tu, e canta tutti e quattro i versi del Palinsesto.
- **Vita 13000**. Col bot, su 11 scontri: 18–51 s, **mediana 38**. Il bot non risponde al canto.
- **Il ciclo della fase 1 parte dalla *Copia***: *Copia*, *Tratto*, *Copia*, *Macchie*. Con l'ordine della scheda, negli scontri brevi la *Copia* non si vedeva quasi mai.
- **Se si macchia, gli altri disegni svaniscono**: durante la finestra puoi stargli addosso.
- **La porticina è a x 176–204**, non a 58–82: lì la coprivano le barre della vita e l'uscita non si vedeva.
- **L'addio dura circa 7 secondi**, a seconda di quanto è lontano dal banco. Ricompensa e uscite arrivano comunque subito.
- **Provata nel gioco la spinta** (60 volte per Strumento, con un giocatore che non schiva): si macchia sempre. Chi spinge viene preso nel 26% dei casi col Diapason, nell'85% con Arco e Metronomo, mai con le Campane. Chi si allontana non viene mai preso, e lui non si macchia mai da solo.
- **Fluidità** con 5 Voci: mediana 1,2–1,9 ms, 99% entro 2,3 ms.
- **Celle 80×72**, non 64×64: la penna usciva dal bordo.

### Concetto

Copiò migliaia di canti e li consegnò tutti al Silenzio. Di uno disse d'averlo perduto. È il copista della *Scheda mancante*: «L'ho imparata a memoria prima di consegnarla». Non vuole combattere. Fa l'unica cosa che sa fare: **guarda quello che fai e lo ricopia**. È la tua Voce, dalla parte sbagliata.

**Figura**: giovane e ingobbito, magro, saio color polvere con le maniche nere fino al gomito. Dita nere d'inchiostro, una penna d'oca più lunga del braccio, un calamaio alla cintura e un foglio su una tavoletta appesa al collo. Una sciarpa gli copre il viso fino al naso: non ha bocca in vista, come tutti qui. Quando canta **canticchia a labbra chiuse**, e si vede solo la sciarpa che si muove. Si distingue dal Copista, il nemico comune, perché ha un volto: due occhi stanchi, che guardano te e poi il foglio.

**Palette**: grigio polvere, inchiostro blu notte, avorio di penna e foglio. Niente viola: non porta silenzio. Rosa solo per ciò che ferisce. Azzurro solo per la nota che manca, che è a tuo favore. Oro solo nella fase 2.

### Le due regole dello scontro

**1. Quello che fai, lo ricopia.** In fase 1 ricopia i tuoi passi (*Tratto*) e i tuoi colpi (*Copia*). I colpi copiati compaiono **dove li hai dati, nello stesso ordine e con lo stesso ritmo**.
   - È il canone del gioco, rivolto contro di te: chi ricorda che cosa ha appena suonato sa dove non stare.
   - La *Copia* non insegue. Se te ne vai da dove hai colpito, non ti prende.

**2. Indietreggia sempre. Spingilo dentro il suo disegno.** L'inchiostro della *Copia* macchia anche lui. Se lo tocca, il foglio è rovinato, il resto svanisce e lui resta **macchiato**: fermo 80 tick. È la **finestra** della fase 1.
   - Se sei lontano, sa dove ha disegnato e ne esce da solo.
   - Se gli vai addosso (meno di 60 px) indietreggia da te senza guardare dove va. Girargli attorno e metterlo fra te e il disegno è il gioco della fase 1.

### Scenografia

Stanza dedicata `boss_amanuense`, la **cella del copista**. Pianta delle tre mosse: `boss-shots/amanuense/pianta.png`. Dall'alto: *Tratto*, *Copia*, *Canto a memoria*. Avorio lui, bianco tu, blu notte l'inchiostro, rosa ciò che ferisce o sta per ferire, azzurro la nota che manca; la freccia è la strada che gli fai fare.

| Pezzo | Dove | Che cosa fa |
|---|---|---|
| **Il banco** | (150, 104), raggio 14 | l'unico ostacolo: ferma chi cammina, lui compreso; le note ci passano sopra |
| **La finestra** | parete destra in alto | solo dipinta: getta a terra una lama di luce fredda, che nella fase 2 diventa dorata |
| **La porticina** | parete alta, x 176–204 | solo dipinta, non è un'uscita per te: da lì se ne va lui |
| **Fogli copiati** | pile lungo le pareti | solo dipinti: tutti bianchi |

La stanza ha la misura di tutte le altre. Sembra piccola perché è quasi vuota e la luce è una sola. Nessuna zona di silenzio.

### Fasi

| | Fase 1 — *La copia* | Fase 2 — *A memoria* |
|---|---|---|
| Vita | 100% → 40% | 40% → 0 |
| Forma | curvo sulla tavoletta, penna in mano, calamaio pieno | dritto per la prima volta, tavoletta posata, calamaio rovesciato |
| Movimento | indietreggia, 40 px/s | fermo mentre canta, poi indietreggia piano, 30 px/s |
| Pausa tra attacchi | 50 tick | 40 |
| Stanza | luce fredda, macchie a terra | luce dorata, le macchie si asciugano |

### Move set

**Fase 1 — La copia** (ciclo fisso: *Copia*, *Tratto*, *Copia*, *Macchie*)

1. **Tratto** (**nuovo**: `trace`, al posto della carica di oggi) — *posa*: intinge la penna e ti guarda i piedi. *Colpo*: per 150 tick una riga d'inchiostro larga 12 px **ricalca la strada che hai fatto**, 48 tick dietro di te. Resta fresca 60 tick, poi si asciuga e non fa più niente. Danno 14, una volta sola per *Tratto*.
   - *Telegrafo*: i tuoi passi si segnano di rosa appena li fai; diventano inchiostro 48 tick dopo.
   - Basta non fermarsi e non tornare sui propri passi.
2. **Copia** (**nuovo**: `copy`) — *posa*: alza gli occhi, la penna ferma sul foglio, e **ti osserva per 90 tick** senza muoversi. È il momento più facile per colpirlo. *Colpo*: due battute dopo (60 tick), i tuoi colpi tornano come disegni d'inchiostro, col loro ritmo. Al massimo cinque, almeno 15 tick fra uno e l'altro. Danno 14.
   - *Telegrafo*: finita l'osservazione, i disegni sono già tutti a terra in rosa, il primo più acceso. In ognuno c'è una piccola figura d'inchiostro: tu, com'eri.
   - La forma dipende dallo **Strumento**: Diapason un ventaglio di 38 px; Arco una riga di 160; Metronomo una riga di 120, una ogni 15 tick finché tieni il raggio; Campane un cerchio di 24 dove posi la campana o dove la fai suonare. Parate e scatti non si copiano.
   - Se mentre osserva non colpisci, il foglio resta bianco: nessun pericolo, ma nemmeno la finestra.
   - Copia solo te, mai le Voci. **Finestra — *macchiato***: 80 tick, solo se il disegno lo tocca. Vale per tutte e due le *Copie* del ciclo.
3. **Macchie** (`spill`, con le gocce del Palinsesto) — *posa*: scuote la penna. *Colpo*: 9 gocce larghe 26 px, una ogni 6 tick, la prima su di te. *Telegrafo*: l'ombra della goccia, 42 tick. Danno 14.

**Cambio — "A memoria"** (100 tick, invulnerabile). Intinge la penna: il calamaio è vuoto. Lo rovescia, esce una goccia sola. Si guarda le mani, poi la porta. Non viene nessuno. Posa la tavoletta sul banco, si raddrizza, e comincia a canticchiare. La luce della finestra diventa dorata. Banner nuovo **A MEMORIA**.

**Fase 2 — A memoria** (ciclo fisso: *Canto a memoria*, *Copia a memoria*)

4. **Canto a memoria** (**nuovo**: `hum`, dal `melisma` del Corale) — *posa*: chiude gli occhi. *Colpo*: quattro nastri di note luminose escono da lui, uno per lato, e **si piegano tutti insieme come la melodia**: nota alta da una parte, nota bassa dall'altra. Lenti, 70 px/s. Si sta fra un nastro e l'altro e si dondola con la canzone, anche vicino a lui. *Telegrafo*: 36 tick, quattro righe rosa dove partiranno. Danno 10.
   - **È la canzone del Palinsesto**: gli stessi quattro versi, uno per volta. Chi ha incontrato uno riconosce l'altro.
   - **Manca l'ultima nota.** Ne canta sette, poi si ferma: l'ottava non la ricorda. Una nota azzurra vuota gli compare sopra e un cerchio le si chiude attorno, in una battuta.
   - **Mettila tu**: se dai un colpo quando il cerchio si chiude (8 tick prima o dopo), ovunque tu sia, la nota suona e il verso è intero. **Finestra — *la ricorda***: 110 tick.
   - Conta solo il primo colpo da quando tace: chi colpisce a raffica sbaglia. Se sbagli o non rispondi, scuote la testa e la finestra è di 40 tick.
5. **Copia a memoria** (`copy`) — come la *Copia*, ma senza inchiostro: disegni di luce col bordo rosa, che **tornano due volte**, a 60 tick l'una dall'altra. Danno 14. La luce non macchia, quindi qui non c'è la finestra.

**Morte: non muore** (circa 7 s). Niente esplosione. L'ultimo colpo gli fa cadere la penna. La guarda, la raccoglie, e su un foglio scrive otto note: il verso intero, anche l'ultima. Lascia foglio e penna sul banco. Va alla porticina, si volta un momento, esce **canticchiando**. Dietro la porta la melodia si allontana e finisce. Il foglio resta sul banco, leggibile, finché non esci. La ricompensa e le uscite arrivano subito, come sempre.

### Regole di tutti i boss, qui

- **Senza Voci** (Solista): non cambia niente.
- **Mai solo a orecchio**: la melodia si vede dai nastri che si piegano, l'ultima nota dal cerchio che si chiude.
- **Non serve una mira**: per rispondere vale qualunque colpo, anche a vuoto e da lontano.
- **Nessuna sovrapposizione**: il *Tratto* si asciuga prima della *Copia*; durante il *Canto* a terra non c'è niente.
- **Mai chiuso in un angolo**: indietreggiando resta ad almeno 14 px dalle pareti; in fase 2 sta fra x 110 e 370 e y 80 e 200, così fra i nastri c'è sempre posto.
- **Zona dei colpi**: raggio 9, zona proposta circa `[5, 18]`: stretto e alto.
- **Proiettili**: solo nel *Canto*, al massimo circa 65. Oggi arriva a 33, con una spirale che non c'entra con lui e sparisce.

### Spazi e tempi (provati con uno script sulla pianta)

| Mossa | Che cosa succede |
|---|---|
| *Tratto* | prende sempre chi sta fermo e chi va avanti e indietro; 16% chi cammina a caso, 23% chi va dritto e rimbalza sulle pareti |
| *Copia*, se ti allontani | ti prende nello 0–5% dei casi; lui si macchia nello 0–5% |
| *Copia*, se cammini a caso | ti prende nello 0–19%; si macchia nel 7–13% |
| *Copia*, se lo spingi | si macchia nell'88% col Diapason, 99% con l'Arco, 86% col Metronomo, 50% con le Campane |
| *Canto a memoria* | si evita sempre a piedi; restando fermi si passa indenni nel 45% dei casi |

- **La regola 2 è cambiata con la prova.** Se indietreggiava soltanto, con Arco, Campane e Metronomo si macchiava quasi sempre da solo. Per questo da lontano esce dal disegno.
- **Spingerlo è rischioso**: chi ci prova viene preso nel 4% dei casi col Diapason, nel 33–42% con Metronomo e Arco, nel 65% con le Campane. Il giocatore simulato è goffo e non usa lo scatto: è un limite alto. Le Campane sono il caso da guardare per primo in gioco.
- 200 prove per caso nella *Copia*, 240 circa nel *Canto*. La difficoltà vera si misura in gioco.

### Pose e animazioni (Aseprite, Lua)

- **Lui** in celle 80×72, 2 forme (curvo, dritto). Di fronte e di schiena; di lato si specchia.
- Fase 1: `idle` (6 f), `passo` all'indietro (8 f), `cast`/`act` di `tratto`, `osserva` e `copia`, `macchie`, e `macchiato` (6 f, si pulisce le mani sul saio e peggiora).
- Fase 2: `idle`, `passo`, `canta` (8 f), `aspetta` (4 f, la nota che manca), `ricorda` (6 f), `scorda` (6 f), `copia`.
- `trans` (14 f), `addio` (20 f: raccoglie, scrive, cammina, si volta, esce).
- **Pezzi**: tu d'inchiostro nelle pose di ogni Strumento, ventaglio, riga e cerchio a pennellate, goccia, nota luminosa, nota vuota azzurra, foglio scritto, penna posata.
- **Stanza**: fondale 480×270, luce dorata, porticina aperta.
- File nuovi `art/aseprite/amanuense.lua` e `amanuense_room.lua`.

### Numeri

- **Vita**: oggi 2400. Misurata col bot su 10 scontri, cade in **5–16 s, mediana circa 10**. Punto di partenza **10000**, poi si tara fra 35 e 50 s.
- Il bot non lo spinge nel disegno e non risponde al canto: la misura dice la durata senza quegli aiuti.

### Cosa cambia nel codice

- **File nuovo** `sim/amanuense.gd`: osservazione, disegni, passi ricalcati, fuga, nota che manca.
- **Verbi** nuovi `trace`, `copy`, `spill`, `hum`. `melisma`, `spiral` e `charge` restano per gli altri.
- **I tuoi colpi sono già registrati** per le Voci (`sim/recorder.gd`): la *Copia* legge lo stesso segnale (`Player.started`), non serve un registratore nuovo.
- **La canzone** resta una tabella sola, quella del Palinsesto: cambiandola cambia in tutti e due.
- **Vista** in `view/amanuense_view.gd`; dati e testi in `bosses_gd.json`, stanza in `rooms_gd.json`.
- **Golden**: strada A. Cambiano le partite che lo incontrano e il nome della sua stanza nelle mappe.
- **Test**: ogni Strumento dà la sua forma, nel posto, nell'ordine e nel ritmo giusti; senza colpi il foglio resta bianco; mai più di cinque disegni; il disegno lo macchia una volta sola e la luce mai; da lontano ne esce, da vicino indietreggia; l'inchiostro asciutto non ferisce; i nastri seguono la melodia; la nota vale solo nel cerchio e solo col primo colpo; dopo l'addio niente ferisce.
- **Prestazioni**: fotogrammi misurati con 5 Voci, durante *Copia* e *Canto a memoria*.

### Testi

| Dove | Italiano | Inglese |
|---|---|---|
| Banner fase 2 | A MEMORIA | BY HEART |
| Codex | Copiò migliaia di canti e li consegnò tutti. Di uno disse d'averlo perduto. Lo canticchia ancora, quando crede d'essere solo. | He copied thousands of songs and handed them all in. One, he said, was lost. He still hums it when he thinks he is alone. |

### Che cosa è diverso dalla storia approvata

1. **Il Tratto ricalca i tuoi passi**: la storia diceva solo «scrive una linea che poi colpisce». Così tutta la fase 1 è una copia di te.
2. **La Copia prende più colpi**, non solo l'ultimo, e li mostra tutti prima di farli.
3. **Spingerlo nel suo disegno** è un'aggiunta: nella storia indietreggia soltanto.
4. **L'ultima nota che manca** è un'aggiunta. Il canto l'ha salvato lui, ma per finirlo serve qualcuno che gli risponda.
5. **Canticchia a labbra chiuse**, dietro la sciarpa: la guida approvata dopo dice che in Biblioteca nessuno ha la bocca.
6. **Lascia il verso scritto sul banco** prima di andarsene.

### Domande (risposta: sì alle proposte)

1. **L'ultima nota la metti tu**: un colpo a tempo e lui resta fermo quasi due secondi. Va bene, o preferisci che la finestra ci sia sempre uguale, senza la risposta?
2. **La stessa canzone del Palinsesto**: se in una run li incontri tutti e due la senti due volte. Va bene, o preferisci che lui ne canti solo il primo verso, e che il resto si scopra dal Palinsesto?

---

## 18. Scheda: l'Indice (approvata, in gioco)

Terzo boss grande della Biblioteca Muta, 3 fasi, 70–100 s. Storia approvata in `storia-e-boss.md` §4, stile in `biblioteca-art.md`. Il Gran Bibliotecario conserva, il Rilegatore chiude, il Palinsesto è cancellato, l'Amanuense disobbedisce. Lui è **quello che ha deciso**: l'elenco di ciò che può esistere.

### Come è venuto in gioco

- **Approvate** le due proposte delle domande in fondo: nell'elenco c'è il nome dell'eroe con cui giochi, e non lancia nessun proiettile.
- **Vita 26000**, non 32000. Col bot, su 9 scontri finiti: 45–179 s, **mediana 73**. I più lunghi sono con le Campane e una sola Voce.
- **In *Errata* si sposta anche lui**: legge l'elenco voce per voce, da A verso H o al contrario. Firma ogni riquadro standoci dentro e se ne va nel tick in cui si chiude. Se restava fermo in A, stargli accanto era sicuro per tutta la mossa. L'ultima X cade sulla voce dove finisce la lettura.
- **La Condanna parte 12 tick dopo l'ultima lettera**, senza la pausa del ciclo.
- **Dopo il danno di una X** l'invulnerabilità dura un po' più dei 45 tick: chi resta dentro perde vita circa ogni 52.
- **L'elenco è steso a terra**, dietro di lui nella fila bassa e davanti nella fila alta: sopra copriva bolli e mire, e nella fila alta finiva sotto le barre.
- **I titoli delle fasi** arrivano a gesto finito, per non coprire la mano.
- **Il nome**: contro il bot sparisce sempre (14 volte su 14 in 10 scontri), quindi la *Condanna* si è vista solo nei test e nelle foto. Va guardata giocando.
- **Fluidità** con 5 Voci: mediana 1,2–1,5 ms, 99% entro 2,4 ms.
- **Celle 96×96**, non 96×80, e i versi della mano in volo sono 16, non 8.

### Concetto

All'inizio era solo un elenco, utile a trovare i canti. Poi qualcuno aggiunse una colonna: «ammesso». E un'altra. Da allora un registro giudica, e teme una cosa sola: ciò che non è in elenco. Tu non ci sei. Per proibirti deve prima scrivere il tuo nome.

**Figura**: una mano di carta e inchiostro alta come un uomo, con l'indice teso, che esce da un mobiletto a cassetti. Il polso è un nastro di schede cucite: quando colpisce **si allunga come una fisarmonica** e poi rientra. Non ha volto, quindi nemmeno bocca. Si capisce che cosa pensa da come tiene il dito: teso, piegato, che picchietta, che trema.

**Palette**: rosso rubrica (`K.WINE`, toni bassi), avorio delle schede, legno scuro, ottone delle maniglie. Niente viola: non porta silenzio, porta divieti. Rosa solo per ciò che sta per ferire. Un riquadro chiuso è rosso vino con una X, e il bordo resta rosa finché ferisce.

### Le due regole dello scontro

**1. «Vedi anche».** Ogni colpo di *Dito* e di *Timbro* si ripete **due battute dopo dalla voce opposta**, specchiato rispetto al centro della sala.
   - È il canone del gioco in forma di rimando: A rimanda a H, B a G, C a F, D a E.
   - L'eco è una mano d'inchiostro, solo disegnata: non si può colpire. Il suo rosa è più tenue, e compare appena la mira della prima è ferma.
   - Non insegue: ripete il colpo già dato. Chi sa dov'è l'opposto sa dove non andare.

**2. Finché il tuo nome non è scritto, non può condannarti.** In fase 2 e 3 scrive il tuo nome nell'elenco, lettera per lettera. **Ogni colpo che gli dai ne cancella una.**
   - Se il nome sparisce, resta *senza voce*: fermo 110 tick. È la **finestra** migliore.
   - Se il nome è intero, arriva la *Condanna*.
   - Contano anche i colpi delle Voci.

**Limite**, dalla storia: proibisce luoghi, **mai i tuoi comandi**. I riquadri chiusi insieme sono al massimo 2 su 8, in tutte le fasi. In fase 3 altri sono già in avviso, ma non feriscono ancora.

### Scenografia

Stanza dedicata `boss_indice`, il **catalogo proibito**. Pianta delle tre fasi: `boss-shots/indice/pianta.png`. Rosso lui, blu notte la mano dell'eco, bianco tu, rosa ciò che ferisce o sta per farlo, vino con la X i riquadri chiusi, avorio le lettere già scritte.

| Pezzo | Dove | Che cosa fa |
|---|---|---|
| **Gli otto riquadri** | 4 per 2, di 112×116 px, filetti d'ottone nel pavimento | ognuno è una **voce**, con la sua lettera da A a H. Lui sta sempre al centro di uno |
| **La parete dei cassetti** | in alto, tutta la larghezza | solo dipinta. Un cassetto acceso sotto la lettera dice dove sta per comparire |
| **L'elenco** | una striscia di carta sopra di lui, 8 caselle | compare solo quando scrive il tuo nome |
| **Schede proibite** | pareti laterali, infilzate su punte | solo dipinte, con una X |

Nessun ostacolo a terra: i riquadri devono restare leggibili. Nessuna zona di silenzio. `boss_biblioteca` non serve più a nessuno.

### Fasi

| | Fase 1 — *Schedatura* | Fase 2 — *Proibito* | Fase 3 — *Errata corrige* |
|---|---|---|---|
| Vita | 100% → 65% | 65% → 30% | 30% → 0 |
| Forma | dito teso, schede in ordine, cassetti chiusi | pugno di penne rosse, schede che spuntano, X sul dorso | mezza mano cancellata, dita che tremano, cassetti aperti |
| Movimento | solo per rimandi | solo per rimandi | solo per rimandi, più spesso |
| Pausa tra attacchi | 56 tick | 44 | 34 |
| Pavimento | riquadri vuoti | due X alla volta | X che girano a coppie |

### Move set

**Fase 1 — Schedatura** (ciclo fisso: *Dito*, *Timbro*, *Rimando*)

1. **Dito** (**nuovo**: `point`, al posto della carica di oggi) — *posa*: si piega all'indietro e ti punta. *Colpo*: la mano parte lungo una riga larga 24 px e lunga 240, a 360 px/s, poi rientra. Due volte, a 66 tick. Danno 16, eco 12.
   - *Telegrafo*: la riga rosa ti segue per 25 tick, poi **si ferma mezza battuta prima** del colpo (15 tick). È la battuta dell'Archivista: «Quando ti indica, sei già in ritardo di mezzo battito».
   - **Finestra — *incastrato***: 60 tick dopo il secondo colpo, l'unghia resta piantata nel legno. L'ultima eco arriva qui: si attacca, ma guardandosi le spalle.
2. **Timbro** (**nuovo**: `stamp`) — *posa*: chiude il pugno. *Colpo*: tre timbri larghi 44 px dove eri 20 tick prima, uno ogni 24 tick. *Telegrafo*: il cerchio col bollo, 40 tick. Danno 14, eco 10.
3. **Rimando** (`teleport`, ripensato) — *posa*: il dito si chiude in un cassetto. *Colpo*: tre schede a terra, numerate, la prima dove sei tu. Salta dall'una all'altra ogni 42 tick e a ogni arrivo batte un cerchio di 40 px. *Telegrafo*: le tre schede si vedono tutte da subito, 50 tick per la prima. Danno 14.
   - Niente eco e niente finte: si sa sempre dove arriva. Resta nell'ultima.

**Cambio 1 — "Proibito"** (120 tick, invulnerabile). Sfoglia l'elenco in cerca del tuo nome, una scheda, dieci, tutte. Non c'è. Il dito batte sul legno tre volte, si intinge nel rosso e traccia la prima X. I filetti del pavimento si accendono. Banner **PROIBITO** (c'è già).

**Fase 2 — Proibito** (ciclo fisso: *Proibito*, *Dito II*, *All'elenco*, *Rimando*, *Timbro II*)

4. **Proibito** (**nuovo**: `forbid`, al posto del `lock` della storia) — *posa*: alza la mano e traccia due linee nell'aria. *Colpo*: una X chiude **due riquadri**, il tuo e un altro, per circa 6 secondi. Chi ci sta dentro perde 12, e di nuovo ogni 45 tick. *Telegrafo*: 84 tick, i riquadri si bordano di rosa.
   - Non fa da muro: si può attraversare pagando, o con uno scatto.
   - Mai due riquadri vicini, mai quello in cui sta lui, e quelli liberi sono sempre collegati.
   - **Una Voce su una voce proibita tace**: chi la porta fuori la risente subito.
5. **Dito II** — tre colpi, uno ogni 56 tick, mentre le X sono ancora a terra.
6. **All'elenco** (**nuovo**: `enlist`) — *posa*: resta fermo e scrive. *Colpo*: il nome parte con 3 caselle piene su 8, poi una ogni 36 tick. Ogni tuo colpo ne cancella una, al massimo una ogni 15 tick. Intanto cade un timbro ogni 48 tick, con la sua eco. Dura al massimo 270 tick.
   - **Nome cancellato**: *senza voce*, 110 tick. **Né intero né cancellato**: si stanca, 40 tick. **Nome intero**: *Condanna*.
   - **Condanna**: tre *Dita* in fila, una ogni 44 tick, con 30 tick di mira. Danno 18, eco 12. Poi il nome si cancella da solo.
   - Le caselle sono sempre 8, anche se il nome dell'eroe è più corto o più lungo: le lettere si dividono fra loro.
7. **Timbro II** — cinque timbri.

**Cambio 2 — "Errata corrige"** (150 tick, invulnerabile). Riapre l'elenco e questa volta cerca **il suo** nome. Scorre fino alla I. Non c'è nemmeno lui. Il dito trema, traccia una X nel vuoto e se la ritrova addosso: metà della mano si cancella. Banner nuovo **ERRATA CORRIGE**.

**Fase 3 — Errata corrige** (ciclo fisso: *Errata*, *Vedi anche*, *All'elenco*)

8. **Errata** (**nuovo**: `errata`) — *posa*: scrive e cancella insieme. *Colpo*: i riquadri si chiudono **a coppie opposte**, una coppia ogni 60 tick, per 45 tick: A-H, B-G, C-F, D-E, e poi indietro fino ad A-H. *Telegrafo*: 84 tick per ogni coppia. Danno 12.
   - È sempre lo stesso ordine, come si legge una pagina: si impara.
   - Fra una coppia e l'altra ci sono 15 tick in cui è tutto libero.
   - Comincia spostandosi in A o in H. **L'ultima X cade su di lui**: quel riquadro non si chiude, si cancella un pezzo di mano. **Finestra — *si contraddice***: 90 tick.
9. **Vedi anche** (**nuovo**: `seealso`) — *posa*: chiude e riapre la mano. *Colpo*: *Rimando* e *Dito* in catena: salta, punta, colpisce, quattro volte, una ogni 78 tick. Ogni *Dito* ha la sua eco. *Telegrafo*: 34 tick per il salto, 34 per il dito. Danni 14, 16 e 12. **Finestra — *incastrato***: 60 tick.
10. **All'elenco** — come prima, ma scrive con la mano rotta: una lettera ogni 40 tick.

**Morte** (180 tick). Niente esplosione. Il dito cerca ancora qualcuno da indicare: te, il muro, il soffitto. Poi si gira, piano, e punta sé stesso. Traccia una X, piccola, precisa, e si cancella dalla punta al polso. Le schede cadono, le X sul pavimento sbiadiscono, i cassetti della parete si aprono uno dopo l'altro: **vuoti**. Resta il mobiletto aperto. Ricompensa e uscite arrivano come sempre. L'Archivista lo dice già: «Ora l'elenco è vuoto. Possiamo ricominciare a scrivere».

### Regole di tutti i boss, qui

- **Senza Voci** (Solista): la X ferisce soltanto te; il nome si cancella coi tuoi colpi.
- **Mai solo a orecchio**: l'eco ha il suo rosa, le coppie si bordano prima, le lettere si vedono.
- **Nessuna sovrapposizione**, tranne tre volute: le X di *Proibito* durano per *Dito II* e per l'inizio di *All'elenco*; i timbri accompagnano la scrittura; l'eco cade nella finestra. *Errata* è sempre sola.
- **Mai addosso**: il *Rimando* compare dove sei solo dopo 50 tick di avviso.
- **Le X svaniscono** al cambio di fase, durante la *Condanna* e alla morte.
- **Zona dei colpi**: raggio 14, zona proposta circa `[13, 34]`: mobiletto e mano. La mano allungata non si colpisce.
- **Proiettili**: nessuno. Oggi arriva a 43 con ventagli e anelli, che non c'entrano con lui e spariscono. È l'unico boss grande della Biblioteca senza proiettili: qui il pericolo è il pavimento.

### Spazi e tempi (provati con uno script sulla pianta)

Il giocatore simulato cammina soltanto, senza scatto. Vede il rosa con 12 tick di ritardo e pianifica la strada. «Illeso» vuol dire nessun colpo in tutta la mossa.

| Mossa | Chi guarda | Chi cammina a caso | Chi sta fermo |
|---|---|---|---|
| *Dito* / *Dito II* | 100% / 97% | 57% / 40% | 21% / 19% |
| *Timbro* / *Timbro II* | 100% / 97% | 50% / 37% | 0% |
| *Rimando* | 100% | 64% | 46% |
| *Proibito* con *Dito II* | 97% | 7% | 1% |
| *All'elenco*, con X e timbri | 90% | 5% | 0% |
| *Condanna* | 97% | 38% | 20% |
| *Errata* | 97% | 0% | 4% |
| *Vedi anche* | 97% | 28% | 0% |

- **Tre cose sono cambiate con la prova.** In *Errata* i riquadri si chiudono per 45 tick su 60, non per tutti e 60: altrimenti chi passava nel riquadro appena liberato veniva preso sul confine. L'avviso è di 84 tick, non 45 o 60: da un angolo non si faceva in tempo a uscire. In *Errata* non ci sono timbri: con quelli gli illesi scendevano all'85%.
- **Il nome**: nel gioco di oggi un boss prende da 7 a 15 colpi utili ogni 240 tick, mediana 11, con tutti gli Strumenti. Al ritmo di 11 il nome si cancella quasi sempre; a 8 circa sei volte su dieci; a 2 si completa due volte su tre. Chi schiva soltanto va incontro alla *Condanna*.
- **Il caso da guardare per primo in gioco è *All'elenco***: bisogna stargli vicino mentre cadono i timbri. Quei colpi sono misurati contro un boss che non lo faceva, quindi in gioco saranno meno.
- 40 o 60 prove per chi guarda, 300 per gli altri: qualche punto in più o in meno è rumore.

### Pose e animazioni (Aseprite, Lua)

- **Lui** in celle 96×80, 3 forme (intera, rossa, mezza cancellata). Tre versi per puntare: di lato, in alto, in basso; di lato si specchia.
- In tutte `idle` (8 f, il dito picchietta), `esce`/`entra` dal cassetto (6 f), `cast`/`act_dito`, `cast`/`act_timbro`, `incastrato` (6 f). Fase 2 e 3: `traccia` (8 f, la X), `scrive` (8 f), `senza_voce` (6 f), `condanna`. Fase 3: `errata` (8 f), `si_contraddice` (6 f).
- `trans1` (14 f), `trans2` (16 f), `death` (20 f).
- **Pezzi**: braccio di schede (un anello ripetuto lungo la riga), pugno e dito in volo in 8 direzioni, mano dell'eco, bollo, scheda numerata, X di un riquadro in 6 passi, striscia dell'elenco con lettere dal carattere del gioco.
- **Stanza**: fondale 480×270, filetti accesi, cassetti aperti e vuoti.
- File nuovi `art/aseprite/indice.lua` e `indice_room.lua`.

### Numeri

- **Vita**: oggi 10000. Misurata col bot su 11 scontri, cade in **14–63 s, mediana 26**. Punto di partenza **32000**, poi si tara fra 70 e 100 s.
- **Danni**: quelli scritti sopra, moltiplicatore 1. Oggi il *Dito* fa circa 18.

### Cosa cambia nel codice

- **File nuovo** `sim/indice.gd`: voce in cui sta, echi in attesa, riquadri chiusi, lettere scritte.
- **Verbi** nuovi `point`, `stamp`, `refer` (il *Rimando*), `forbid`, `enlist`, `errata`, `seealso`. `charge`, `fan` e `teleport` restano per gli altri.
- **Echi**: una coda sola, uguale per *Dito* e *Timbro*, sempre 60 tick dopo.
- **Voci mute**: come le Voci sbiadite del Palinsesto, ma secondo il posto e non a tempo.
- **Vista** in `view/indice_view.gd`; dati e testi in `bosses_gd.json`, stanza in `rooms_gd.json`.
- **Golden**: strada A. Cambiano le partite che lo incontrano e il nome della sua stanza nelle mappe.
- **Test**: l'eco è specchiata e arriva 60 tick dopo; la mira si ferma 15 tick prima; i riquadri chiusi non sono mai vicini, mai il suo, e i liberi sono collegati; mai più di due chiusi insieme; l'ordine delle coppie è fisso; una lettera ogni 36 tick e mai due cancellate in 15; i tre esiti del nome; le Voci tacciono solo dentro le X e tornano in tutti i modi; dopo la morte niente ferisce.
- **Prestazioni**: fotogrammi misurati con 5 Voci, durante *All'elenco*, *Errata* e *Vedi anche*.

### Testi

| Dove | Italiano | Inglese |
|---|---|---|
| Banner fase 3 | ERRATA CORRIGE | ERRATA |
| Codex | All'inizio era solo un elenco, utile a trovare i canti. Poi qualcuno aggiunse una colonna: «ammesso». E un'altra. | At first it was only a list, handy for finding songs. Then someone added a column: “allowed”. And another. |

### Che cosa è diverso dalla storia approvata

1. **Non carica più: si allunga la mano.** La storia dice insieme che «si sposta solo per rimandi» e che carica. Così valgono tutt'e due, e non somiglia al Rilegatore, che carica davvero.
2. **L'eco vale per ogni colpo della mano**, non solo per i rimandi, ed è sempre dalla voce opposta. La storia diceva «da un'altra voce»: con una regola fissa si impara.
3. **Il Rimando non ha più finte**: i tre punti sono tre tappe, tutte annunciate.
4. **Una Voce su un riquadro proibito tace**: è la regola del livello, il nemico ti toglie il coro.
5. **Nemmeno lui è in elenco**: è il motivo del cambio 2 e della sua fine. Nella storia si cancella senza un perché.

### Domande

1. **Il nome scritto è quello dell'eroe con cui giochi** (CORIFEA, ORGANISTA…). Va bene, o preferisci segni illeggibili uguali per tutti?
2. **Nessun proiettile**: il pericolo è tutto sul pavimento. Va bene, o vuoi che nella *Condanna* voli anche una raffica di schede?

---

## 19. Scheda: il Campanone (approvata, in gioco)

Primo boss grande del Campanile Rovesciato, 3 fasi, 70–100 s. Storia approvata in `storia-e-boss.md` §5, stile in `campanile-art.md`. È il boss del rintocco: tutto quello che il livello ti ha insegnato sugli anelli e sulle buche, qui serve per vincere.

### Come è venuto in gioco

- **Approvate** le due proposte delle domande in fondo: il battaglio rimandato la stordisce e basta, e le due battute di silenzio totale restano qui.
- **Vita 52030** in gioco (94600 nei dati), non 40000. Col bot, su 10 scontri tutti vinti: 30–235 s, **mediana 70**. Le durate sono molto sparse: corte col Metronomo, lunghe con una Voce o nessuna.
- **I cambi durano di più**: 180 tick il primo e 200 il secondo, non 150 e 170, per far vedere la salita e il silenzio.
- **La rotolata finisce dentro la stanza**, non contro il muro: da lì gli anelli seguenti arrivano dappertutto.
- **Se è muta, gli attacchi che suonano aspettano** che il battaglio torni.
- **In fase 3 il battaglio resta a terra 150 tick**, non 240.
- **Gli anelli di fusione si incrinano seguendo la vita**, uno alla volta, anche in mezzo a una fase.
- **La musica tace per tutta la fase 3**, non solo nelle due battute.
- **Il battaglio è un pezzo di ferro**: colpirlo non dà Fiato e non fa Accordi. Con la Partitura *Fermata* il Fiato si ricaricava subito, e in uno scontro del bot il boss è rimasto fermo fino alla morte. I colpi sul battaglio contano anche durante la *Fermata*.
- **Il bot** ora rimanda il battaglio e a volte la fa incastrare: la durata misurata comprende questi aiuti.
- **Fluidità** con 5 Voci: mediana 2,6–2,7 ms, 99% entro 5,3 ms, massimo 6,4.

### Concetto

Radunava la città. Quando salì l'acqua suonò per chiedere aiuto, e nessuno venne. Continua, sempre più forte, perché forse non l'hanno sentita. Non ce l'ha con te: sei solo la prima persona che si è avvicinata.

**Figura**: una campana immensa con la bocca verso l'alto, su un giogo di travi. Il battaglio le esce dalla bocca come una lingua. Sul bronzo ci sono **sette anelli di fusione**, uno per ogni giorno in cui la Campanara l'ha fusa: si incrinano uno alla volta mentre perde vita. Come le campane delle stanze, quando finisce si raddrizza.

**Palette**: bronzo scuro del livello, con una striscia di luce netta; travi scure, ferro, verderame. La crepa lascia uscire luce fredda, la stessa delle buche. Rosa solo per ciò che ferisce, azzurro solo per i rintocchi che sono tuoi.

### Le due regole dello scontro

**1. Ogni rintocco torna.** L'anello si apre fino ai muri. Due battute dopo la partenza **ritorna**: dai muri si richiude sulla campana, più sottile e con metà danno. È il canone del gioco, ed è un'eco vera.
   - Si attraversano tutti e due con lo scatto. Il ritorno arriva da dietro: chi scappa verso il muro se lo trova davanti.
   - In fase 1 gli anelli sono interi. Dalla fase 2 la campana è **crepata**, e gli anelli hanno un'apertura larga circa 50 gradi dalla parte della crepa: di lì si passa camminando.
   - In fase 3 il primo suono sparisce, e resta solo il ritorno.

**2. Una campana suona solo se è libera.** Senza battaglio, o incastrata, è muta. Glielo puoi fare tu:
   - **Fasi 1 e 3, il battaglio**: quando lo lascia cadere, resta piantato a terra per 240 tick. **Quattro colpi**, anche delle Voci, e le torna in bocca di schianto. Parte un rintocco **azzurro**, tuo, e lei resta stordita 100 tick. Un colpo conta al massimo ogni 15 tick.
   - **Fase 2, le buche**: se mentre rotola passa sopra una buca aperta, il bordo ci si incastra: ferma 100 tick. Succede una volta per ciclo.
   - Se non fai niente non ti punisce: il battaglio risale da solo e lo scontro continua.

### Scenografia

Stanza dedicata `boss_campanone`, la **cella grande**. Pianta delle tre fasi: `boss-shots/campanone/pianta.png`. Bronzo lei e i suoi anelli, tratteggio il ritorno, grigio il ritorno muto, rosa ciò che ferisce, celeste le buche, bianco tu.

| Pezzo | Dove | Che cosa fa |
|---|---|---|
| **Il giogo** | sulla parete alta, al centro | la tiene in fase 1, si spezza al cambio 1, la riprende alla morte |
| **Quattro buche** | (112, 92), (368, 92), (112, 200), (368, 200), raggio 22 | si aprono al cambio 1, una per battuta, sempre negli stessi punti |
| **Corde** | salgono nel buio, ai lati | solo dipinte. Si tendono prima di ogni rintocco |
| **Assi del pavimento** | in lungo | la polvere ci corre sopra quando passa un anello |

Nessun pilastro: gli anelli devono vedersi interi. Le due campane da stanza di oggi spariscono, perché confonderebbero i suoi rintocchi coi loro. Il centro resta libero dalle buche: lì si apre il passaggio.

### Fasi

| | Fase 1 — *A martello* | Fase 2 — *Il campanile cede* | Fase 3 — *L'ultimo rintocco* |
|---|---|---|---|
| Vita | 100% → 65% | 65% → 30% | 30% → 0 |
| Forma | appesa al giogo, due anelli di fusione incrinati | a terra sul bordo, crepa aperta, cinque anelli incrinati | piantata a bocca in su, crepa fino in cima |
| Movimento | **dondola** (nuovo: `pendulum`), 62 px di corda, quattro battute andata e ritorno | ferma fra un attacco e l'altro, oscilla sul bordo; si sposta solo rotolando | ferma in (240, 122) |
| Pausa tra attacchi | 56 tick | 44 | 34 |
| Stanza | pavimento intero, lanterna calda | quattro buche, luce fredda dal basso | tace la musica, la polvere va verso di lei |

Il dondolio normale non ferisce: chi è vicino viene spostato.

### Move set

**Fase 1 — A martello** (ciclo fisso: *Rintocco*, *Battaglio*, *Dondolo*)

1. **Rintocco** (**nuovo**: `peal`, da `toll`) — *posa*: si ferma di traverso, il battaglio va indietro, le corde si tendono. *Colpo*: due anelli interi a 100 px/s, uno ogni 90 tick, ognuno col suo ritorno 60 tick dopo. *Telegrafo*: un cerchio sottile le si stringe attorno, 44 tick. Danno 18, ritorno 9.
2. **Battaglio** (**nuovo**: `clapper`, al posto del balzo di oggi) — *posa*: si china verso di te e apre la bocca. *Colpo*: il battaglio cade dove eri tu, cerchio di raggio 30, e resta piantato. *Telegrafo*: il cerchio con l'ombra che cresce, 50 tick. Danno 24.
3. **Dondolo** (**nuovo**: `swoop`) — *posa*: si tira tutta da un lato, il giogo scricchiola. *Colpo*: la corda si allunga a 128 px e spazza un arco largo 44 px, tre passate da 60 tick. *Telegrafo*: tutto l'arco si tinge di rosa, 50 tick. Danno 20.
   - Si sta sotto l'arco, o nello spazio fra l'arco e il giogo.
   - Arriva mentre il battaglio è a terra: si sceglie se andare a colpirlo o stare al sicuro.

**Cambio 1 — "Il campanile cede"** (150 tick, invulnerabile). Dondola quattro volte, sempre più in alto, una per battuta. Il giogo si spezza e per un attimo **sale**, come ogni cosa qui: di lei resta l'ombra che rimpicciolisce. Poi si ricorda quanto pesa, e cade al centro. Il bronzo si crepa e le quattro buche si aprono una dopo l'altra. Banner della fase 2 (c'è già).

**Fase 2 — Il campanile cede** (ciclo fisso: *Rotolata*, *Rintocco crepato*, *Rotolata*, *Sette giorni*)

4. **Rotolata** (**nuovo**: `tumble`) — *posa*: si inclina e gira sul posto come una trottola. *Colpo*: corre su una curva che passa da te e finisce al muro, larga 34 px, a 200 px/s. Due volte di fila. *Telegrafo*: la curva rosa ti segue per 40 tick, poi si ferma 20 tick prima di partire. Danno 20.
   - **Finestra — *incastrata***: se il suo centro passa a meno di 12 px dal centro di una buca, 100 tick ferma. Per attirarla ci si mette con la buca alle spalle.
5. **Rintocco crepato** — tre anelli aperti, uno ogni 75 tick, ognuno col suo ritorno. A ogni anello l'apertura gira di 40 gradi, sempre nello stesso verso. *Telegrafo*: 40 tick, e la luce della crepa mostra da che parte sarà l'apertura. Danno 16, ritorno 8.
6. **Sette giorni** (**nuovo**: `sevendays`) — *posa*: si pianta e un anello di fusione si accende. *Colpo*: sette rintocchi, uno ogni 45 tick, con l'apertura che gira di 35 gradi ogni volta. A ogni rintocco si accende l'anello dopo: si contano. Torna solo il settimo. *Telegrafo*: 50 tick. Danno 16, ritorno 8.
   - **Finestra — *il settimo giorno***: 110 tick, conficcata nel pavimento.

**Cambio 2 — "L'ultimo rintocco"** (170 tick, invulnerabile). La crepa sale, un anello di fusione alla volta, fino in cima. Si raccoglie per il rintocco più forte di tutti. Il battaglio batte, il bronzo trema, e **non si sente niente**: tacciono anche la musica e i passi, per due battute. Poi dai muri arriva la polvere. Banner nuovo **L'ULTIMO RINTOCCO**.

**Fase 3 — L'ultimo rintocco** (ciclo fisso: *Rintocco muto*, *Battaglio*, *Chiamata e risposta*)

7. **Rintocco muto** (**nuovo**: `unheard`) — *posa*: il battaglio batte a vuoto. *Colpo*: quattro anelli di polvere partono dai muri e **si chiudono** su di lei, uno ogni 60 tick, con l'apertura che gira. *Telegrafo*: la polvere si alza lungo le pareti, 44 tick, con un vuoto dove sarà l'apertura. Danno 16.
   - Si sente il soffio della polvere, non la campana.
8. **Battaglio** — come in fase 1. Qui il rintocco azzurro è l'unico suono di campana di tutta la fase: glielo ridai tu.
9. **Chiamata e risposta** (**nuovo**: `counterpeal`) — *posa*: trema tutta. *Colpo*: tre coppie, una ogni 90 tick. Un anello si apre da lei mentre uno si chiude dai muri. *Telegrafo*: i due insieme, 44 tick. Danno 16.
   - Dove si incrociano, un solo scatto li passa tutti e due.
   - **Finestra — *in ascolto***: 90 tick. Si inclina verso il muro, come chi aspetta una risposta.

**Morte** (190 tick). Niente esplosione. Le corde scendono, la prendono e la riportano al giogo. Il peso torna per un momento: la polvere scende, i pezzi di pavimento ricadono al loro posto e le buche si chiudono. Lei si gira con la bocca in giù e suona **una volta, giusta**: un anello azzurro lento che non ferisce nessuno. Stavolta è arrivato qualcuno. Il battaglio si stacca e resta a terra: è quello che la Campanara dirà di avere conservato.

### Regole di tutti i boss, qui

- **Senza Voci** (Solista): il battaglio si rimanda coi tuoi colpi soltanto. Quattro bastano per tutti gli Strumenti.
- **Mai solo a orecchio**: ogni rintocco ha posa, cerchio e corde tese; anche il ritorno si vede partire dal muro.
- **Nessuna sovrapposizione**, tranne due volute: il battaglio a terra durante il *Dondolo*, e i ritorni che incrociano gli anelli seguenti.
- **Consiglio della Campanara** ancora vero: «Quando il pavimento cede, non correre: scatta sopra le buche».
- **Al cambio di fase e alla morte** spariscono anelli, ritorni e battaglio a terra.
- **Zona dei colpi**: raggio 15, zona proposta circa `[12, 28]`: il bronzo, senza battaglio né giogo.
- **Proiettili**: nessuno. Oggi arriva a 44, con anelli di colpi uguali a quelli di tanti altri boss. Qui il pericolo sono le onde.

### Spazi e tempi (provati con uno script sulla pianta)

Lo script vede il pericolo con 12 tick di ritardo e poi cerca se **esiste** una strada senza colpi, a piedi o usando anche lo scatto. Dice che la mossa si può schivare, non quanto è difficile: quello si misura in gioco.

| Mossa | Con lo scatto | Solo a piedi | Colpi, camminando a caso |
|---|---|---|---|
| *Rintocco* | 100% | 5% | 3,1 |
| *Battaglio* | 100% | 100% | 0,3 |
| *Dondolo* | 100% | 100% | 0,5 |
| *Rotolata* | 100% | 100% | 0,5 |
| *Rintocco crepato* | 100% | 65% | 3,9 |
| *Sette giorni* | 100% | 65% | 5,0 |
| *Rintocco muto* | 100% | 100% | 3,1 |
| *Chiamata e risposta* | 100% | 65% | 3,7 |

- **Il *Rintocco* chiede lo scatto**: è la regola del livello, e chi arriva qui l'ha già imparata. Lo scatto torna ogni 47 tick, per questo gli anelli interi sono distanti 90.
- **L'apertura della crepa** c'è per questo: con tanti anelli interi a 45 tick lo scatto non basterebbe.
- **La buca**: chi ci prova la attira nel 78% dei casi, chi si muove a caso nel 20%. Con un avviso di 44 tick chi ci prova scendeva al 49%: per questo sono 60.
- 20 partenze a caso per le prime due colonne, 160 per l'ultima, 500 per la buca.

### Pose e animazioni (Aseprite, Lua)

- **Lei** in celle 112×128, 3 forme (appesa, sul bordo, piantata), con gli anelli di fusione su uno strato a parte per incrinarli e accenderli.
- Fase 1: `idle` che dondola (13 inclinazioni), `rintocco` (8 f), `battaglio` (6 f), `dondolo`. Fase 2: `idle` sul bordo (8 f), `rotola` (12 f), `rintocco`, `giorni` (7 passi), `incastrata` (6 f), `conficcata` (6 f). Fase 3: `idle` (8 f), `muto` (8 f), `trema` (6 f), `ascolto` (6 f). In 1 e 3 `stordita` (6 f).
- `trans1` (18 f), `trans2` (16 f), `death` (20 f).
- **Pezzi**: battaglio in volo, piantato e che risale; giogo intero, spezzato e con le corde.
- **Anelli**: li disegna `view/tolls.gd`, che impara tre cose: l'apertura, l'anello che si chiude, la polvere al posto del bronzo.
- **Stanza**: fondale 480×270, più lo strato col giogo rotto.
- File nuovi `art/aseprite/campanone.lua` e `campanone_room.lua`.

### Numeri

- **Vita**: oggi 9900 in gioco (18000 nei dati). Misurata col bot su 12 scontri, cade in **6–33 s, mediana 16**: è il più breve fra i boss grandi misurati finora. Punto di partenza **40000** in gioco (circa 73000 nei dati), poi si tara fra 70 e 100 s.
- **Danni**: quelli scritti sopra, moltiplicatore 1.
- Il bot non colpisce il battaglio e non attira nelle buche: la misura dice la durata senza questi due aiuti.

### Cosa cambia nel codice

- **File nuovo** `sim/campanone.gd`: dondolio, ritorni in attesa, battaglio a terra, curva, buca in cui si incastra.
- **Verbi** nuovi `peal`, `clapper`, `swoop`, `tumble`, `sevendays`, `unheard`, `counterpeal`; movimento nuovo `pendulum`. `toll` e `leap` restano per gli altri.
- **Rintocchi** (`w.tolls`): campi facoltativi per apertura e verso. Chi non li ha si comporta come oggi.
- **Buche** in punti fissi, che si chiudono alla sua morte. `crumble` resta per gli altri.
- **Il bot** impara a riconoscere l'anello che si chiude e l'apertura, altrimenti la durata misurata è falsa.
- **Vista** in `view/campanone_view.gd`; dati e testi in `bosses_gd.json`, stanza in `rooms_gd.json`. `boss_campanile` resta per gli altri boss del livello.
- **Golden**: strada A. Cambiano le partite che lo incontrano e il nome della sua stanza nelle mappe.
- **Test**: ogni anello torna 60 tick dopo; nell'apertura non si è feriti e fuori sì; un anello ferisce una volta sola; quattro colpi rimandano il battaglio, mai due in 15 tick; l'anello azzurro non ti ferisce; si incastra una volta per ciclo e solo su buche aperte; il settimo è l'unico che torna; la curva si ferma 20 tick prima; dopo cambi e morte non resta niente che ferisce; le buche si chiudono.
- **Prestazioni**: fotogrammi misurati con 5 Voci, durante *Sette giorni* e *Chiamata e risposta*.

### Testi

| Dove | Italiano | Inglese |
|---|---|---|
| Banner fase 3 | L'ULTIMO RINTOCCO | THE LAST TOLL |

Le battute della Campanara e la voce del codex restano come sono: «L'ultimo non l'ha sentito nessuno» ora si vede succedere.

### Che cosa è diverso dalla storia approvata

1. **Il ritorno si chiude già dalla fase 1.** La storia teneva l'anello che si chiude per la fase 3. Così l'ultima fase non è una regola nuova: è quella di prima, a cui hanno tolto il suono.
2. **Il battaglio si può rimandare indietro**, e la campana incastrata nella buca tace: è la regola generale, la meccanica del livello serve a entrambi.
3. **La crepa apre gli anelli**: senza, *Sette giorni* non si potrebbe attraversare.
4. **Prima di cadere sale per un attimo**: è la firma del livello.
5. **Buche in quattro punti fissi**, non a caso: servono per attirarla, quindi si devono imparare.

### Domande

1. **Il battaglio rimandato la stordisce** per 100 tick e basta. Va bene, o vuoi che le tolga anche un po' di vita, come il libro del Gran Bibliotecario (3%)?
2. **Due battute di silenzio totale** al cambio 2, musica compresa: è l'unico momento del gioco in cui tace tutto. Va bene, o preferisci tenerlo per il livello del Silenzio?

---

## 20. Scheda: il Contrappeso (approvata, in gioco)

Mini-boss del Campanile Rovesciato: 2 fasi, scontro breve (35–50 s). Storia approvata in `storia-e-boss.md` §5, stile in `campanile-art.md`. Il Campanone è la voce, lui è il **peso** che la teneva su.

### Concetto

Per un secolo ha tenuto in equilibrio una campana senza mai vederla: lui scendeva, lei saliva. Poi qualcuno ha tagliato la corda. Da allora fa ancora quello che sa fare, ma dall'altra parte non c'è più nessuno. Quando entri tu, per la prima volta **qualcosa si muove dall'altra parte**. Non ti odia: ti sta pesando.

**Figura**: blocco di pietra squadrato, tenuto da due fasce di ferro, largo e basso. Niente faccia: solo un anello di ferro in cima, da cui pende il moncone della corda. Le braccia sono due catene che finiscono in un gancio. Sulla pietra ci sono cent'anni di tacche, una per anno. Cammina sollevandosi appena, come se qualcuno lo tirasse dall'alto.

**Palette**: pietra grigia calda, ferro, canapa chiara del moncone. Niente bronzo: è l'unico del livello che non suona. Rosa solo per ciò che ferisce. Azzurro solo quando è la tua forza a muoverlo.

### Le due regole dello scontro

**1. È sull'altro piatto della bilancia.** Fra un attacco e l'altro si muove **al contrario di te**: vai a destra, va a sinistra; sali, scende. Il perno è il centro della stanza. Se ti fermi, si ferma quasi anche lui.
   - È il canone per moto contrario: la stessa melodia, rovesciata.
   - Per raggiungerlo non lo si insegue: **si va verso il centro**, e ci viene anche lui. Oppure si aspetta che attacchi, perché mentre attacca smette di specchiarti.

**2. Metti un pilastro fra te e lui.** Vale in tutte e due le fasi: se sbatte contro la pietra resta **stordito 90 tick**. È la **finestra**.
   - **Fase 1**: è lui che si lancia contro di te, e trova il pilastro.
   - **Fase 2**: siete legati. Se tira lui, la catena si impiglia nel pilastro. Se tiri tu, con uno scatto a catena tesa, ce lo sbatti contro.
   - Quello che impari nella prima fase serve uguale nella seconda.

### Scenografia

Stanza dedicata `boss_contrappeso`, il **pozzo dei pesi**. Pianta: `boss-shots/contrappeso/pianta.png`. Da sinistra: *lo specchio e i pesi gemelli*, *l'Oscillazione contro il pilastro*, *lo Strattone* (in alto riesce, in basso la catena si impiglia). Grigio lui, bianco tu, rosa ciò che ferisce, legno la bilancia dipinta.

| Pezzo | Dove | Che cosa fa |
|---|---|---|
| **Quattro pilastri** | (240, 76), (240, 200), (120, 138), (360, 138), raggio 12 | ostacoli a rombo, uguali da ogni parte del perno; non si rompono |
| **La bilancia** | intarsiata a terra, asta da sinistra a destra, perno al centro | solo dipinta: insegna la regola 1 prima che attacchi |
| **L'ago** | parete alta, al centro | solo dipinto: pende dalla parte del più lontano dal perno |
| **Carrucole e pesi** | in alto, nel buio | da lì scendono i *Pesi gemelli* |

Nessuna buca e nessuna campana: qui il rintocco lo fa solo lui, cadendo.

### Fasi

| | Fase 1 — *L'altro piatto* | Fase 2 — *Corda nuova* |
|---|---|---|
| Vita | 100% → 45% | 45% → 0 |
| Forma | composto, le catene raccolte | una fascia spezzata, la catena destra legata a te |
| Movimento | al contrario di te, all'80% della tua velocità | fermo finché la catena è lenta; se la tendi, lo trascini |
| Pausa tra attacchi | 50 tick | 40 |
| Stanza | pesi in fila, immobili | i pesi oscillano, l'ago trema |

### Move set

**Fase 1 — L'altro piatto** (ciclo fisso: *Oscillazione*, *Pesi gemelli*, *Caduta*)

1. **Oscillazione** (**nuovo**: `sway`, al posto della carica di oggi) — *posa*: si alza da un lato come un pendolo tirato indietro. *Colpo*: corre dritto fino al muro a 280 px/s, largo 30 px; dopo 16 tick **torna per la stessa strada**, fino a dov'era. *Telegrafo*: la striscia rosa ti segue per 40 tick, poi resta ferma 14. Danno 20.
   - **Finestra — *contro il pilastro***: 90 tick, e il ritorno non c'è. Se lo prende solo di striscio ci scivola accanto e prosegue.
2. **Pesi gemelli** (**nuovo**: `twins`) — *posa*: tira una catena con tutte e due le braccia. *Colpo*: cinque coppie di pesi, una ogni 20 tick: uno cade **dove sei**, l'altro **nel punto opposto** rispetto al perno. Cerchio di raggio 26. *Telegrafo*: due ombre che crescono, 44 tick. Danno 16.
   - Basta non fermarsi, ma non si può scappare dove sei appena stato, né passando dall'altra parte.
   - A lui non fanno niente: è fatto della stessa pietra.
3. **Caduta** (`leap`, senza proiettili) — *posa*: la catena lo tira su nel buio, resta l'ombra. *Colpo*: cade dov'eri, raggio 34, e parte **un rintocco intero** a 100 px/s, da passare con lo scatto. *Telegrafo*: l'ombra ti segue, poi si ferma 20 tick; in tutto 50. Danno 22, rintocco 12.
   - **Finestra — *affondato***: 60 tick, mezzo dentro il pavimento.

**Cambio — "Corda nuova"** (90 tick, invulnerabile). Una fascia si spezza. Guarda in alto, dove una volta c'era la corda. Poi guarda te. Lancia la catena: il gancio ti si chiude in vita, senza ferire. L'ago per un momento sta dritto. Banner nuovo **CORDA NUOVA**.

**La catena**: lunga 120 px, e finché è lenta non cambia niente. Tesa, trascini lui e rallenti tu: vi muovete tutti e due al 60%. Uno **scatto** a catena tesa lo strappa in avanti di colpo. Non fa mai male, non accorcia lo scatto e non tocca le Voci. Mentre lui attacca di corsa o cade, scorre libera.
   - **Finestra — *trascinato***: se lo strappo lo porta contro un pilastro, 90 tick. Una volta per ciclo.

**Fase 2 — Corda nuova** (ciclo fisso: *Strattone*, *Oscillazione*, *Strattone*, *Caduta*)

4. **Strattone** (**nuovo**: `yank`) — *posa*: pianta i piedi e avvolge la catena sul braccio. *Colpo*: tira per 24 tick a 200 px/s, poi abbatte i pugni attorno a sé, raggio 36. *Telegrafo*: gli anelli della catena si accendono di rosa uno alla volta, da lui verso di te, 56 tick; il cerchio si vede già. Danno 22: ferisce il colpo, non la catena.
   - Tre risposte: **camminare all'indietro** e resistere, uno **scatto** all'ultimo, o il **pilastro** in mezzo.
   - **Finestra — *impigliato***: col pilastro in mezzo la catena ci si avvolge, tu non ti muovi e lui ci va a sbattere da solo: 90 tick.
5. **Oscillazione** — come in fase 1, con 46 tick di avviso.
6. **Caduta** — come in fase 1.

**Morte** (150 tick). Niente esplosione. La catena si allenta e il gancio si apre da solo. Lui va piano fino al perno, al centro della bilancia, e **si posa**. L'ago si ferma dritto. In alto, lontanissimo, una campana dà un rintocco solo, appena udibile: lui alza un poco l'anello, come per ascoltare. Poi è una pietra. Resta lì solo dipinto, finché non esci; ricompensa e uscite arrivano subito.

### Regole di tutti i boss, qui

- **Senza Voci** (Solista): non cambia niente.
- **Mai solo a orecchio**: il rintocco e la catena si vedono; anche la campana lontana della morte muove l'ago.
- **Nessuna sovrapposizione**: gli ultimi pesi cadono prima della *Caduta*, e il rintocco è uno solo.
- **Lo strattone non ti porta mai dentro un pericolo che non hai visto**: l'unico è il cerchio già disegnato.
- **La catena sparisce** a ogni morte, tua o sua, e non passa da una stanza all'altra.
- **Mai chiuso in un angolo**: specchiandoti resta ad almeno 14 px dalle pareti, e ogni attacco lo riporta in gioco.
- **Zona dei colpi**: raggio 10, zona proposta circa `[11, 20]`: il blocco, senza anello né moncone.
- **Proiettili**: nessuno.

### Spazi e tempi (provati con uno script sulla pianta)

| Mossa | Che cosa succede |
|---|---|
| Raggiungerlo in fase 1 | camminando verso il centro ci si incontra quasi sempre, in 78 tick di mediana |
| *Oscillazione* | prende l'89% di chi sta fermo, il 31% di chi cammina a caso, lo 0% di chi si scansa di lato |
| *Oscillazione* e pilastro | chi si mette dietro al pilastro lo stordisce nel 90% dei casi, chi si muove a caso nel 17% |
| *Pesi gemelli* | chi sta fermo prende tutti e cinque, chi cammina a caso circa uno |
| *Strattone* | prende il 92% di chi sta fermo, il 66% di chi cammina a caso, l'1% di chi si allontana |
| *Strattone* e pilastro | chi ci prova lo fa impigliare nel 53% dei casi, chi si muove a caso nel 7% |
| Trascinarlo | chi ci prova ci riesce entro 10 secondi nel 79% dei casi, di solito in circa 2; a caso nel 23% |

- **I pilastri a rombo** sono la disposizione migliore fra le cinque provate: con quattro negli angoli si stordiva a caso più spesso (22% contro 16%), con due soli lo *Strattone* si impigliava di rado.
- **La corsa arriva fino al muro**: quella corta di oggi (circa 150 px) non raggiungeva i pilastri, perché lui parte quasi sempre dalla parte opposta della stanza.
- **Non provata** la *Caduta*: è il rintocco intero del Campanone, che chiede lo scatto.
- 1000 prove per caso. Il giocatore simulato non fa altro che quella mossa: la difficoltà vera si misura in gioco.

### Pose e animazioni (Aseprite, Lua)

- **Lui** in celle 80×80, 2 forme (composto, con la fascia spezzata). Di fronte e di schiena; di lato si specchia.
- `idle` (6 f), `passo` (8 f), `oscilla` (6 f di carica, 4 di corsa, 4 di ritorno), `pesi` (8 f), `sale` e `cade` (5 f l'uno), `affondato` (6 f), `stordito` (6 f), `strattone` (8 f), `trascinato` (4 f), `impigliato` (6 f).
- `trans` (14 f), `death` (18 f: cammina, si posa, ascolta, pietra).
- **Pezzi**: anello di catena, gancio, peso che cade in tre misure, ombra, ago della parete, blocco posato.
- **Stanza**: fondale 480×270 con la bilancia a terra, pilastri con le tacche, carrucole in alto.
- File nuovi `art/aseprite/contrappeso.lua` e `contrappeso_room.lua`.

### Numeri

- **Vita**: oggi 1650 in gioco (3000 nei dati). Misurata col bot su 10 scontri, cade in **3–8 s, mediana 6**. Punto di partenza **11500** in gioco (circa 21000 nei dati), poi si tara fra 35 e 50 s.
- Il bot non cerca i pilastri: la misura dirà la durata senza quell'aiuto.

### Cosa cambia nel codice

- **File nuovo** `sim/contrappeso.gd`: specchio, pesi gemelli, catena, urto contro i pilastri.
- **Verbi** nuovi `sway`, `twins`, `yank`; movimento nuovo `balance`. `charge`, `leap` e `ring` restano per gli altri.
- **La catena** è l'unica cosa che sposta il giocatore: si applica dopo il suo movimento, rispetta ostacoli e pareti, e non tocca l'invulnerabilità dello scatto.
- **Il bot** impara a tenere conto dello strattone, altrimenti la durata misurata è falsa.
- **Vista** in `view/contrappeso_view.gd`; dati e testi in `bosses_gd.json`, stanza in `rooms_gd.json`.
- **Golden**: strada A. Cambiano le partite che lo incontrano e il nome della sua stanza nelle mappe.
- **Test**: si muove al contrario e mai fuori dalla stanza; il ritorno segue la stessa strada; al pilastro si stordisce, di striscio no; ogni peso ha il suo gemello nel punto opposto; la catena lenta non cambia i passi e tesa non ferisce; lo scatto resta intero; il pilastro in mezzo annulla lo strattone; trascinato una volta per ciclo; a mondo fermo (*Fermata*) la catena non dà problemi; dopo cambio e morte non resta niente che ferisce o che tira.
- **Prestazioni**: fotogrammi misurati con 5 Voci, durante *Pesi gemelli* e *Strattone*.

### Testi

| Dove | Italiano | Inglese |
|---|---|---|
| Banner fase 2 | CORDA NUOVA | A NEW ROPE |

Il codex è quello proposto nella storia. Codex e battuta della Campanara arrivano al passo 5, con gli altri del livello.

### Che cosa è diverso dalla storia approvata

1. **Il pilastro serve in tutte e due le fasi**, non solo nella seconda: così la fase 1 insegna la 2.
2. **L'Oscillazione torna indietro** per la stessa strada, come un pendolo vero.
3. **I *Pesi gemelli* prendono il posto dell'*Urto***, che era un anello di colpi uguale a quello di tanti altri boss.
4. **Lo *Strattone*** è un'aggiunta: la catena deve poterla tirare anche lui.
5. **La campana lontana alla morte** lega al Campanone senza nominarlo: regge anche se in quella run non lo incontri.

### Domande

1. **La catena ti sposta**: in fase 2 lo *Strattone* ti tira verso di lui per meno di mezzo secondo, e con la catena tesa cammini al 60%. Va bene, o preferisci che la catena sposti soltanto lui?
2. **I pilastri non si rompono**: così il trucco vale sempre, anche negli scontri lunghi. Va bene, o vuoi che ognuno si sbricioli dopo due colpi, e la stanza si svuoti?

### Come è venuto in gioco

- **Approvate** le due proposte delle domande qui sopra: la catena sposta anche te, e i pilastri non si rompono.
- **Vita 19250** in gioco (35000 nei dati), non 11500: con quella cadeva in 25 s. Col bot, su 10 scontri tutti vinti: 16–110 s, **mediana 47**. Corte col Metronomo, la più lunga con l'Arco e una Voce sola. Il bot non cerca i pilastri.
- **Nasce nel punto opposto alla tua porta**: fisso in alto a destra era troppo vicino a chi entrava da nord, ed è la sua regola.
- **La *Caduta* è un verbo suo** (`plumb`), non `leap`: mentre è nel buio non si può colpire.
- **Una vista sola**, senza schiena: non ha una faccia, e di lato si specchia. Celle 96×88 invece di 80×80, per le catene distese.
- **Il pilastro che ti protegge si accende di azzurro** alla base, durante l'avviso dell'*Oscillazione* e dello *Strattone*; la striscia rosa si ferma lì.
- **I pilastri sono bassi**, così il quadrante dell'ago resta visibile.
- **Dopo una *Fermata*** o una corsa la catena si riavvolge piano: nessuno dei due salta mai più di 6 px in un tick.
- **L'addio** dura 180 tick, non 150. La ricompensa compare subito sotto il perno, e lui si posa dietro.
- **Prestazioni** con 5 Voci: mediana 1,5–1,8 ms, 99% entro 2,7 ms sui giri lunghi, picco isolato di 15 ms.

---

## 21. Scheda: il Carillonista (approvata, in gioco)

Mini-boss del Campanile Rovesciato: 2 fasi, scontro breve (35–50 s). Storia approvata in `storia-e-boss.md` §5, stile in `campanile-art.md`. Il Campanone è la voce, il Contrappeso il peso, lui è la **melodia**.

### Concetto

Suonava un motivo allegro prima di ogni ora, per avvertire che stava arrivando. Adesso le ore vanno indietro, e lui avverte di quelle già passate. Non vuole colpirti: vuole che qualcuno, finalmente, **sappia la sua canzone**.

**Figura**: omino a molla, piccolo e rigido. Giacca rossa scrostata, faccia di porcellana con le guance dipinte, una grande chiave d'ottone nella schiena che gira mentre lui si muove. Le gambe sono una molla sola: non cammina, saltella. In cima alla testa un pezzo di filo spezzato che sale, il segno del livello.

**Palette**: legno laccato rosso, porcellana, ottone chiaro della chiave. Niente viola. Rosa solo per ciò che ferisce, azzurro solo per ciò che è tuo.

### La regola dello scontro: il pavimento è la tastiera

La stanza è fatta di **otto lastre di metallo**, quattro sopra e quattro sotto, che coprono tutto il pavimento. Ogni lastra è una nota. Il **Motivo** è l'ordine in cui suonano: otto note, ogni lastra una volta sola.

- **Quando una lastra suona, ferisce chi ci sta sopra.** Si accende di rosa 38 tick prima.
- **Il Motivo è sempre lo stesso per tutto lo scontro**, e cambia da una partita all'altra. Lo sceglie il seme della stanza fra 208 percorsi possibili. Da una lastra si passa sempre a una vicina, e non esce mai una scaletta banale.
- **Lo si può leggere**: il rullo sulla parete alta porta gli otto pioli in ordine, e un dente rosso segna a che punto è.

**La risposta.** Una lastra che ha appena suonato vibra ancora, azzurra, per 60 tick. Se ci sali **senza esserti fatto colpire da lei**, le rispondi: suona di nuovo, piano, con la tua voce. Tre risposte nello stesso Motivo e la sua molla **si inceppa**: è la finestra.

- È il canone del gioco: lui suona, tu ripeti un attimo dopo.
- Chi guarda e basta si salva. Chi ha imparato la melodia la **segue**, e vince prima.

### Scenografia

Stanza dedicata `boss_carillonista`, la **stanza del rullo**. Pianta: `boss-shots/carillonista/pianta.png`. Da sinistra: *il Motivo*, *lo stesso al contrario*, *il Granchio* (parte dai due capi insieme). Rosa la lastra che sta per suonare, azzurra quella a cui puoi rispondere, bianco tu, giallo i pioli.

| Pezzo | Dove | Che cosa fa |
|---|---|---|
| **Otto lastre** | tutto il pavimento, 112×116 px l'una | le note; più lunghe e scure a sinistra, più corte e chiare a destra, come una tastiera |
| **Il rullo** | parete alta, al centro | solo dipinto: mostra l'ordine e a che punto è |
| **Il pettine** | sotto il rullo | solo dipinto: il dente giusto si alza a ogni nota |

Nessun ostacolo, nessuna buca, nessuna acqua: qui il pavimento fa già tutto.

### Fasi

| | Fase 1 — *Il motivo* | Fase 2 — *Rullo storto* |
|---|---|---|
| Vita | 100% → 45% | 45% → 0 |
| Forma | intero, chiave dritta | guancia crepata, chiave piegata, una molla che esce dal fianco |
| Movimento | saltella a tempo verso di te, un passo a battito; più la molla è scarica, più è lento | uguale, a scatti irregolari |
| Pausa tra attacchi | 50 tick | 40 |
| Motivo | in avanti | **all'indietro**, poi dai due capi insieme |

### Move set

**Fase 1 — Il motivo** (ciclo fisso: *Motivo*, *Carillon*, *Saltelli*)

1. **Motivo** (**nuovo**: `tune`) — *posa*: si ferma, si carica da solo la chiave, batte il piede. *Colpo*: le otto lastre suonano, una ogni battito (30 tick). *Telegrafo*: rosa per 38 tick; la prima ne dà 40. Danno 18.
   - Mentre suona sta fermo e si può colpire, ma quando tocca alla sua lastra bisogna scendere.
   - **Finestra — *inceppato***: tre risposte, 90 tick. Il conto si vede in tre tacche sopra la chiave.
2. **Carillon** (**nuovo**: `notes`, al posto dell'anello di 16 colpi) — *posa*: apre lo sportello sul petto. *Colpo*: lancia otto note, una ogni 15 tick, che vanno a posarsi **sulle lastre nell'ordine del Motivo**. Cadendo scoppiano, raggio 34. *Telegrafo*: 40 tick, poi il cerchio a terra appena la nota parte. Danno 10.
   - È la stessa melodia al doppio della velocità: serve a farla imparare.
3. **Saltelli** (**nuovo**: `hop`, al posto del salto singolo) — *posa*: si schiaccia sulla molla. *Colpo*: tre salti di fila su di te, raggio 28. *Telegrafo*: l'ombra ti segue, poi resta ferma 22 tick; 40 per ogni salto. Danno 16.
   - Camminando dritto si evitano tutti; cambiando direzione a caso no.
   - **Finestra — *scarico***: finito il terzo salto la chiave si ferma, 60 tick.

**Cambio — "Rullo storto"** (90 tick, invulnerabile). Il rullo sulla parete salta dal perno e ricade di traverso. Lui lo guarda, gira la chiave dalla parte sbagliata, e il rullo riparte **all'indietro**. Banner nuovo **RULLO STORTO**.

**Fase 2 — Rullo storto** (ciclo fisso: *Rovescio*, *Carillon*, *Granchio*, *Saltelli*)

4. **Rovescio** — il Motivo dall'ultima nota alla prima. Stessi tempi, stessa finestra con tre risposte.
5. **Carillon** — anche lui al contrario.
6. **Granchio** (`tune`, due capi) — il Motivo in avanti e quello all'indietro **insieme**: due lastre per battito, che si incrociano a metà. Danno 18. Tre risposte bastano anche qui, e ci sono il doppio delle occasioni.
   - È il canone *cancrizzante*, quello che si legge uguale nei due sensi.
7. **Saltelli** — come in fase 1, con 34 tick a salto.

**Morte** (300 tick, poi resta fermo). Niente esplosione. La chiave gira a vuoto. Suona il Motivo un'ultima volta, **per il verso giusto**, sempre più piano e più lento: le lastre si accendono di luce calda e non feriscono. L'ottava nota non arriva: resta con la mano alzata. Se sali sull'ultima lastra la suoni tu, in azzurro, e lui abbassa la mano. Se non lo fai non perdi niente. Ricompensa e uscite arrivano subito.

### Regole di tutti i boss, qui

- **Senza Voci** (Solista): non cambia niente. Rispondi solo tu, le Voci non contano: con cinque Voci sarebbe automatico.
- **Mai solo a orecchio**: l'ordine è sul rullo, ogni nota si accende prima, le risposte sono azzurre e contate.
- **Nessuna sovrapposizione**: le note del *Carillon* sono tutte cadute prima dell'attacco dopo.
- **C'è sempre dove andare**: nel *Motivo* sette lastre su otto non suonano, nel *Granchio* almeno sei. Le vicine sono sempre raggiungibili.
- **Il rosa vince sull'azzurro**: a metà *Granchio* le due voci si scambiano di posto e una lastra appena suonata si riaccende. In quel caso è solo rosa, e non conta come risposta finché non ha suonato di nuovo.
- **All'ingresso** lui parte a più di 120 px dalla porta da cui entri, e la prima nota non è mai la tua lastra.
- **Un colpo a lastra**: una nota ferisce una volta sola, e dopo un colpo l'invulnerabilità normale copre la nota seguente.
- **Se la *Fermata* blocca il mondo**, si ferma anche il Motivo, e riparte da dov'era.
- **Zona dei colpi**: raggio 9, zona proposta circa `[7, 20]`: corpo e testa, senza chiave né filo.

### Spazi e tempi (provati con uno script sulla pianta)

| Mossa | Sta fermo | Cammina a caso | Guarda le luci | Segue il motivo |
|---|---|---|---|---|
| *Motivo*: colpi presi | 1,0 | 0,9 | **0,02** | 0,24 |
| *Motivo*: tre risposte | 0% | 1% | 0% | **88%** |
| *Rovescio*: tre risposte | 0% | 2% | 0% | **85%** |
| *Granchio*: colpi presi | 1,7 | 1,7 | 0,03 | 0,10 |
| *Granchio*: tre risposte | 0% | 10% | 0% | **100%** |
| *Carillon*: colpito almeno una volta | 45% | 37% | — | — |
| *Saltelli*: colpi presi su 3 | 3,0 | 2,2 | — | — |

- **Chi guarda le luci si salva quasi sempre** ma non apre mai la finestra. **Chi segue la melodia rischia un po' di più** e la apre quasi sempre. È lo scambio che volevo.
- **Tre risposte, non quattro**: con quattro ci riusciva solo il 66% di chi segue.
- **I *Saltelli*** con l'ombra ferma 14 tick prendevano anche chi camminava dritto. Con 22 tick e raggio 28 ne prende 0,16 su 3.
- Da 600 a 1000 prove per caso. Chi «segue» nello script conosce l'ordine alla perfezione: un giocatore vero farà peggio, soprattutto la prima volta.

### Pose e animazioni (Aseprite, Lua)

- **Lui** in celle 72×80, 2 forme. Di fronte e di schiena: la chiave è la cosa più bella che ha, e va vista. Di lato si specchia.
- `idle` (6 f, la chiave gira), `passo` (6 f, saltello), `carica` (8 f), `suona` (8 f, una posa per nota), `sportello` (6 f), `schiaccia` (4 f), `vola` (3 f), `atterra` (4 f), `scarico` (6 f), `inceppato` (6 f, la chiave trema e scatta indietro).
- `trans` (14 f), `death` (16 f).
- **Pezzi**: nota che vola, lastra accesa e che vibra, dente del pettine, rullo dritto e storto (8 f di giro).
- **Stanza**: fondale 480×270 con le otto lastre imbullonate, rullo e pettine sulla parete.
- File nuovi `art/aseprite/carillonista.lua` e `carillonista_room.lua`.

### Numeri

- **Vita**: oggi 1540 in gioco (2800 nei dati). Misurata col bot su 7 scontri, tutti vinti, cade in **4–12 s, mediana 4**. Quattro delle dieci parti in cui era diviso lo script non hanno dato nessuno scontro.
- Punto di partenza **19000** in gioco (circa 34500 nei dati), vicino al Contrappeso, poi si tara fra 35 e 50 s.
- Il bot scenderà dalle lastre rosa, ma non cercherà le risposte: la misura dirà la durata senza quell'aiuto.

### Cosa cambia nel codice

- **File nuovo** `sim/carillonista.gd`: scelta del Motivo, lastre, risposte, note, salti.
- **Verbi** nuovi `tune`, `notes`, `hop`; movimento nuovo `wind`. `spiral`, `ring` e `leap` restano per gli altri.
- **Il Motivo** nasce dal seme della stanza con un generatore suo: non tocca le altre estrazioni della partita.
- **Vista** in `view/carillonista_view.gd`; dati e testi in `bosses_gd.json`, stanza in `rooms_gd.json`.
- **Golden**: strada A. Cambiano le partite che lo incontrano e il nome della sua stanza nelle mappe.
- **Test**: il Motivo usa ogni lastra una volta e passa solo fra vicine; resta uguale per tutto lo scontro; stesso seme, stesso Motivo; il Rovescio è esattamente l'inverso; il Granchio suona i due capi; la lastra ferisce solo chi ci sta sopra, una volta; la risposta vale entro 60 tick, una per nota, mai dopo un colpo di quella nota, mai dalle Voci; tre risposte lo inceppano; le note cadono sulle lastre nell'ordine giusto; con la *Fermata* riparte da dov'era; dopo cambio e morte non resta niente che ferisce.
- **Prestazioni**: fotogrammi misurati con 5 Voci, durante *Granchio* e *Carillon*.

### Testi

| Dove | Italiano | Inglese |
|---|---|---|
| Banner fase 2 | RULLO STORTO | CROOKED BARREL |

Il codex è quello proposto nella storia. Codex e battuta della Campanara arrivano al passo 5, con gli altri del livello.

### Che cosa è diverso dalla storia approvata

1. **Gli otto punti sono tutto il pavimento**, non otto cerchi: con i cerchi bastava restare in mezzo e il Motivo non contava.
2. **La risposta** è un'aggiunta: senza, imparare la melodia non dava nessun premio.
3. **Il *Carillon*** non è più un anello di colpi: lancia le note del Motivo.
4. **Il *Granchio*** è un'aggiunta: porta il canone retrogrado un passo più in là, e prepara all'Orologio.
5. **L'ottava nota della morte** la puoi suonare tu.

### Domande

1. **Il Motivo cambia a ogni partita**: così va imparato ogni volta, leggendo il rullo. Va bene, o preferisci che sia **sempre lo stesso**, una melodia che col tempo si sa a memoria?
2. **Le risposte contano solo se le dai tu**, non le Voci. Va bene, o vuoi che anche una Voce possa rispondere, magari una sola volta per Motivo?

### Come è venuto in gioco

- **Approvate** le due proposte delle domande qui sopra: il Motivo cambia a ogni partita, e rispondi solo tu.
- **Vita 20625** in gioco (37500 nei dati), non 19000. Col bot, su 13 scontri tutti vinti: 13–88 s, **mediana 37**. Corte col Metronomo, le più lunghe con le Campane e poche Voci. Il bot non cerca le risposte: chi segue la melodia fa prima.
- **Il rullo sta a destra**, non al centro: lì ci sono la barra della vita e la porta nord.
- **Ogni colonna del rullo è la stanza in piccolo**, quattro punti sopra e quattro sotto: il piolo d'oro sta sulla lastra che suona. Così si legge senza imparare nessun codice.
- **La nota dopo** ha già il suo cerchio d'ottone sulla lastra, prima di accendersi di rosa: aiuta a seguire senza guardare la parete.
- **Il cerchio azzurro si consuma**: dice quanto tempo resta per rispondere.
- ***Carillon***: tutte le note volano 44 tick, così cadono nell'ordine del Motivo anche se le lastre sono a distanze diverse. Raggio 40 invece di 34. In volo non feriscono.
- **Il verbo dei *Saltelli*** si chiama `hops`, il movimento a passi è in `carillonista.gd`.
- **L'addio**: torna davanti al rullo con tre saltelli e suona da lì. Resta in quel punto, spento, anche rientrando nella stanza.
- **Golden**: cambia solo il nome della sua stanza in 11 mappe. Nessuna delle partite registrate lo incontra: lo coprono i suoi 12 test.
- **Prestazioni** con 5 Voci: mediana 1,6 ms, 99% entro 2,1 ms, picco 6,3 ms.

---

## 22. Scheda: l'Orologio Rovescio (approvata, in gioco)

Secondo boss grande del Campanile Rovesciato, 3 fasi, 70–100 s. Storia approvata in `storia-e-boss.md` §5, stile in `campanile-art.md`. È il boss del canone **retrogrado**: la stessa melodia, suonata all'indietro.

### Concetto

Gli chiesero di tornare all'ora prima dell'acqua. Ci sta ancora provando. Non è crudele: vuole **disfare** la piena. Ma tornando indietro cancella anche tutto quello che è venuto dopo, e tu sei venuto dopo.

**Figura**: un quadrante di smalto crepato, alto come due persone, con le ore scritte al contrario. Due lancette lunghe come braccia di spada. Nel perno c'è un occhio, che guarda sempre te. Sotto, due pesi di ghisa gli fanno da gambe; dalla cima salgono due catene nel buio, il segno del livello.

**Palette**: smalto avorio, ottone, ferro brunito. Oggi il suo colore è un lilla chiaro: sparisce. Rosa solo per ciò che ferisce, azzurro solo per ciò che è tuo.

### La regola dello scontro: ripeti i tuoi passi al contrario

Dalla fase 2 il suo tempo torna indietro. Gli **aghi** che ha lanciato si fermano in aria per una battuta, poi rifanno la stessa strada all'inverso, fino a rientrare nelle lancette. È il film al contrario: ogni varco che c'era all'andata c'è anche al ritorno.

- Mentre gli aghi vanno, tu lasci **orme azzurre** sul pavimento: una ogni 14 tick, se ti sei spostato di almeno 14 px dall'ultima.
- Mentre gli aghi tornano, le orme si accendono **dall'ultima alla prima**. Chi le ricalca a tempo passa dove era già passato, quindi in un posto sicuro.
- **Sei orme** ricalcate nello stesso ritorno, e l'Orologio perde il filo: è la finestra. Le orme prese si contano nell'occhio, che si riempie di azzurro.
- Se non le segui non succede niente: gli aghi si schivano anche a vista.

È il canone del gioco, girato: di solito è una Voce che ripete te. Qui **sei tu a ripetere te stesso**, all'indietro.

**Tornano indietro solo i suoi colpi e le sue lancette.** Mai la tua posizione, la tua vita, il tuo danno o le tue Voci.

### Scenografia

Stanza dedicata `boss_orologio`, il **quadrante**. Pianta: `boss-shots/orologio/pianta.png`. Da sinistra: *Lancetta lunga e Scatto* (fase 1), *l'Indietro con le orme* (fase 2), *Tredici* (fase 3). Rosa ciò che ferisce, azzurro ciò che è tuo e lo spicchio sicuro, bianco tu.

| Pezzo | Dove | Che cosa fa |
|---|---|---|
| **Il quadrante** | dipinto su tutto il pavimento, perno in (240, 138) | dodici ore in senso contrario, su un'ellisse di 150×78 px: sono le sue tappe |
| **Il perno** | al centro | da lì parte la lancetta grande, incassata nel pavimento |
| **La scanalatura** | dal perno ai muri | dove riposa la lancetta: si vede prima che si alzi |
| **Ruote e catene** | pareti | girano all'indietro; si fermano quando si ferma lui |

Nessuna buca e nessun pilastro: gli aghi devono poter fare la stessa strada nei due sensi. Le campane da stanza di oggi spariscono, i rintocchi sono solo suoi. La stanza `quadrante` del livello resta com'è: questa è più grande e intera.

### Fasi

| | Fase 1 — *Le ore* | Fase 2 — *Mezzanotte* | Fase 3 — *L'ora di troppo* |
|---|---|---|---|
| Vita | 100% → 65% | 65% → 30% | 30% → 0 |
| Forma | vetro intero, lancette aperte | lancette unite in alto, l'occhio spalancato | vetro rotto, le ore scivolano, il XIII fra le altre |
| Movimento | **gira sul quadrante** (nuovo: `dial`): un'ora all'indietro a ogni battuta | torna sul perno per *Indietro* e *Mezzanotte*, si sposta solo con lo *Scatto* | fermo sul perno |
| Pausa tra attacchi | 56 tick | 44 | 34 |
| Luce | la lanterna, calda | fredda, dal perno | solo il XIII, chiaro |

### Move set

**Fase 1 — Le ore** (ciclo fisso: *Lancette*, *Lancetta lunga*, *Scatto*)

1. **Lancette** (da `spiral`, con gli aghi al posto dei colpi tondi) — *posa*: allarga le braccia e comincia a girare. *Colpo*: due file di aghi a spirale, una coppia ogni 6 tick, 95 px/s, per 150 tick. *Telegrafo*: 36 tick, due linee sottili dicono da dove parte. Danno 11.
   - Gli aghi arrivano al muro e ci si piantano. In fase 1 restano lì e si spengono: è la promessa di quello che verrà.
2. **Lancetta lunga** (**nuovo**: `hand`, al posto di `beam`) — *posa*: abbassa una lancetta e quella del pavimento si alza. *Colpo*: spazza 150 gradi in 100 tick, si ferma mezza battuta, e **torna indietro per la stessa strada**. *Telegrafo*: 50 tick, lo spicchio si tinge di rosa e una freccia mostra il verso. Danno 20.
   - Vicino al perno si cammina, ai muri si attraversa con lo scatto. Oppure si esce dallo spicchio.
   - Insegna già l'idea: quello che è passato ripassa.
3. **Scatto** (da `charge`) — *posa*: i pesi si caricano, l'occhio fissa un'ora dietro di te. *Colpo*: corre sul quadrante fino a quell'ora, tre volte. *Telegrafo*: la striscia rosa, 46 tick la prima volta e 40 le altre. Larga 26 px, 34 tick di corsa. Danno 20.
   - **Finestra — *fuori ora***: dopo la terza i pesi gli si aggrovigliano, 70 tick.

**Cambio 1 — "Mezzanotte"** (160 tick, invulnerabile). Torna sul perno. Le due lancette salgono insieme fino al XII, una tacca per battuta, e la stanza si raffredda. Per un attimo tutto è fermo, anche la polvere. Poi le lancette ripartono dalla parte sbagliata, e la polvere scende invece di salire. Banner **MEZZANOTTE** (c'è già).

**Fase 2 — Mezzanotte** (ciclo fisso: *Indietro*, *Scatto e ritorno*, *Mezzanotte*)

4. **Indietro** (**nuovo**: `rewind`) — *posa*: come *Lancette*, ma sul perno. *Colpo*: tre file di aghi ogni 7 tick, 90 px/s, per 170 tick. Una battuta fermi in aria. Poi 170 tick al contrario. *Telegrafo*: 36 tick all'andata; prima del ritorno l'occhio si chiude e gli aghi si girano sul posto. Danno 11.
   - **Finestra — *fuori tempo***: sei orme, 110 tick. Gli aghi rimasti cadono a terra.
5. **Scatto e ritorno** — due corse. Dopo ognuna si ferma 24 tick e **rifà la stessa striscia all'indietro**, che resta accesa finché non è tornato. Danno 20.
6. **Mezzanotte** (**nuovo**: `midnight`, da `toll`) — *posa*: lancette unite in alto. *Colpo*: tre rintocchi, uno ogni 60 tick. Il primo si ferma a 62 px, il secondo a 122, **il terzo arriva ai muri**. Sul pavimento, tre tacche si spengono una alla volta. *Telegrafo*: 44 tick, e i tre cerchi dove si fermeranno. Danno 16.
   - È il consiglio della Campanara, alla lettera: «Conta fino a tre e scatta».
   - **Finestra — *a mezzanotte***: dopo il terzo resta fermo 110 tick.

**Cambio 2 — "L'ora di troppo"** (180 tick, invulnerabile). Le lancette girano sempre più in fretta. Ci arriva quasi: le ore sul pavimento si cancellano una a una, dal XII al I. Resta il pavimento bianco. Poi, dove non c'era niente, compare il **XIII**, e il vetro si rompe. Le altre ore tornano, più strette, per farle posto. Banner nuovo **L'ORA DI TROPPO**.

**Fase 3 — L'ora di troppo** (ciclo fisso: *Tredici*, *Avanti e indietro*, *Forbice*)

7. **Tredici** (**nuovo**: `thirteen`) — *posa*: punta la lancetta sul XIII. *Colpo*: dodici ore si accendono di rosa in ordine, una ogni 10 tick, e restano accese; una battuta dopo colpiscono tutte insieme. **La tredicesima è l'unico spicchio sicuro**, 28 gradi, e brilla subito. Poi il XIII cambia posto, le ore si riaccendono al contrario, e colpiscono di nuovo. *Telegrafo*: 150 tick la prima volta, 110 la seconda. Danno 22.
   - La seconda volta il XIII si sposta fra 57 e 126 gradi: mai dalla parte opposta.
8. **Avanti e indietro** (`rewind`, due inversioni) — quattro file ogni 8 tick, 90 px/s: 130 tick avanti, 24 fermi, 130 indietro, 24 fermi, 130 **di nuovo avanti**. Le orme valgono in tutti e due i giri dopo il primo. Danno 11.
   - È un palindromo: la stessa frase letta tre volte.
   - **Finestra — *fuori tempo***: sei orme, 110 tick.
9. **Forbice** (`hand`, due lancette) — la lunga gira all'indietro per tutta la stanza, la corta (84 px) in avanti, 150 tick. *Telegrafo*: 50 tick, le due frecce. Danno 20.
   - Fuori dal cerchio della corta ce n'è una sola da evitare.
   - **Finestra — *incrociate***: alla fine si incastrano una nell'altra, 80 tick.

**Morte** (240 tick). Niente esplosione. Tutto si ferma: ruote, polvere, musica. Una battuta di silenzio. Poi la lancetta fa **un solo scatto, in avanti**. Le ore sul pavimento si girano nel verso giusto, i pesi scendono fino a terra, l'occhio si chiude. Resta acceso solo il XIII: è l'ora della nota tenuta, l'unica che non si può disfare. Ricompensa e uscite arrivano subito.

### Regole di tutti i boss, qui

- **Senza Voci** (Solista): non cambia niente. Le orme sono tue e basta, le Voci non ne lasciano.
- **Mai solo a orecchio**: ogni inversione ha la sua battuta ferma, gli aghi che si girano e le orme che si accendono.
- **Nessuna sovrapposizione**: gli aghi rientrano tutti prima dell'attacco dopo.
- **C'è sempre dove andare**: vedi le prove qui sotto.
- **Se la *Fermata* blocca il mondo**, si ferma anche il suo orologio, e riparte da lì.
- **Se scatti all'andata**, l'orma resta dove eri: al ritorno lì serve di nuovo lo scatto.
- **Al cambio di fase e alla morte** spariscono aghi, orme, lancette e spicchi.
- **All'ingresso** nasce sull'ora più lontana dalla tua porta.
- **I consigli della Campanara** restano veri: la spirale con lo spazio in mezzo, e «conta fino a tre e scatta».
- **Zona dei colpi**: raggio 13, zona proposta circa `[10, 26]`: il quadrante, senza lancette né pesi.

### Spazi e tempi (provati con uno script sulla pianta)

Chi «vede» guarda i colpi in arrivo per meno di mezzo secondo e sceglie la direzione; se è tardi scatta. Le strade sicure le cerca un secondo script.

| Mossa | Sta fermo | A caso | Vede i colpi | Strada sicura a piedi |
|---|---|---|---|---|
| *Lancette* | 0,9 | 1,1 | 0,06 | 100% |
| *Lancetta lunga* | 0,9 | 0,9 | 0,02 | 90%, 100% con lo scatto |
| *Scatto* (una corsa) | 0,6 | 0,2 | 0,0 | sempre |
| *Scatto e ritorno* (una coppia) | 0,9 | 0,3 | 0,0 | sempre |
| *Indietro* | 2,0 | 1,9 | 0,09 | trovata in 8 prove su 8 |
| *Mezzanotte* | 1,8 | 1,7 | 0,06 | no: serve lo scatto |
| *Avanti e indietro* | 2,2 | 2,0 | 0,08 | trovata in 6 prove su 6 |
| *Forbice* | 0,7 | 0,9 | 0,07 | 100% |

| Le orme | Lasciate | Ricalcate | Almeno sei |
|---|---|---|---|
| *Indietro*, chi si muove a caso | 10 | 0,8 | meno dell'1% |
| *Indietro*, chi schiva e poi ricalca | 5 | 5 | 44% |
| *Indietro*, chi cammina apposta e ricalca | 11 | 11 | **100%** |
| *Avanti e indietro*, chi si muove a caso | 8 | 1,2 | 1% |
| *Avanti e indietro*, chi cammina apposta e ricalca | 9 | 9 | **99%** |

- **Chi ricalca non viene quasi mai colpito al ritorno**: 0,01 colpi, contro 1–1,3 di chi va a caso. La regola è onesta, e si premia da sola.
- **Sei orme, non tre**: con tre ci riusciva per caso uno su cinque.
- **Tredici**: andando dritti allo spicchio con un terzo di secondo di ritardo, i due colpi si evitano nell'83% dei casi a piedi e nel 97% con lo scatto. Con 110 e 80 tick erano 46% e 74%: per questo gli avvisi sono così lunghi.
- Da 24 a 7000 prove per caso. Lo script che ricalca conosce le orme alla perfezione: un giocatore vero ne perderà qualcuna.

### Pose e animazioni (Aseprite, Lua)

- **Lui** in celle 112×112, 3 forme (vetro intero, lancette unite, vetro rotto). Le lancette e l'occhio su strati a parte: l'occhio segue te, le lancette hanno 24 angoli.
- Fase 1: `idle` (8 f), `passo` (6 f, i pesi si alternano), `gira` (12 f), `punta` (6 f), `scatto` (4 f), `fuori_ora` (6 f). Fase 2: `idle` (8 f), `gira`, `ferma` (4 f), `riavvolge` (12 f), `mezzanotte` (8 f), `fermo` (6 f). Fase 3: `idle` (8 f), `tredici` (6 f), `forbice` (8 f), `incrociate` (6 f). In 2 e 3 `fuori_tempo` (6 f).
- `trans1` (16 f), `trans2` (18 f), `death` (18 f).
- **Pezzi**: ago (16 angoli, più piantato e che cade), orma (spenta, accesa, presa), lancetta grande e corta del pavimento, numeri da I a XIII dritti e al contrario, schegge di vetro.
- **Stanza**: fondale 480×270 senza numeri; i numeri li disegna la vista, perché si cancellano e si spostano.
- File nuovi `art/aseprite/orologio.lua` e `orologio_room.lua`.

### Numeri

- **Vita**: oggi 8800 in gioco (16000 nei dati). Misurata col bot su 12 scontri, tutti vinti, cade in **10–23 s, mediana 15**. Punto di partenza **47000** in gioco (circa 85500 nei dati), poi si tara fra 70 e 100 s.
- **Danni**: quelli scritti sopra, moltiplicatore 1 (oggi 0,8).
- **Aghi** in volo: al massimo circa 60 insieme. Oggi i colpi arrivano a 87.
- Il bot all'inizio non ricalcherà le orme: la misura dirà la durata senza quell'aiuto.

### Cosa cambia nel codice

- **File nuovo** `sim/orologio.gd`: l'orologio suo, aghi, orme, lancette del pavimento, spicchi.
- **La posizione di un ago dipende solo dal suo orologio**, non si somma tick per tick: così il ritorno è identico all'andata, senza errori che si accumulano.
- **Verbi** nuovi `needles`, `hand`, `dash_hours`, `rewind`, `midnight`, `thirteen`; movimento nuovo `dial`. `spiral`, `beam`, `charge` e `toll` restano per gli altri.
- **Rintocchi** (`w.tolls`): un campo facoltativo per il raggio a cui si fermano. Chi non lo ha si comporta come oggi.
- **Il bot** impara aghi, lancette e spicchi, altrimenti la durata misurata è falsa.
- **Vista** in `view/orologio_view.gd`; dati e testi in `bosses_gd.json`, stanza in `rooms_gd.json`.
- **Golden**: strada A. Cambiano le partite che lo incontrano e il nome della sua stanza nelle mappe.
- **Test**: ogni ago al ritorno passa per gli stessi punti dell'andata; le orme nascono solo se ti sposti, e mai dalle Voci; una vale solo quando è accesa e una volta sola; sei aprono la finestra, cinque no; posizione, vita e danno del giocatore non tornano mai indietro; la lancetta torna per la stessa strada; i primi due rintocchi si fermano; il XIII è l'unico spicchio sicuro e il secondo è sempre raggiungibile; con la *Fermata* si ferma il suo orologio; dopo cambi e morte non resta niente che ferisce.
- **Prestazioni**: fotogrammi misurati con 5 Voci, durante *Avanti e indietro* e *Tredici*.

### Testi

| Dove | Italiano | Inglese |
|---|---|---|
| Banner fase 3 | L'ORA DI TROPPO | ONE HOUR TOO MANY |

Il codex è quello proposto nella storia e arriva con gli altri testi del livello. Le battute della Campanara restano come sono.

### Che cosa è diverso dalla storia approvata

1. **Le orme** sono un'aggiunta: senza, l'*Indietro* era solo un secondo giro di colpi. Così imparare a tornare sui propri passi dà un premio.
2. **La *Lancetta lunga* torna indietro già in fase 1**, per preparare l'idea.
3. **Lo *Scatto*** va all'ora che sta dietro di te, non a quella opposta: verso l'opposta passava sempre dal centro e bastava stare di lato.
4. **I tre rintocchi di *Mezzanotte*** arrivano sempre più lontano: solo il terzo prende tutta la stanza.
5. ***Forbice*** è una mossa in più, perché la fase 3 ne aveva solo due.
6. **Alla morte resta acceso il XIII.**

### Domande

1. **Le orme azzurre** dicono dove eri, e ricalcandone sei lo fermi. Va bene, o preferisci che il ritorno si schivi solo a vista, senza aiuti disegnati?
2. **Gli aghi tornano indietro solo dalla fase 2**, così la prima volta è una sorpresa. Va bene, o vuoi che succeda già in fase 1?

### Come è venuto in gioco

- **Approvate** le due proposte delle domande qui sopra: le orme azzurre ci sono, e gli aghi tornano indietro solo dalla fase 2.
- **Vita 51700** in gioco (94000 nei dati), non 47000. Col bot, su 13 scontri tutti vinti: 39–353 s, **mediana 86**. La più lunga è con le Campane e nessuna Voce; la più corta è una partita col Metronomo che lo abbatte già in fase 1. Il bot non cerca le orme: due volte ne ha prese sei per caso.
- **Le lancette sul suo quadrante sono vere**: puntano da dove partono gli aghi, e al ritorno girano al contrario. Hanno 48 angoli, non 24.
- **Le orme** hanno un anello che si chiude: quando tocca l'orma è il momento di passarci. Un tratteggio le unisce.
- **Lancetta e Forbice** partono poco dietro di te. Le due lancette della *Forbice* partono dallo stesso punto e si incrociano alla fine.
- **I primi due rintocchi di *Mezzanotte*** hanno a terra un cerchio chiaro dove si fermeranno.
- **La polvere dice da che parte va il tempo**: sale in fase 1, sta ferma nelle soste, scende dalla fase 2.
- **Il XIII** sta fra il XII e l'I. In *Tredici* scambia il posto con un'altra ora, ed è l'unico azzurro.
- **Il passaggio** si apre sotto il quadrante, a (240, 206), perché al centro resta lui (`passageAt` nei dati).
- **Golden**: cambia solo il nome della sua stanza in 10 mappe. Nessuna delle partite registrate lo incontra: lo coprono i suoi 17 test.
- **Prestazioni** con 5 Voci: mediana 2,0 ms, 99% entro 3,9 ms, picco 7,5 ms.

---

## 23. Scheda: lo Scampanio (approvata, in gioco)

Terzo e ultimo boss grande del Campanile Rovesciato, 3 fasi, 70–100 s. Storia approvata in `storia-e-boss.md` §5, stile in `campanile-art.md`. È il boss del **suono a distesa**: cinque campane, cinque corsie, un ordine da imparare.

### Concetto

Era il suono della festa: tutte le campane insieme, finché la banda non tornava in piazza. La banda non è tornata, e lui non ha mai smesso. Non attacca: **chiama**. Ti viene addosso perché sei la prima persona che entra in piazza da anni.

**Figura**: un castello di legno da festa, alto come due persone, con cinque campane di taglia diversa, nastri e lumini. Una gamba è più corta: zoppica. Dalla fase 2 perde le campane più grandi, e alla fine il castello è quasi vuoto.

**Palette**: legno chiaro, nastri stinti, bronzo. Ogni campana ha il suo colore, dalla più grande alla più piccola: ruggine, arancio, oro, verde, avorio. Rosa solo per ciò che ferisce, azzurro solo per ciò che è tuo.

### La regola dello scontro: impara l'ordine, tira le corde

La piazza è divisa in **cinque corsie** larghe circa 90 px, una per campana. In fondo a ognuna pende una **corda**.

- Nel *Giro* le campane suonano una alla volta, e ognuna colpisce tutta la sua corsia.
- In alto cinque **bandierine numerate** mostrano l'ordine della fila. Alla fila dopo **si scambiano solo due bandierine vicine**, le altre restano. È il modo vero in cui si suonano le campane a distesa.
- Se quando la campana suona sei **sotto la sua corda** da almeno 10 tick (entro 14 px), la tiri tu: la corsia diventa azzurra, non ferisce, e quel rintocco è tuo.
- **Tre corde diverse** nello stesso attacco, e il castello perde il giro: è la finestra. Ogni corda vale **una volta sola** per attacco, quindi restare fermi sotto una non basta.
- Se non tiri niente non succede niente: le corsie si schivano anche a vista.

È il posto più pericoloso che diventa sicuro, ma solo per chi sa quando.

### Scenografia

Stanza dedicata `boss_scampanio`, la **piazza dipinta**. Pianta: `boss-shots/scampanio/pianta.png`. Da sinistra: *Giro* con le bandierine (fase 1), *Ondate* dalle due campane cadute (fase 2), *Rumore* con le buche (fase 3). Rosa ciò che ferisce, azzurro la corda tirata, bianco tu.

| Pezzo | Dove | Che cosa fa |
|---|---|---|
| **Le cinque corsie** | x da 16 a 464, 89,6 px l'una | file di lastre appena diverse, separate da una fuga |
| **Le corde** | centro di ogni corsia, presa a y 206 | si tendono prima del rintocco, si tirano stando sotto |
| **Le bandierine** | filo in alto, fra x 262 e 394 | l'ordine della fila; le due che si scambiano si incrociano in volo |
| **L'affresco** | sulla parete e sul pavimento | la festa: tavoli, gente, e al centro il posto vuoto della banda |
| **Le luminarie** | lungo i muri | accese, a metà, spente: dicono la fase |
| **Le due campane cadute** | (150, 100) e (330, 100) | dalla fase 2; nella 3 al loro posto ci sono due buche, raggio 22 |

Nessun pilastro. Le campane da stanza di oggi spariscono. Il centro resta libero: lì si apre il passaggio.

### Fasi

| | Fase 1 — *La festa* | Fase 2 — *A distesa* | Fase 3 — *Piazza vuota* |
|---|---|---|---|
| Vita | 100% → 65% | 65% → 30% | 30% → 0 |
| Campane sul castello | cinque | tre | due |
| Movimento | **si trascina** (nuovo: `limp`): un passo lungo e uno corto, 26 px/s | lo stesso, più storto, 32 px/s | quasi fermo, 14 px/s |
| Pausa tra attacchi | 56 tick | 44 | 34 |
| Luce | luminarie accese, calda | metà lampadine, ondeggiano | spente, solo la luce fredda delle buche |

### Move set

**Fase 1 — La festa** (ciclo fisso: *Giro*, *Croce*, *Campanelle*)

1. **Giro** (**nuovo**: `change`) — *posa*: si pianta, le campane si inclinano tutte. *Colpo*: tre file di cinque corsie, un rintocco ogni 50 tick. *Telegrafo*: la corsia si tinge 44 tick prima; le bandierine dicono già tutta la fila. Danno 18.
   - **Finestra — *fuori giro***: tre corde, 110 tick. Il castello si siede sulla gamba corta.
2. **Croce** (`cross`) — *posa*: alza due campane incrociate. *Colpo*: tre croci sotto di te, dritta, diagonale, dritta, una ogni 46 tick. *Telegrafo*: 42 tick. Danno 18.
3. **Campanelle** (`summon`) — scuote il castello e ne cadono tre rintocchi piccoli. Mai più di quattro vivi insieme.
   - **Finestra**: 60 tick, mentre riprende l'equilibrio.

**Cambio 1 — "A distesa"** (180 tick, invulnerabile). Suonano tutte insieme, sempre più forte. Le corde del castello si spezzano una alla volta. Le due campane più grandi cadono, una a sinistra e una a destra, e restano lì a suonare da sole. Metà delle lampadine scoppia. Banner **A DISTESA** (c'è già).

**Fase 2 — A distesa** (ciclo fisso: *Ondate*, *Giro doppio*, *Barcollo*)

4. **Ondate** (da `toll`) — *posa*: tira le due campane cadute con quel che resta delle corde. *Colpo*: quattro anelli, uno ogni 90 tick, una volta da sinistra e una da destra, 100 px/s fino ai muri. *Telegrafo*: 44 tick, la campana che sta per suonare si inclina. Danno 16.
   - È il consiglio della Campanara: «non scappare lontano, attraversale». A piedi non si passa, con lo scatto sempre.
5. **Giro doppio** (`change`, due voci) — due file, un rintocco ogni 60 tick, e **la stessa fila riparte due rintocchi dopo**, come un canone. Si accendono due corsie insieme. *Telegrafo*: 50 tick. Danno 18.
   - **Finestra — *fuori giro***: tre corde, 110 tick.
6. **Barcollo** (**nuovo**: `stagger`) — *posa*: pende tutto da una parte. *Colpo*: cade in avanti verso di te, una striscia di 104×38 px, poi un'altra 90 tick dopo. *Telegrafo*: 50 tick, l'ombra del castello. Danno 22.
   - **Finestra**: dopo la seconda ci mette 80 tick a rialzarsi.

**Cambio 2 — "Piazza vuota"** (180 tick, invulnerabile). Le due campane cadute sfondano il pavimento, e restano due buche. Cade la terza, e rotola via. Le luminarie si spengono da un capo all'altro. Gli ultimi nastri scendono. Lui si gira verso la porta: per una battuta pensa che stia entrando qualcuno. Banner nuovo **PIAZZA VUOTA**.

**Fase 3 — Piazza vuota** (ciclo fisso: *Rumore*, *Croce*, *Richiamo*)

7. **Rumore** (`change`, senza ordine) — le bandierine sono cadute. *Colpo*: sette volte **due corsie a caso**, mai vicine e mai le stesse due volte di fila, ogni 75 tick. *Telegrafo*: 75 tick, molto più lungo. Danno 18.
   - Prima si vinceva a memoria, qui si vince guardando.
   - Con tre corde il *Richiamo* comincia subito, e dura di più.
8. **Croce** — come in fase 1, quattro volte.
9. **Richiamo** (**nuovo**: `await`) — nessun colpo. Due rintocchi piano, poi si ferma e tende l'orecchio verso la porta. Due battute. Non risponde nessuno.
   - **Finestra**: 110 tick, 170 se hai tirato tre corde.
   - **Legame**: se in questa partita hai battuto la Fanfara, per un istante si sentono due battute della sua marcia, e le luminarie si riaccendono. Solo suono e luce.

**Morte** (240 tick). Niente esplosione. Le campane si fermano una alla volta, la più piccola per ultima. Il castello si siede piano. Le luminarie si riaccendono una sola volta, tutte, senza rumore. Resta un nastro che cade. Ricompensa e uscite arrivano subito.

### Regole di tutti i boss, qui

- **Senza Voci** (Solista): non cambia niente. Le corde le tiri solo tu, mai le Voci.
- **Mai solo a orecchio**: l'ordine è scritto sulle bandierine, coi numeri e coi colori. I numeri bastano a chi non distingue i colori.
- **C'è sempre dove andare**: mai più di due corsie accese insieme.
- **Se la *Fermata* blocca il mondo**, si ferma anche il giro.
- **Le buche** della fase 3 sono quelle del livello, e non toccano le corde.
- **Al cambio di fase e alla morte** spariscono corsie accese, anelli, bandierine e rintocchi evocati.
- **I consigli della Campanara** restano veri, parola per parola.
- **Zona dei colpi**: raggio 13, zona proposta circa `[14, 28]`: il castello, senza nastri.

### Spazi e tempi (provati con uno script sulla pianta)

Colpi presi in media, e quante volte arriva la finestra delle tre corde. 1000 prove per caso.

| Chi gioca | *Giro* | *Giro doppio* | *Rumore* |
|---|---|---|---|
| Sta fermo | 2,9 — 0% | 4,0 — 0% | 2,8 — 0% |
| Sta fermo sotto una corda | 2,0 — 0% | 3,0 — 0% | 1,8 — 0% |
| Si muove a caso | 3,0 — 0% | 4,0 — 0% | 2,8 — 0% |
| Schiva a vista, non cerca le corde | 0,0 — 0% | 0,0 — 0% | 0,0 — 0% |
| Cerca le corde guardando solo le corsie accese | 1,8 — 22% | 1,4 — 63% | 0,5 — 67% |
| Sa l'ordine, ma sbaglia corda quattro volte su dieci | 0,3 — 68% | 0,6 — 78% | 0,4 — 32% |
| Sa l'ordine | 0,0 — **100%** | 0,2 — **100%** | 0,1 — 94% |

- **Imparare paga**: nel *Giro* chi legge le bandierine ci riesce sempre, chi guarda solo il pavimento una volta su cinque.
- **Nel *Rumore* l'ordine non esiste**: l'ultima riga lì è solo un confronto, un giocatore vero sta su quella delle corsie accese.
- **Ogni corda una volta sola** nasce da questa prova: senza, bastava restare fermi sotto una corda per avere la finestra.
- ***Ondate***: chi sta fermo prende 2,9 colpi su 4, chi scatta incontro agli anelli 0,6. Una strada sicura con lo scatto c'è da ogni punto della piazza, senza scatto mai. Con un anello ogni 60 tick i colpi raddoppiavano.
- ***Croce***: 2,0 su 3 da fermi, 1,4 a caso, 0 guardando. ***Barcollo***: 2,0 su 2, 1,0 e 0.
- Le strisce sono provate con una mossa alla volta, senza rintocchi evocati né buche: si ricontrolla nel gioco.

### Pose e animazioni (Aseprite, Lua)

- **Lui** in celle 128×112, 3 forme (cinque, tre e due campane). Campane, nastri e lumini su strati a parte: ogni campana dondola per conto suo.
- Fase 1: `idle` (8 f), `passo` (10 f, zoppo), `giro` (8 f), `croce` (6 f), `scuote` (6 f), `seduto` (6 f). Fase 2: `idle`, `passo`, `tira` (8 f), `giro`, `barcolla` (8 f), `rialza` (8 f), `seduto`. Fase 3: `idle`, `passo`, `giro`, `croce`, `ascolta` (10 f).
- `trans1` (18 f), `trans2` (18 f), `death` (20 f).
- **Pezzi**: campana caduta grande e media (ferma, inclinata, suona), corda (molle, tesa, tirata), bandierine da 1 a 5, lampadine (accesa, spenta, che scoppia), nastri.
- **Stanza**: fondale 480×270; luminarie, corde e bandierine le disegna la vista.
- File nuovi `art/aseprite/scampanio.lua` e `scampanio_room.lua`.

### Numeri

- **Vita**: oggi 9350 in gioco (17000 nei dati). Misurata col bot su 8 scontri, tutti vinti, cade in **7–36 s, mediana 15**. Punto di partenza **50000** in gioco (circa 91000 nei dati), poi si tara fra 70 e 100 s.
- **Danni**: quelli scritti sopra, moltiplicatore 1.
- **Il bot** all'inizio schiva e basta: la misura dirà la durata senza le corde.

### Cosa cambia nel codice

- **File nuovo** `sim/scampanio.gd`: file e scambi, corsie, corde, campane cadute.
- **Verbi** nuovi `change`, `stagger`, `await`; movimento nuovo `limp`. `cross`, `summon` e `toll` restano per gli altri.
- **L'ordine** viene dal generatore della partita: stesso seme, stesso giro.
- **Il legame** legge se la Fanfara è stata battuta in questa partita. Se il dato manca, si aggiunge.
- **Il bot** impara corsie, strisce e anelli dalle campane cadute.
- **Vista** in `view/scampanio_view.gd`; dati e testi in `bosses_gd.json`, stanza in `rooms_gd.json`.
- **Golden**: strada A. Cambiano le partite che lo incontrano e il nome della sua stanza nelle mappe.
- **Test**: da una fila all'altra si scambia una sola coppia vicina; ogni corsia suona una volta per fila; una corda tirata non ferisce; ogni corda vale una volta sola; tre diverse aprono la finestra, due no; le Voci non tirano; nel *Rumore* mai due corsie vicine; mai più di due accese; le buche nascono solo al cambio 2; il *Richiamo* non ferisce, e la marcia si sente solo se la Fanfara è stata battuta; dopo cambi e morte non resta niente che ferisce.
- **Prestazioni**: fotogrammi misurati con 5 Voci, durante *Giro doppio* e *Ondate*.

### Testi

| Dove | Italiano | Inglese |
|---|---|---|
| Banner fase 3 | PIAZZA VUOTA | EMPTY SQUARE |

Il codex è quello proposto nella storia e arriva con gli altri testi del livello. Le battute della Campanara restano come sono.

### Che cosa è diverso dalla storia approvata

1. **Le corde da tirare** sono un'aggiunta: senza, imparare l'ordine serviva solo a schivare, e bastava guardare il pavimento.
2. **Le bandierine numerate** dicono l'ordine: così non serve ricordarlo a orecchio.
3. **Le campane cadute aprono le buche al cambio 2**, non subito: in fase 2 servono per le *Ondate*.
4. ***Barcollo*** è una mossa in più: dà alla fase 2 un attacco del corpo e una finestra per tutti.
5. **Alla morte le luminarie si riaccendono** una volta sola.

### Domande

1. **Le corde**: tre corde diverse al momento giusto lo fermano. Proposta: **sì**. L'alternativa è lasciare le corsie solo da schivare, con la finestra in fondo a ogni *Giro*.
2. **Le bandierine**: mostrano già la fila intera, coi numeri. Proposta: **sì**. L'alternativa è mostrarle solo alla prima fila, e poi contare a memoria gli scambi: più difficile.

### Come è venuto in gioco

- **Approvate** le due proposte delle domande qui sopra: le corde si tirano, e le bandierine mostrano sempre la fila intera.
- **Vita 55000** in gioco (100000 nei dati). Col bot, su 6 scontri tutti vinti: 50–121 s, **mediana 70**. Il bot non tira mai le corde e prende danno quasi solo dalle *Ondate*.
- **Ogni corda vale una volta per attacco**: restare sotto la stessa non basta ad aprire la finestra.
- **Le campane dondolano davvero**: ognuna è un pendolo a sé, si tira indietro mentre la sua corsia avvisa e scatta quando suona. Lo stesso le due a terra, prima di un'*Ondata*.
- **Il suono scende lungo la corsia**: quando la riga arriva in fondo, la corsia colpisce. Se tieni la corda giusta, la corsia diventa azzurra.
- **Le bandierine**: una freccia piena indica la campana che tocca, una vuota la seconda voce del *Giro doppio*; un punto azzurro segna quelle che hai tirato.
- **Il sole dipinto** in cima al castello cambia faccia con le fasi.
- **Resta fra y 130 e 172**: più in alto finiva dietro le bandierine. Nasce a 112, lontano dalla porta, e scende zoppicando.
- **All'addio** si sposta dal posto della banda, così il passaggio resta libero; rientrando lo si trova seduto.
- **Golden**: cambia solo il nome della sua stanza nelle mappe. Nessuna partita registrata lo incontra: lo coprono i suoi 16 test.
- **Prestazioni** con 5 Voci: mediana 2,4–2,8 ms, 99% entro 4,2 ms, picco 8,5 ms.

## 24. Scheda: il Silenzio (approvata, in gioco)

Boss finale, 3 fasi, 90–120 s. Storia approvata in `storia-e-boss.md` §6, stile in `silenzio-art.md` §6 e §7. È il boss della **nota tenuta**: una sola linea di luce, e il tempo che le serve per passare.

Oggi (`boss-shots/silenzio/prima.png`) è un occhio che fluttua per la stanza, con attacchi presi dagli altri boss.

### Concetto

Una nota tenuta così a lungo da non lasciare più spazio a nessuna risposta. Non odia nessuno e non ti insegue: **non sa lasciarsi andare**. Contro di lui non serve correre. Serve fermarsi nel punto giusto e aspettare.

**Figura**: un coro intero in controluce, due file, bocche aperte. In mezzo una figura più grande, senza volto. **Nessuno si muove, mai.** Si muove solo la linea.

**Palette**: nero, polvere di gesso, osso. La nota è `#fffaf0`. Rosa solo quando ferisce, azzurro solo ciò che è tuo.

### La regola dello scontro: lascia posto alla tua eco

La linea ha un **varco**, segnato da due stanghette color osso, che scorre piano. Passare nel varco basta per salvarsi. Per **rispondere** serve di più:

- quando la linea ti raggiunge, devono stare nel varco **sia tu sia la tua orma**, cioè il punto dov'eri due battute fa;
- quindi non vale entrarci all'ultimo momento: bisogna capire dove sarà il varco, andarci prima e **aspettare**;
- ogni risposta accende un puntino azzurro sopra la figura centrale. **Con tre, la nota si spezza**: la mossa si interrompe e per 120 tick non succede niente. È la finestra;
- i puntini restano fra una mossa e l'altra e si azzerano solo quando la nota si spezza o cambia la fase.

L'orma è il segno di gesso che i passi lasciano già nella Soglia: due battute, lo stesso ritardo delle tue Voci. Se hai Voci, la prima sta proprio lì.

Attraversare la linea con lo scatto non fa male, ma **non è una risposta**. Chi non vuole giocare con le orme può vincere così.

### Scenografia

Stanza dedicata `boss_silenzio`. Pianta: `boss-shots/silenzio/pianta.png`. Da sinistra: *Linea* (fase 1), *Ombra* (fase 2), *Punto coronato* (fase 3). Bianco tu, cerchietto osso la tua orma.

| Pezzo | Dove | Che cosa fa |
|---|---|---|
| **Il coro** | y da 22 a 86, tutta la larghezza | due file di figure ferme; al centro lui |
| **Il bordo del coro** | y 92 | da lì in su non si cammina; il pavimento va da y 92 a 254 |
| **La nota** | ferma ai piedi del coro o in fondo alla stanza | tra una mossa e l'altra è spenta di rosa e non ferisce |
| **I tre puntini** | sopra la figura centrale | le risposte |
| **I righi del bordo** | attorno alla stanza | quello bianco qui manca: è la linea |

- **Tutto il coro è lui**: colpire una figura qualsiasi, in qualunque punto della fila, gli toglie vita. Così il varco può portarti da un capo all'altro senza farti smettere di colpire, anche con le armi corte.
- **Il coro racconta la vita**: le bocche si chiudono dai lati verso il centro. La barra resta.
- **Due figure hanno la sagoma di qualcuno che conosci**, scelte dal seme della partita. Solo racconto.
- Nessun pilastro, nessuna pozza, nessuna buca.

### Fasi

| | Fase 1 — *La nota tenuta* | Fase 2 — *Nessuna eco* | Fase 3 — *L'ultimo suono* |
|---|---|---|---|
| Vita | 100% → 66% | 66% → 33% | 33% → 0 |
| Il coro | canta tutto | tace la fila dietro | restano poche bocche attorno a lui |
| Chiarore dietro | pieno | metà | un filo |
| La nota | da muro a muro | da muro a muro | si accorcia |
| Pausa tra attacchi | 56 tick | 46 | 60: rallenta, non accelera |

### Move set

**Fase 1 — La nota tenuta** (ciclo fisso: *Piega*, *Linea*, *Corona*)

1. **Piega** (**nuovo**: `bend`) — la linea sta in verticale e **ondeggia**. *Colpo*: tre passate, da un fianco all'altro, 120 px/s. Varco 52 px che scorre a 24 px/s. *Telegrafo*: 50 tick, il bordo si accende di rosa e le stanghette sono già al loro posto. Danno 20. È la più facile: insegna la regola.
2. **Linea** (**nuovo**: `drone`) — la linea è orizzontale. *Colpo*: tre passate, su e giù, 70 px/s. Varco 60 px che scorre a 50 px/s e rimbalza ai muri. *Telegrafo*: 48 tick. Danno 20.
3. **Corona** (**nuovo**: `crown`) — la linea si chiude in un **anello attorno a te**, raggio 130, e si stringe a 46 px/s. Il varco gira piano. *Colpo*: due anelli. *Telegrafo*: 44 tick. Danno 20.
   - **Finestra per tutti**: dopo il secondo anello, 70 tick.

**Cambio 1 — «Nessuna eco»** (150 tick, invulnerabile). La fila dietro chiude la bocca, una figura alla volta, dai lati al centro. Il chiarore cala. Per due battute anche le tue Voci diventano nere, poi tornano. Banner **NESSUNA ECO** (c'è già).

**Fase 2 — Nessuna eco** (ciclo fisso: *Ombra*, *Linea*, *Quattro ricordi*)

4. **Ombra** (**nuovo**: `shade`) — la tua prima Voce diventa nera e **ripete i tuoi gesti contro di te** per 240 tick. *Colpo*: per ogni tuo attacco di due battute fa tira una riga lunga 150 px verso di te, al massimo una ogni 45 tick. *Telegrafo*: 30 tick, la riga è già disegnata e non si sposta più. Danno 16.
   - Basta un passo di lato. Chi scappa **in linea retta** resta sulla riga.
   - **Tre colpi e la Voce è libera**, subito. Le altre Voci continuano a cantare. Se ne hai una sola, l'*Ombra* dura la metà: 120 tick.
5. **Linea** — come in fase 1, più svelta: 75 px/s, varco 52 px che scorre a 60 px/s.
6. **Quattro ricordi** (**nuovo**: `memories`) — la linea prende la forma dei quattro livelli, nell'ordine in cui li hai attraversati, uno ogni 90 tick. *Telegrafo*: 44 tick. Danno 18.
   - **Navata**: un'onda attraversa la stanza, con un varco.
   - **Canneto**: la linea si spezza in cinque canne verticali che cadono a colonne.
   - **Biblioteca**: si chiude in un cerchio attorno a te. Non ferisce: dentro, le Voci tacciono per 4 battute.
   - **Campanile**: un anello si allarga dal centro. Si attraversa con lo scatto.
   - **Finestra**: 90 tick dopo l'ultimo.

**Cambio 2 — «L'ultimo suono»** (180 tick, invulnerabile). Tacciono quasi tutti. La linea si stacca dai muri e si accorcia. I righi del bordo smettono di respirare. Banner **L'ULTIMO SUONO** (c'è già).

**Fase 3 — L'ultimo suono** (ciclo fisso: *Punto coronato*, *Riga corta*, *Respiro*)

7. **Punto coronato** (**nuovo**: `fermata`) — una linea svelta, 95 px/s, col varco **in un punto qualunque**, e una *Corona* a metà. *Telegrafo*: 48 tick. Quando la linea è a 44 px da te **si ferma tutto**: linea, anello, proiettili. In alto appare il segno della corona. Per **tre battute** vi muovete solo tu e le tue Voci, e puoi continuare a colpire. Due volte. Danno 22.
   - Da ferma la linea perde il rosa e **non ferisce**: si può anche attraversare, ma allora non è una risposta.
   - L'ultima battuta il segno lampeggia, poi riparte.
8. **Riga corta** (`drone`, corta) — la nota è lunga 180 px, senza varco. Tre passate, da tre lati diversi, puntate su di te. Ci si gira attorno. *Telegrafo*: 48 tick. Danno 20. Vale come risposta schivarla **senza scatto** ed essere fermi quando passa.
9. **Respiro** — nessun colpo. Il coro prende fiato per la prima volta da secoli, e non riattacca subito. **Finestra**: 110 tick.

**Fine** (300 tick). Niente esplosione. L'ultima bocca resta aperta e la linea torna lunga, da muro a muro, **senza rosa**. Scende piano lungo tutta la stanza, ti passa attraverso e non fa niente. Quando arriva in fondo si spegne, e per un momento non c'è nessun suono. Il giocatore può muoversi, ma non deve fare niente: è la battuta dell'Eco, «lo ascolterai fino alla fine».
- Se tocca alla Prima Voce, arriva dopo questo momento. Se no, si passa all'epilogo.

### Regole di tutti i boss, qui

- **Senza Voci** (Solista): la regola dell'orma vale uguale, perché l'orma è sua. L'*Ombra* nasce dal nulla, nera, e fa i suoi gesti.
- **Mai solo a orecchio**: ogni preavviso è il bordo rosa della linea. I puntini si distinguono anche per forma: pieni o vuoti.
- **C'è sempre dove andare**: nelle mosse col varco nasce sempre a meno di 110 px da dove la linea ti incontrerà. L'unica eccezione è il *Punto coronato*, che infatti ti dà tre battute.
- **Mai tutte le Voci spente per più di 4 battute.**
- **Niente evocazioni**: dentro la stanza ci siete solo tu e lui.
- **La reliquia che ferma il tempo** ferma anche la linea, e da ferma non ferisce.
- **Al cambio di fase e alla fine** spariscono linee, anelli, ombra e cerchi muti.
- **Zona dei colpi**: larga quanto la fila, bassa: circa `[196, 24]`, base a y 80.
- **Da capo**: al giro dopo è lo stesso scontro, senza Prima Voce, come oggi.

### Spazi e tempi (provati con uno script sulla pianta)

Colpi presi e risposte date in media, 250 prove per caso. Fra parentesi quante passate ha la mossa.

| Chi gioca | *Piega* (3) | *Linea* (3) | *Corona* (2) | *Linea*, fase 2 (3) |
|---|---|---|---|---|
| Sta fermo | 2,9 — 0,1 | 3,0 — 0 | 1,3 — 0,7 | 3,0 — 0 |
| Si muove a caso | 2,1 — 0,6 | 2,9 — 0 | 2,2 — 0,1 | 2,9 — 0 |
| Attraversa con lo scatto | 0 — 0 | 0 — 0 | 0,5 — 0 | 0 — 0 |
| Insegue il varco | 0 — 2,7 | 0 — **0,7** | 0 — 0 | 0 — 0,6 |
| Va dove sarà, ma sbaglia una volta su tre | 0 — 2,4 | 1,0 — 1,5 | 0,6 — 1,4 | 1,0 — 1,4 |
| Va dove sarà e aspetta | 0 — 2,7 | 0 — **2,3** | 0 — **2,0** | 0 — 2,2 |

- **Aspettare paga**: chi insegue il varco si salva, ma dà circa 3 risposte a giro, quasi tutte con la *Piega*. Chi ci va prima e aspetta ne dà circa 7, cioè più del doppio delle finestre.
- **La distanza del varco** nasce da questa prova: quando poteva comparire ovunque, anche chi giocava bene prendeva 0,6 colpi ogni *Linea*, perché a piedi non ci arrivava.
- ***Punto coronato***: senza la pausa chi gioca bene prende 0,7 colpi su 2 e dà 0,6 risposte; con la pausa 0,15 e 1,6. La pausa serve davvero.
- ***Ombra***: chi colpisce da fermo prende tutti e 5 i colpi. Chi fa un passo di lato quando vede la riga ne prende 0,1, chi gira in tondo nessuno.
- Non provati qui: *Quattro ricordi*, *Riga corta* e la *Corona* insieme alla linea ferma. Si ricontrollano nel gioco.

### Pose e animazioni (Aseprite, Lua)

- **Il coro**: sei sagome diverse, due file, bocca aperta, bocca che si chiude (4 f), chiusa. Più le sagome dei personaggi del Sagrato.
- **La figura centrale**: 64×80, `ferma`, `bocca` (4 f), `respiro` (8 f, si alzano solo le spalle: è l'unico movimento, e solo in fase 3), `tace` (6 f).
- **Il chiarore** dietro: tre intensità.
- **La linea** la disegna la vista: anima bianca, tremito di un pixel, bordo rosa che si accende e si spegne. Quando il coro è colpito **trema lei**, e la figura colpita si schiarisce sul bordo.
- **Pezzi**: stanghette del varco, puntini, segno della corona, orma, Voce nera (ricavata dalle Voci di ogni personaggio, come i nemici sbiaditi).
- File nuovi `art/aseprite/silenzio_boss.lua` e `silenzio_room.lua`.

### Suono

Il coro tiene una nota sola, bassa, che cala di volume a ogni bocca che si chiude. Durante il *Punto coronato* si ferma anche la musica. Alla fine resta la nota da sola, poi niente per una battuta.

### Numeri

- **Vita**: oggi 30000 in gioco (75000 nei dati). Misurata col bot su 13 scontri, tutti vinti, cade in **18–96 s, mediana 47**. Punto di partenza **65000** in gioco (circa 162000 nei dati), poi si tara fra 90 e 120 s.
- **Danni**: quelli scritti sopra, moltiplicatore 1 invece di 1,4.

### Cosa cambia nel codice

- **File nuovo** `sim/silenzio.gd`: linea, varco, orma, risposte, ombra, pausa.
- **Verbi** nuovi `drone`, `bend`, `crown`, `shade`, `memories`, `fermata`. Nella storia il primo si chiamava `line`, ma quel nome ora è del Palinsesto.
- **L'orma** legge il registro dei tuoi passi che serve già alle Voci.
- **Il bordo del coro** alza il limite della stanza a y 92. Va controllato con porte, Voci riflesse e bot.
- **La mira automatica** (Muta, bot) deve puntare la figura **più vicina**, non il centro: con una fila larga 400 px, mirare al centro farebbe andare a vuoto le armi corte.
- **La porta**: nessuna modifica, la mappa fa già entrare solo dal basso o dai lati.
- **Vista** in `view/silenzio_view.gd`; dati in `bosses_gd.json`, stanza in `rooms_gd.json`.
- **Golden**: strada A. Cambiano le partite che arrivano in fondo; le mappe no.
- **Test**: il varco è sempre raggiungibile a piedi; senza orma nel varco niente risposta, con lo scatto nemmeno; tre risposte spezzano la nota; i puntini restano fra una mossa e l'altra; ferma non ferisce; colpire un capo della fila toglie vita; l'ombra si libera con tre colpi e dura al massimo 240 tick, 120 con una Voce sola, e funziona anche senza Voci; mai tutte le Voci zitte oltre 4 battute; dopo cambi e fine non resta niente che ferisce; nei 300 tick finali non si può morire; la Prima Voce arriva solo quando deve.
- **Prestazioni**: fotogrammi misurati con 5 Voci, durante *Corona* con linea e al cambio di fase.

### Testi

I due banner ci sono già. Codex, consigli e battute si ricontrollano al passo dei testi. *Eco che spiega la regola*: oggi nessuno la dice; propongo una sua battuta dopo una sconfitta, insieme agli altri testi.

### Che cosa è diverso dalla storia approvata

1. **La risposta** (tu e la tua orma nel varco) è un'aggiunta: nella storia la linea si schivava soltanto.
2. ***Piega*** e ***Corona*** erano mosse di altri boss (`melisma`, `held`), fatte di proiettili. Qui sono la stessa linea.
3. **I quattro ricordi sono fatti con la linea**, in grigio. Così vale anche la guida, che nella stanza finale non vuole ricordi a colori.
4. **L'*Ombra* tira righe** invece di copiare i colpi veri: così si legge allo stesso modo con tutti e quattro gli Strumenti.
5. ***Respiro*** è una mossa in più: dà alla fase 3 una finestra per tutti.
6. **Niente evocazioni**, che oggi ci sono. Il foglio sbiadito del Rintocco resta senza uso.

### Domande

1. **La risposta**: si spezza la nota aspettando fermi nel varco, tu e la tua orma. Proposta: **sì**. L'alternativa è la linea solo da schivare, con una finestra fissa a fine mossa: più semplice, ma meno legata alle Voci.
2. **Tutto il coro è colpibile**, non solo la figura al centro. Proposta: **sì**. L'alternativa è colpire solo il centro: più classico, ma con le armi corte bisogna scegliere fra il varco e i colpi.

### Come è venuto in gioco

- **Approvate** le due proposte delle domande qui sopra: la risposta con l'orma, e tutto il coro colpibile.
- **Vita 72000** in gioco (180000 nei dati). Col bot, su 18 scontri tutti vinti: 40–187 s, **mediana 93**. Le partite brevi sono quelle con Strumento e reliquie molto forti, quella da 187 è senza Voci. Il bot prende pochissimi colpi: quanto sia difficile per una persona va provato giocando.
- **I puntini stanno sul petto** della figura centrale: sopra la testa non c'era posto.
- **La linea risponde col colore**: quando tu e la tua orma siete tutti e due nel varco, le stanghette e i capi diventano azzurri.
- **Le sagome del Sagrato** sono cinque: Maestro, Liutaio, Custode, Archivista, Campanara. Senza Eco, che non ha una figura sua.
- ***Corona***: il centro esatto non conta come varco, altrimenti restare fermi bastava sempre.
- ***Riga corta***: in verticale è lunga 92 px invece di 180, perché il pavimento è alto solo 162 e non ci si girava attorno.
- **Non si stordisce**: con certe reliquie lo stordimento si rinnovava a ogni tick, e il boss moriva senza aver mai mosso la linea. Gli stati restano per le reliquie che li contano. Gli altri boss, dal 2026-12-27, si fermano una volta e poi hanno **quattro battute libere** (`StatusSys.BOSS_STUN_REST`, 120 tick): lo stato resta attivo, ma non li ferma. Col bot, tre Voci e gli oggetti a percussione, il tempo passato fermi scende dall'83% al 13%.
- **Durante la fine le porte sono chiuse**, anche nel disegno: uscendo, la Prima Voce nasceva nella stanza sbagliata.
- **Niente `silenzio_room.lua`**: la stanza è la pagina della Soglia, spoglia, disegnata da `silenzio_env.gd`.
- **Golden**: cambiano solo le quattro partite che arrivano in fondo, e solo dall'ultima stanza. Mappe e build uguali. 19 test suoi.
- **Prestazioni** con 5 Voci: mediana 1,6–2,0 ms, 99% entro 2,7 ms, picco isolato 10 ms.
- **Da provare a orecchio**: la nota del coro che cala e la musica che si ferma nel *Punto coronato*.
- **Testi** in gioco: codex e tre battute dell'Eco dopo la prima sconfitta (la regola), due dopo la seconda (*Ombra* e *Punto coronato*).

---

## 25. Scheda: la Prima Voce (approvata, in gioco)

Boss del finale vero, 3 fasi, 70–90 s. Storia approvata in `storia-e-boss.md` §6, stile in `silenzio-art.md` §6 e §7. È il boss del **canone**: tutto quello che fa lo hai già fatto tu.

Oggi (`boss-shots/prima_voce/prima.png`) è una bambina bionda nella stanza vuota, con mosse prese dagli altri boss. Non si capisce che sei tu.

### Concetto

Sei tu, prima della nota. Non è un nemico: canta una frase e vuole sapere se stavolta **risponderai**. Il Silenzio non si muoveva e chiedeva di aspettare; lei si muove come te e chiede di farti avanti.

**Figura**: la Corifea ragazza. Stessa veste e stesso cappuccio, più piccola, i colori più pieni del gioco. È sempre la Corifea, chiunque tu stia giocando. Usa le tue pose, il tuo passo e il tuo scatto. Niente arma in mano: gli Strumenti sono di luce.

**Palette**: blu e oro pieni. Oro `#ffcf5c` ciò che è suo, azzurro ciò che è tuo, rosa solo quando ferisce.

### La regola dello scontro: rispondi

Ogni tanto lascia in aria una **nota accesa**, dorata, con un cerchio che le si stringe attorno.

- Colpiscila **prima che il cerchio si chiuda** (due battute): è la **risposta**. La nota diventa azzurra, lei si ferma ad ascoltare e si apre la finestra.
- Vale qualunque colpo di Strumento, tuo o di una tua Voce, da vicino o da lontano. Gli effetti automatici delle reliquie non contano.
- Se non rispondi non vieni punito: la nota si spegne e lei continua.
- Nelle fasi 1 e 2 c'è una nota a fine giro, per imparare. Nella fase 3 è il cuore dello scontro.

Dopo la risposta, anche la tua Voce tocca la nota, due battute dopo: il canone si chiude. È solo da vedere.

### Scenografia

La stanza è quella del Silenzio, svuotata: niente coro, si cammina dappertutto. **Il luogo torna una fase alla volta.** Prova: `boss-shots/prima_voce/pianta.png`, da sinistra *Diapason*, *Il tuo passo*, *Chiamata*.

| Fase | Il luogo |
|---|---|
| 1 | pagina nera; attorno a lei un cerchio di pavimento della Navata, a colori, che la segue |
| 2 | il cerchio lascia una scia dove passa: siccome passa dove sei passata tu, a colori torna **la tua strada** |
| 3 | la Navata intera, **prima della piena**: rosone acceso, la sua luce a terra, acqua bassa e ferma |

- L'acqua è solo da vedere: non rallenta. Nessun pilastro, nessuna buca.
- La luce del rosone a terra resta tenue, così i colpi si leggono.

### Fasi

| | Fase 1 — *Prima strofa* | Fase 2 — *Due battute dietro* | Fase 3 — *Rispondi* |
|---|---|---|---|
| Vita | 100% → 66% | 66% → 33% | 33% → 0 |
| Con chi canta | da sola | una sua Voce, due battute dietro | due sue Voci |
| Pausa tra attacchi | 44 tick | 40 | 48 |

**Le sue Voci** rifanno le sue mosse dallo stesso punto, due battute dopo. Il segno resta a terra da subito: sai già dove colpiranno. Sono **solo contorno**, dorato, mentre le tue sono piene. Serve perché la tua quarta Voce è dorata anche lei. Non si possono colpire e il loro danno è 10.

### Move set

**Fase 1 — Prima strofa** (i quattro Strumenti, *Riflesso*, nota). Comincia dallo **Strumento che stai usando tu**, poi gli altri nell'ordine.

1. **Diapason** (**nuovo**: `fork`) — ti scatta vicino e dà tre colpi, inseguendoti di un passo fra l'uno e l'altro. *Telegrafo*: lo spicchio a terra, 44 tick il primo, 40 il secondo, 50 il terzo. Raggio 40, il terzo 50 e più largo. Danno 14, 14, 22.
2. **Arpa** (**nuovo**: `harp`) — cinque note ti cadono attorno a ventaglio, **restano** due battute, poi esplodono insieme. Due volte. *Telegrafo*: 60 tick, cerchi da 22 px. Danno 16.
3. **Campane** (`toll`, adattato) — pianta tre campane attorno a te, poi le suona **una per battuta**, nell'ordine in cui le ha piantate. *Telegrafo*: 60, 90 e 120 tick, cerchi da 44 px. Danno 16.
4. **Metronomo** (`beam`, a battiti) — un raggio lungo 220 px ti cerca per cinque battute e ferisce **solo sul battito**. *Telegrafo*: 22 tick prima il raggio si ferma e si accende di rosa. Danno 14.
5. **Riflesso** (`mirror`, rifatto) — per 150 tick sta dall'altra parte della stanza e fa i tuoi passi, allo specchio. Ogni 45 tick manda tre note. *Telegrafo*: 24 tick. Danno 12. Più ti avvicini all'asse, più si avvicina lei: è il momento buono per colpirla.
   - **Nota**: poi lascia la nota accesa. *Risposta*: finestra di 90 tick.

**Cambio 1 — «Due battute dietro»** (150 tick, invulnerabile). Si gira. Alle sue spalle il suo gesto si ripete da solo, due battute dopo: è la sua Voce. Banner **DUE BATTUTE DIETRO** (c'è già).

**Fase 2 — Due battute dietro** (*Strumento*, *Il tuo passo*, *Strumento*, *Riflesso*, nota). Gli Strumenti continuano il giro e la sua Voce li ripete.

6. **Il tuo passo** (**nuovo**: `follow`) — entra nel punto dov'eri due battute fa e **rifà la tua strada**, con la sua Voce dietro. *Colpo*: chi tocchi lungo la strada, raggio 14, per 240 tick. *Telegrafo*: 60 tick, la strada è segnata d'oro a terra. Danno 16.
   - Basta non fermarsi e **non tornare sui propri passi**.
   - Lei è sempre due battute dietro di te: colpirla vuol dire tornare indietro al momento giusto, di lato alla strada.

**Cambio 2 — «Rispondi»** (180 tick, invulnerabile). Alza la testa. Il colore corre fuori dalla scia, prende il pavimento, poi i muri, e il rosone si accende uno spicchio alla volta. Banner **RISPONDI** (c'è già).

**Fase 3 — Rispondi** (*Chiamata*, *Quattro parti*, *Chiamata*, *Il tuo passo*)

7. **Chiamata** (**nuovo**: `call`) — ferma, canta una strofa: tre onde, una per battuta, 110 px/s, con un varco sempre nella stessa direzione. **La nota è accesa proprio nel varco**, a 66 px da lei: dove lascia posto, lì aspetta la risposta. *Telegrafo*: 40 tick, varco e nota si vedono già, spenti. Danno 16.
   - *Se rispondi*: smette, abbassa le mani. **Finestra: 150 tick.**
   - *Se non rispondi*: la frase continua con un'altra strofa, da un'altra parte. Al massimo tre, poi 50 tick di pausa.
8. **Quattro parti** (**nuovo**: `quartet`) — i quattro Strumenti in canone, uno ogni due battute, in ordine sempre diverso. Due li suona lei, due le sue Voci. Qui le Voci non ripetono altro. Danno 14.

**Fine** (300 tick). Non muore. Abbassa le mani e ti viene accanto, piano. Si mette dietro di te e **rifà il tuo gesto, due battute dopo**. L'oro sfuma nell'azzurro: è una delle tue Voci. Se stai ferma, resta lì ad aspettare. Poi l'epilogo. Niente la ferisce, niente ti ferisce, le porte restano chiuse. È solo racconto: non dà una Voce da usare.

### Regole di tutti i boss, qui

- **Senza Voci** (Solista): nulla cambia. Risposta e strada sono tue.
- **Mai solo a orecchio**: la nota si legge dal cerchio che si stringe, le mosse dai segni a terra.
- **C'è sempre dove andare**: ogni mossa si evita camminando.
- **Niente evocazioni, niente zone mute, niente buche**, che oggi ci sono: tolgono proprio le cose di cui lei parla.
- **Non si stordisce**, come il Silenzio e per lo stesso motivo.
- **La reliquia che ferma il tempo** ferma anche lei, le sue Voci e il cerchio della nota.
- **Al cambio di fase e alla fine** sparisce tutto ciò che ferisce, note comprese.
- **Zona dei colpi**: sul busto, circa `[7, 14]`.
- **Da capo**: al giro dopo non torna, come oggi.

### Spazi e tempi (provati con uno script)

Colpi presi in media per mossa, 60 prove per caso. «Legge» cammina soltanto e reagisce dopo 16 tick.

| Mossa | Sta fermo | Si muove a caso | Gira in tondo | Legge |
|---|---|---|---|---|
| *Diapason* da sola / con una Voce / con due | 3,0 / 4,0 / 5,0 | 0,3 / 0,5 / 0,7 | 0,1 / 0,2 / 0,2 | 0 / 0 / 0 |
| *Arpa* | 2,0 / 3,0 / 4,0 | 0,6 / 0,9 / 1,2 | 0,3 / 0,5 / 0,5 | 0 / 0 / 0 |
| *Campane* | 2,0 / 3,0 / 4,0 | 0,2 / 0,6 / 0,8 | 0,3 / 0,5 / 0,8 | 0 / 0 / 0 |
| *Metronomo* | 3,0 / 4,0 / 5,0 | 0,8 / 1,0 / 1,3 | 0,8 / 1,0 / 1,1 | 0 / 0 / 0 |
| *Il tuo passo* | 5,0 / 5,0 / 5,0 | 0,8 / 0,9 / 1,0 | 0,1 / 0,1 / 0,1 | 0 / 0 / 0 |
| *Quattro parti* | 5,6 | 1,9 | 1,1 | 0,1 |

***Chiamata***, 400 prove, una strofa: fermo 2,0 colpi e nessuna risposta; a caso 1,7 colpi e 14% di risposte; chi va nel varco 0 colpi e **100%** di risposte.

- **«Legge» è perfetto**: dice che una strada c'è sempre, non quanto sia facile trovarla. Una persona sta fra «legge» e «a caso».
- **I tempi vengono da qui**: con i primi avvisi (30 tick per *Diapason*, 14 per *Metronomo*) camminando non sempre ci si salvava.
- Non provati: *Riflesso*, e i colpi presi mentre si attacca. Si ricontrollano nel gioco.

### Pose e animazioni (Aseprite, Lua)

- **Lei**: ricavata dai fogli della Corifea (`heroes.lua`), 2 px più bassa, colori pieni. Così passo, scatto e colpi sono davvero i tuoi. Pose sue: `canta` (4 f), `ascolta` (4 f, mani basse), `si gira` (5 f), `alza la testa` (4 f), `abbassa le mani` (6 f).
- **Strumenti di luce**: diapason, arpa, campana, metronomo, solo luce dorata.
- **La nota**: spenta, accesa, azzurra; il cerchio lo disegna la vista.
- **La Navata di prima**: la stanza vuota prende già la pelle della Navata, provato in gioco. Di nuovo: rosone, la sua luce a terra, riflessi d'acqua ferma. Si toglie l'edera.
- File nuovo `art/aseprite/prima_voce.lua`, più i pezzi della Navata in `silenzio_env.lua`.

### Suono

Fase 1: una voce sola. Fase 2: la stessa melodia, due battute dopo. Fase 3: si aggiunge il tema della Navata. Ogni risposta completa l'accordo. Alla fine l'ultima nota la canti tu, e lei la ripete.

### Numeri

- **Vita**: oggi 16800 in gioco (42000 nei dati). Col bot, su 16 scontri tutti vinti: 8–63 s, **mediana 35**. Punto di partenza **38000** in gioco (95000 nei dati), poi si tara fra 70 e 90 s.
- **Danni**: quelli scritti sopra, moltiplicatore 1 invece di 1,25.
- **I due scontri di fila** passano da circa 130 s (Silenzio nuovo più lei com'è oggi) a circa 175 s. Per questo la domanda 2.

### Cosa cambia nel codice

- **File nuovo** `sim/prima_voce.gd`: Strumenti, sue Voci, strada, nota, frase.
- **Verbi** nuovi `fork`, `harp`, `follow`, `call`, `quartet`; `toll`, `beam` e `mirror` in versione sua, senza toccare quelli degli altri boss.
- **La strada** legge il registro dei passi che serve già alle Voci e alla risposta del Silenzio.
- **La nota** è un bersaglio fra i nemici, come il libro del Gran Bibliotecario. La mira automatica la sceglie solo mentre è accesa.
- **Vista** in `view/prima_voce_view.gd`; la stanza che cambia in `view/silenzio_env.gd`, che nella fase 3 passa la mano a `navata_env.gd`.
- **Le tue Voci** a volte passano nella stessa strada: vanno disegnate sopra le sue.
- **Golden**: strada A. Cambiano solo le partite che arrivano fino a lei; mappe uguali.
- **Test**: ogni segno a terra corrisponde al colpo; le sue Voci colpiscono 60 tick dopo nello stesso punto; la strada è la tua di due battute fa; la nota si prende solo mentre è accesa, anche con una Voce, non con le reliquie; la risposta ferma la frase, senza risposta al massimo tre strofe; il giro comincia dal tuo Strumento; funziona senza Voci; niente ferisce dopo cambi e fine; nei 300 tick finali non si muore e non si esce; finale vero segnato una volta sola.
- **Prestazioni**: fotogrammi misurati con 5 Voci, in *Quattro parti* e durante il ritorno della Navata, che ridisegna tutta la stanza.

### Testi

I tre banner ci sono già. Codex ed epilogo dicono già quello che succede qui. Consigli e battute si ricontrollano al passo dei testi.

### Che cosa è diverso dalla storia approvata

1. **La nota accesa c'è anche nelle fasi 1 e 2**, una a giro: così nella fase 3 sai già che cosa farne.
2. **Il giro comincia dal tuo Strumento**: il primo gesto che le vedi fare è il tuo.
3. **La nota sta nel varco della frase**: schivare e rispondere sono lo stesso movimento.
4. ***Quattro parti*** è una mossa in più: nella fase 3 la storia aveva solo la *Chiamata*.
5. **Le sue Voci sono solo contorno**, per non confonderle con la tua quarta Voce.

### Domande

1. **La nota accesa**: basta colpirla entro due battute, senza dover centrare il tempo esatto. Proposta: **sì**. L'alternativa è doverla colpire sul battito: più musicale, ma ingiusto con Arpa e Campane, che colpiscono in ritardo.
2. **Un respiro fra i due scontri**: quando lei arriva, riprendi **un terzo della vita massima**. Proposta: **sì**. L'alternativa è niente cura, come oggi: più teso, ma i due scontri di fila ora sono più lunghi.

### Come è venuto in gioco

- **Approvate** le due proposte delle domande qui sopra: la nota vale per tutte e due le battute, e al suo arrivo riprendi un terzo della vita massima.
- **Vita 46000** in gioco (115000 nei dati). Coi 38000 della scheda la mediana era 64 s. Ora, su 15 scontri col bot tutti vinti: 34–163 s, **mediana 78**. I più lunghi sono con l'Arpa e senza Voci. Il bot prende pochi colpi: quanto sia difficile per una persona va provato giocando.
- **I colpi sono segni, non proiettili** (solo le note del *Riflesso* volano): ogni segno ha il suo conto alla rovescia, e la copia delle sue Voci nasce insieme a lui con 60 tick in più. Così ripetono sempre lo stesso colpo nello stesso punto.
- **Verbi con un nome proprio** (`chime`, `pulse`, `reflect`, `offer`) invece di `toll`, `beam` e `mirror`, che sono di altri boss.
- **La nota non nasce mai addosso a te**: se sei troppo vicino si sposta di lato.
- **La Navata che torna** è un'immagine sola, `silenzio_navata.png`: pavimento e pareti fotografati dal gioco senza edera (`art/aseprite/src/navata_vuota.png`), con sopra rosone, luce e acqua ferma. Si scopre con lo stesso bordo di polvere dei ricordi della Soglia. Quindi non si passa la mano a `navata_env.gd`.
- **Il tappeto è più scuro** di quello vero: acceso si confondeva col rosa dei colpi.
- **Le porte spariscono** quando la parete torna. Con la barra del boss il rosone si vede solo per metà; intero, alla fine.
- **La musica del livello tace**: canta lei. Una melodia di otto battute, la stessa due battute dopo nella fase 2, tre voci basse nella fase 3.
- **Non si stordisce**, come il Silenzio.
- **Golden** tutti uguali: nessuna delle partite registrate arriva fino a lei. 13 test suoi.
- **Prestazioni** con 5 Voci: *Quattro parti* mediana 2,6 ms, ritorno della Navata 2,2 ms, massimo 5 ms.
- **Da provare a orecchio**: melodia, ripetizione e accordo della risposta.
- **Testi** in gioco: codex e tre battute dell'Eco dopo una sconfitta con lei.
