# La Navata Allagata: guida di stile

Rifacciamo l'arte e le animazioni del primo bioma, la Navata Allagata (`navata` in `godot/data/json/biomes.json`), per portarla al livello dell'Organaro Annegato rifatto (`art/aseprite/organaro.lua`, `docs/plan/boss-shots/organaro/`). Questa guida fissa le regole per ambiente, nemici, mini-boss e boss del bioma, e varrà come base per gli altri tre biomi.

Riferimento di qualità: Enter the Gungeon, per quattro cose precise: **profondità** delle stanze (pareti alte, cornicioni, ombre portate), **oggetti di scena** densi e a tema, **luce** locale (candele, finestre, acqua che riflette) e **leggibilità** (personaggi e proiettili che si staccano sempre dal fondo). Da Gungeon non si prende nessun contenuto, personaggio o elemento grafico: forme, oggetti e nemici sono di CANONE (chiesa allagata, musica liturgica).

Stato: **guida approvata** (2026-12-19) con l'**opzione B**; **ambiente fatto** (§11). Prossimo: scheda dei nemici (passo 3), poi boss e mini-boss con la sessione dei boss (passo 4).

---

## 0. Da dove partiamo

| Cosa | Oggi | Dove |
|---|---|---|
| Schermo | 480×270, nessuna telecamera: la stanza è lo schermo | `world_view.gd` (`VIEW_W/H`) |
| Arena (collisioni) | x 16..464, y 22..254: la parete in alto ha solo **22 px**, ai lati 16, in basso 16 | `sim/sim_const.gd` |
| Eroi | corpo 16×19 (testa 11 righe, busto 5, gambe 3) in celle 22×23, contorno `#080a14`, 3 toni | `art/aseprite/heroes.lua` |
| Costumi | 5 slot sull'eroe + motes + aura, stessa griglia 22×23 | `art/aseprite/costume_defs.lua` |
| Nemici | 7 sagome a caratteri ricolorate per bioma, 12–22 px di larghezza, 12 fotogrammi (idle 4, move 4, windup 2, act 2) | `art/aseprite/enemies.lua` |
| Organaro | 64×64 in celle 80×72, sfere e cilindri ombreggiati a 5 toni con luce da in alto a sinistra, strato `fx` senza contorno | `art/aseprite/organaro.lua` |
| Pavimento | piastrelle 16×16 piatte in 4 tinte, griglia, 260 puntini e 12 crepe a caso, tutto disegnato da codice a ogni fotogramma | `world_view.gd` `_draw_floor` |
| Parete | una banda di 8 px con una riga chiara: niente altezza | `_draw_floor` |
| Pilastri | un solo sprite 24×36 per bioma, scalato col raggio | `_build_pillar` |
| Acqua | ellissi semitrasparenti; correnti a frecce; diluvio a righe | `_draw_water` |
| Porte | rettangolo con sbarre o colore pieno, icona sopra | `_draw_doors` |

Non esistono shader per pavimento e acqua (`godot/view/shaders/` non c'è): l'unico shader del progetto è `game/ui/palette.gdshader`. Li creeremo noi se servono (vedi §6).

Il problema, a colpo d'occhio (`boss-shots/organaro/1_preludio_principale.png`): l'Organaro ha volume, luce e dettaglio, la stanza attorno è una scacchiera piatta con quattro pilastri uguali. I nemici comuni sono sagome a blob, tutte simili, più piccole e più semplici dell'eroe.

---

## 1. Scala

Unità: **1 px di gioco**, nessun ridimensionamento degli sprite (niente `scale` diverso da 1, nemmeno per il raggio dei pilastri: ogni taglia ha il suo disegno). Il raggio di collisione della sim non cambia: lo sprite si disegna attorno a quello. I colpi del giocatore usano invece la **zona dei colpi**, che segue il busto (regola in `canneto-art.md`, «Zona dei colpi»).

| Categoria | Corpo disegnato | Cella | Rispetto all'eroe | Raggio sim |
|---|---|---|---|---|
| Eroe (non cambia) | 16×19 | 22×23 | — | 6 |
| Nemico piccolo (sordina, goccia, chierico, stonatore, corista) | 12–16 × 14–20 | 24×28 | più basso o uguale | 4–5 |
| Nemico medio (annegato, risacca, anguilla, cappellano) | 16–24 × 10–22 | 32×32 | uguale, mai più alto di 22 | 5–6 |
| Nemico pesante (basso, zampillo, mantice) | 22–28 × 20–26 | 40×36 | 1,3× | 7–9 |
| Mini-boss (sagrestano, cantoria) | 48×48 | 64×64 | 2,5× | come oggi |
| Boss maggiore (Organaro, Acquasantiera, Corale) | 64×64 | 80×72 | 3,3× | come oggi |
| Oggetti di scena alti (statue, candelabri, canne) | fino a 24×44 | — | fino a 2× | quello del pilastro |
| Piastrella | 16×16 | — | — | — |

Regole:
- **Nessun nemico comune è più alto dell'eroe di oltre 1,3×.** La sagoma dell'eroe deve restare la più "umana" e la più calda dello schermo.
- I piedi stanno sulla **penultima riga** della cella (come eroi e nemici di oggi), così `_blit` non cambia.
- Lo spazio libero in cima alla cella serve per salti, aureole, schizzi: almeno 5 px.
- I costumi dell'eroe non cambiano: la nuova scala dei nemici è pensata attorno al suo 16×19, non il contrario.

---

## 2. Palette

Una palette per il bioma, con **ruoli fissi** dei colori. Si parte da `biomes.json` (`palette`) e dai colori dell'Organaro.

| Ruolo | Rampa (scuro → chiaro) | Uso |
|---|---|---|
| Inchiostro | `#080a14` | contorni, ombre più scure, fessure |
| Pietra fredda | `#0d1122` `#151d35` `#1b2644` `#2c3a68` `#42548f` `#5567a6` `#7a8cd0` | pavimento (solo i primi 4), pareti, pilastri, statue |
| Acqua | `#0f2a3a` `#1f5a74` `#3f9fc0` `#7fd6f0` `#bff4ff` | pozze, correnti, gocce, nemici d'acqua |
| Alghe e muschio | `#1e3a30` `#2a6a58` `#4aa86a` `#7fd6b0` | consumo del pavimento, accessori dei nemici |
| Ottone ossidato | `#3a3020` `#5e6e72` `#8a7444` `#c9a65a` | canne, candelabri, grate, ferri delle porte |
| Legno scuro | `#2a1a10` `#5a3a22` `#8a5a32` | panche, porte, leggii |
| Fiamma | `#c06a20` `#ffcf5c` `#fff0b0` | candele, registri accesi, bagliore di carica |
| Vetrata | ambra `#ffcf5c`, ciano `#6fd6ff`, viola `#9a6fd0`, verde `#4aa86a` | lame di luce, rosoni |
| Pericolo | `#ff5a7a` | **solo** proiettili nemici e telegrafi di danno |

Regole:
- **Il rosa `#ff5a7a` è riservato al pericolo.** Nessun oggetto di scena, vetrata o nemico usa quel rosa nel corpo.
- **Il pavimento resta scuro**: valore massimo `#2c3a68` (tranne riflessi d'acqua e luce). Personaggi, oggetti raccoglibili e proiettili stanno sopra quella soglia.
- I nemici della Navata hanno corpi **freddi** (blu, verdi, viola, grigi) più un accento; l'eroe è l'unico con la pelle calda.
- Ogni sprite usa al massimo **4 toni per materiale** più il contorno, come l'Organaro.

---

## 3. Contorni, luce, ombre

- **Luce principale da in alto a sinistra** (come le sfere dell'Organaro: `l = -0.5x - 0.6y + 0.62z`). Luce sul bordo alto-sinistro, ombra in basso a destra.
- **Contorno** `#080a14` a 1 px, esterno, su personaggi, nemici, boss, oggetti di scena e raccoglibili. Il pavimento e le decorazioni a terra (crepe, grate, tappeti, muschio) **non** hanno contorno: è il contorno a dire "questo sta in piedi".
- **Ombra a terra** per tutto ciò che sta in piedi: ellisse `#080a14` al 45%, larga quanto il corpo, alta un terzo, sotto i piedi. La disegna il codice (non è nello sprite), così segue salti e tuffi.
- **Ombra portata delle pareti**: la parete in alto proietta una fascia scura di 10 px sul pavimento (oggi 8); le pareti laterali 4 px sul loro lato.
- **Ambiente scuro, luci locali**: la stanza ha una luce d'ambiente blu bassa; la luce vera viene da sorgenti disegnate come bagliori additivi (si riusa `_glow` e `_draw_props_add`):
  - candele e candelabri: alone caldo r 20–40 che tremola (±10% a 8 Hz);
  - vetrate nella parete alta: **lame di luce colorata** diagonali verso il basso a destra, additive al 10–18%, con pulviscolo che scende piano;
  - acqua: riflessi chiari che si muovono; le candele vicino a una pozza vi si specchiano con una striscia verticale tremolante;
  - la luce dell'eroe (oggi `_glow_warm`) resta.
- **Bagliore di carica**: la carica dei nemici accende un punto `#fff0b0` (occhio, bocca, oggetto) che diventa più grande negli ultimi 8 tick. È il segnale comune a tutti, oltre alla posa.

---

## 4. Profondità delle stanze

La sim non cambia: l'arena resta x 16..464, y 22..254. La profondità si ottiene disegnando nei margini e lasciando che i personaggi coprano la base delle pareti.

**Parete alta (y 0..22)**, vista di fronte:
- 4 px di **cornicione** in alto (pietra chiara, luce sul bordo superiore, mensole ogni 32 px);
- 16 px di **facciata**: blocchi di pietra 16×8 sfalsati, con varianti (pietra rotta, muschio, macchie d'acqua che colano), **nicchie** e **vetrate** strette (8×14) a intervalli, **arcate** cieche;
- 2 px di **zoccolo** scuro; sotto, la fascia d'ombra sul pavimento.
- Un eroe vicino alla parete la copre con la testa: è giusto così, dà profondità.

**Pareti laterali (16 px)** e **parete bassa (16 px)**, viste dall'alto: la cima del muro (pietra chiara con cornice), il bordo interno più scuro, lesene ogni 64 px. La parete bassa è più bassa (si vede solo la cima, come un parapetto), per non coprire chi sta in fondo.

**Angoli**: pezzi dedicati, non sovrapposizioni.

**Ordine di disegno** (dal basso): fondo e pareti → pavimento cotto (§5) → acqua e correnti → decorazioni a terra animate → ombre → telegrafi → oggetti e personaggi ordinati per y (già così in `_draw_entities`) → luci additive → velo e pulviscolo.

---

## 5. Ambiente

### Piastrelle (16×16)

Un set in Aseprite (`art/aseprite/navata_env.lua` → `godot/assets/env/navata_tiles.png`):

| Gruppo | Varianti | Frequenza |
|---|---|---|
| Lastra pulita | 4 (piccole differenze di tono e venatura) | 60% |
| Lastra consumata | 3 (spigoli smussati, macchie) | 20% |
| Lastra crepata | 3 (crepa singola, a stella, lastra spaccata a metà) | 8% |
| Muschio e alghe | 3 (bordo verde, lastra coperta, fughe verdi) | vicino all'acqua e ai muri |
| Bagnata | 2 (più scura, con un riflesso) | anello attorno alle pozze |
| Lapide | 2 (16×32, iscrizione illeggibile) | 0–2 per stanza, nella cripta di più |
| Grata di scolo | 1 (16×16, ottone) | 1–3 per stanza |
| Corsia del tappeto | testata, centro, fondo (consunto, rosso scuro `#5a2030`) | lungo la navata centrale dove la stanza lo prevede |

- Il pavimento si **cuoce una volta per stanza** in una texture (stesso seme di oggi: `"%s::floor::%s"`), non si ridisegna a ogni fotogramma.
- **Niente griglia disegnata**: le fughe sono nelle piastrelle (1 px più scuro su due lati).
- Il consumo segue la stanza: più muschio e bagnato vicino a pozze, correnti e pareti; più crepe nelle stanze "vecchie" (cripta).

### Acqua

- **Pozze** (`pools`): fondo `#0f2a3a`→`#1f5a74` con bordo di 1 px `#3f9fc0`, una fascia di lastre bagnate attorno, **increspature** (anelli che si allargano, 1 ogni 1–2 s in un punto a caso) e **riflessi** (lineette chiare che scorrono piano). Le luci vicine si specchiano.
- **Correnti**: invece delle frecce, **scie di schiuma** che scorrono nella direzione della corrente (trattini `#bff4ff` di 3–6 px), con l'acqua più chiara ai bordi. La direzione resta leggibile a colpo d'occhio.
- **Diluvio** (`flooded`): velo d'acqua su tutto il pavimento, con le lastre che si vedono sotto, caustiche lente e la linea dell'acqua sulle gambe di chi sta in piedi (2 px più chiari ai piedi).
- **Onde** (`waveEvery`): il fronte dell'onda come cresta di schiuma.

### Oggetti di scena

Due famiglie, per non toccare la sim:

1. **Ostacoli** (hanno collisione): sono i `pillars` di `rooms.json` (cerchi x, y, r). Ognuno diventa un oggetto vero scelto per stanza e per raggio, **con la stessa base del cerchio**:
   - colonna intera, colonna spezzata (più bassa, rocchi a terra), colonna con l'edera d'alghe;
   - **statua** di santo su piedistallo (r 8–10), con le mani giunte o un libro;
   - **candelabro** a sette bracci (r 6–8), acceso: è anche una sorgente di luce;
   - **fascio di canne d'organo** cadute (r 9–12), ottone;
   - **acquasantiera** (r 7–9) con acqua che luccica;
   - **altare** (il pilastro r 16 della stanza `altare`).
2. **Decorazioni** (senza collisione, quindi **piatte o nei margini**): tutto ciò che sembra solido ma si attraversa confonde il giocatore, quindi le decorazioni dentro l'arena stanno a terra (tappeti, lapidi, grate, cera colata, petali, spartiti bagnati, rocchi piccoli alti ≤ 3 px) e quelle alte stanno nelle pareti (vetrate, nicchie con statue, canne d'organo appese, ceri nelle nicchie) o a ridosso di esse, oltre il bordo dell'arena.

Le **panche** sono il caso difficile: sono l'oggetto più riconoscibile di una navata, ma dentro l'arena andrebbero attraversate. Vedi la domanda in fondo.

### Porte

- Arco nella parete alta (24×22, già largo così nella sim): stipiti di pietra, chiave di volta con l'icona della stanza di destinazione **scolpita e illuminata del suo colore** (oggi l'icona galleggia sopra).
- **Chiusa**: grata di ottone con le punte; **si apre** sollevandosi in 6 fotogrammi quando la stanza è vinta; **aperta**: luce del colore della stanza che filtra sul pavimento (lama di luce corta).
- Maledetta: grata viola con catene; elite: due ceri rossi ai lati.

### Altare e oggetti speciali

- **Altare** degli eventi e del riposo: mensa di pietra 32×16 con tovaglia, candele, un libro aperto; acceso quando si può usare.
- Fontana, piedistalli del negozio, crepa nel muro, campane: ridisegnati con lo stesso stile, stessa posizione e stessa area d'uso.

### Le stanze della Navata

Una scheda per stanza nel passo 2; qui il tema:

| Stanza | Tema | Ostacoli diventano | A terra / pareti |
|---|---|---|---|
| navata | la navata centrale | 4 colonne intere | tappeto lungo l'asse, vetrate alte con lame di luce |
| chiostro | chiostro allagato | 6 colonne con alghe | pozza al centro con ninfee, archi nella parete |
| corrente | navata attraversata da un fiume | 4 colonne spezzate | corrente centrale con detriti che galleggiano |
| gorgo | vortice attorno a un pilastro | fascio di canne d'organo | correnti a spirale, spartiti che girano |
| colonnato | doppio colonnato | 9 colonne (rocchi a terra al posto di quella mancante) | pozza lunga, ceri nelle nicchie |
| canale | canale con passerelle | 4 statue | corrente verticale, lastre bagnate |
| risacca | sala delle onde | 2 acquasantiere | due pozze, onde, schiuma sui muri |
| cripta | cripta | colonne basse, candelabri | lapidi, ossari nelle nicchie, poca luce |
| allagata | sala sommersa | 1 statua | grandi pozze, corrente, riflessi |
| altare | presbiterio | altare (r 16) e 2 candelabri | tappeto, rosone con luce ambra |
| diagonale | transetto | 2 statue | pozze lunghe, correnti opposte |
| aperta | sala vuota | — | pozze, onde, grate, molte lastre rotte |
| boss | cattedrale dell'organo | — (consolle dell'Organaro) | bocchette dell'organo, vetrate grandi |

---

## 6. Come si disegna (codice)

- **Arte in Aseprite headless**, come eroi e Organaro: `art/aseprite/navata_env.lua` genera piastrelle, pareti, porte e oggetti (`godot/assets/env/navata_*.png` + `.json` con le coordinate). `art/aseprite/enemies.lua` si riscrive per la Navata (vedi §7).
- **`world_view.gd`**: `_draw_floor` compone la stanza da piastrelle e pareti in una texture cotta per stanza; `_draw_props` e il ramo dei pilastri in `_draw_entities` scelgono l'oggetto per stanza e raggio; `_draw_water` e `_draw_doors` usano i nuovi pezzi. Gli altri biomi restano come sono finché non tocca a loro (ramo per bioma).
- **Shader** solo dove servono davvero: `godot/view/shaders/water.gdshader` per increspature e caustiche delle pozze e del diluvio (filtraggio nearest, quantizzato a 1 px). Il pavimento non ha bisogno di uno shader.
- Con l'opzione B cambiano anche la sim (ostacoli nuovi, §11) e i golden delle run che passano per le stanze cambiate.

---

## 7. Nemici

Ogni nemico della Navata ha **un disegno suo** (basta sagome ricolorate) costruito con le primitive dell'Organaro (sfere, cilindri, scatole a 5 toni, strato `fx`), e **una posa di carica che dice cosa sta per fare**.

| Nemico | Comportamento | Disegno | Carica (windup) | Colpo (act) | Taglia |
|---|---|---|---|---|---|
| sordina | rusher | sordina d'ottone su zampette, l'imbuto come bocca | si acquatta, l'imbuto si apre, occhio acceso | balzo in avanti con scia | 14×14 |
| stonatore | shooter | spettro con la bocca a "O" e il collo lungo | la bocca si allarga, dentro nasce una nota | la nota parte, la testa scatta indietro | 14×18 |
| basso | slammer | cantore enorme e curvo, tonaca fradicia | si alza e porta i pugni sopra la testa | schianto, onda d'urto e spruzzi | 26×24 |
| corista | support | chierichetto con aureola e libro dei canti | alza il libro, l'aureola si accende | scudo sull'alleato (raggio dall'aureola) | 14×20 |
| annegato | diver | annegato pallido con alghe tra i capelli | solo testa e mani fuori dall'acqua, bolle | risale di colpo, braccia in alto | 16×20 |
| mantice | spawner | mantice d'organo su gambe di legno | si gonfia, le pieghe si tendono | si sgonfia e sputa le sordine | 22×22 |
| risacca | rusher (rimbalza) | onda con occhi e cresta di schiuma | si arriccia in una cresta | scivola lasciando schiuma | 22×14 |
| goccia | shooter (3 colpi) | goccia d'acqua santa con un viso | si allunga, in cima si staccano tre goccioline | le tre gocce partono a ventaglio | 12×16 |
| chierico | rusher veloce | chierico col cero spento in mano | piega le gambe, il cero dietro la schiena | scatto col cero in avanti | 14×18 |
| zampillo | slammer + 6 colpi | acquasantiera di pietra viva | l'acqua sale e trabocca dalla vasca | getto verso l'alto e anello di 6 gocce | 24×22 |
| anguilla | rusher (rimbalza 2) | anguilla lunga e lucida | si avvolge a "S" | dardo dritto | 24×10 |
| cappellano | shooter (anello di 8) | cappellano col turibolo | fa girare il turibolo sopra la testa | anello di 8 sbuffi d'incenso | 16×22 |

Il Silenzio schiera anche basso e risacca: avranno il disegno nuovo anche lì. Gli altri 36 nemici restano alle sagome di oggi finché non si rifà il loro bioma.

---

## 8. Animazioni

Tutti i tempi in tick di sim (60 al secondo). La sim decide **quanto** dura ogni stato (`windup`, `act`, `recover` dei nemici); l'animazione si adatta a quella durata, non il contrario.

| Posa | Fotogrammi | Tempo | Regole |
|---|---|---|---|
| `idle` | 4–6 | 120–200 ms l'uno, sfasato per nemico | respiro di 1 px, un dettaglio che si muove (alghe, gocce, aureola); un battito di ciglia ogni tanto |
| `move` | 4–6 | 80–100 ms | passo leggibile, polvere o schizzi a terra ogni due passi; chi fluttua ondeggia |
| `windup` (carica) | 3–4 + 1 tenuto | stirata sulla durata di `windup` | **anticipo**: il corpo va all'indietro o si raccoglie; la posa dice l'attacco; ultimo fotogramma tenuto con il bagliore `#fff0b0` negli ultimi 8 tick |
| `act` (colpo) | 2–4 | 60–80 ms | il fotogramma del colpo è il più largo; scie e schizzi nello strato `fx` |
| `recover` | 2 | sulla durata di `recover` | il nemico è aperto e lento: posa sbilanciata, nessun bagliore. È la finestra per colpirlo |
| `hit` (colpito) | 1 bianco + 1 | 2 tick bianco, poi 4 | sagoma bianca piena, poi uno scarto di 1–2 px nella direzione del colpo. Chi ha `poise` lampeggia ma non si scompone |
| `death` | 6–8 | 50–70 ms | ognuno muore a modo suo (si scioglie in pozza, si sfalda in note, si sgonfia), lasciando a terra un segno che svanisce in 3 s |

Per i boss e i mini-boss valgono le pose di `boss-redesign.md` (`idle`, `cast_<gesto>`, `act_<gesto>`, `spent`, `trans`, `death`); stesse regole di anticipo, bagliore e lampo.

Regole generali:
- **Squash e stretch solo nei fotogrammi**, mai con la scala del codice (oggi `sx/sy` per i nemici senza animazione): si spezzano i pixel.
- **Il bagliore di carica è il segnale comune**, la posa è quello specifico: si deve poter capire l'attacco anche con il bagliore spento.
- Il tremolio di carica di 1 px (`x += ...` in `_draw_enemy`) resta.
- Ogni nemico si gira verso l'eroe specchiando lo sprite (come oggi).

---

## 9. Boss e mini-boss della Navata

Ogni boss ha la sua stanza dipinta: `docs/plan/stanze-boss.md`.

- **Organaro Annegato**: fatto, è il metro di paragone.
- **Acquasantiera**, **Corale Affogato** (64×64) e **sagrestano**, **cantoria** (48×48, oggi senza arte propria): si rifanno con il metodo e la scheda di `boss-redesign.md`, insieme alla sessione dei boss. Questa guida fissa solo scala, palette, luce e regole delle animazioni; il move set resta a quella scheda.

---

## 10. Fatto vuol dire

- Guida approvata (questo file).
- Ambiente e 12 nemici della Navata implementati come sopra, gli altri biomi invariati.
- Test verdi (`godot/README.md`, sezione Test).
- Screenshot in gioco in `docs/plan/navata-shots/`: ogni tipo di stanza (le 12 della tabella più boss, negozio, fontana, evento) e ogni nemico in idle, carica e colpo.

---

## Decisioni

1. **Ostacoli nuovi nelle stanze: opzione B** (approvata il 2026-12-19). Dettagli nella scheda del §11.
2. **Scala dei nemici**: approvata con la guida ("mai più di 1,3× l'eroe" per i comuni).

---

## 11. Scheda dell'ambiente (passo 2)

Stato: **approvata e implementata** (2026-12-19), tranne i piedistalli del negozio, la fontana, la crepa e le campane, ancora nello stile vecchio.

### Com'è implementato

- **Sim**: `godot/data/json/rooms_gd.json` (aggiunte ai template), `GameData.ROOMS_GD`, `Layout.build(id, mirror, gd)` con `Layout.prop_circles`, `World.gd_room` (vero nelle stanze con oggetti nuovi). La stanza di partenza (`kind == "start"`) non riceve gli oggetti: resta uguale a TS.
- **Test**: `test_runs` e `test_configs` confrontano con TS fino al primo tick in una stanza con `gd_room` o in un boss rifatto, poi con `runs_gd.json` / `configs_gd.json` (rigenerati con `tests/gen_runs_gd.gd`); `test_replay` confronta con TS solo fino a quel tick. Le 8 run del bot di `runs.json` finiscono come prima (stessi esiti, durate simili): nessuno resta incastrato tra le panche.
- **Arte**: `art/aseprite/navata_env.lua` → `godot/assets/env/navata_tiles.png` (25 piastrelle), `navata_walls.png` (11 pezzi di parete 32×22: semplici, 4 vetrate, nicchie, statua, canne, alghe), `navata_props.png` (colonne s/m intere, spezzate, con alghe; statua, candelabro, fascio di canne, acquasantiera, altare, panche 40 e 48 in 3 varianti, sarcofago, arco e grata della porta), `navata_env.json`.
- **Vista**: `godot/view/navata_env.gd` (`NavataEnv`), chiamato da `world_view.gd` in `_draw_floor`, `_draw_water`, `_draw_doors`, `_draw_props_add` e nel ramo degli ostacoli di `_draw_entities`. Solo nel bioma `navata` in modalità run; gli altri biomi non cambiano. Nessuno shader: increspature, riflessi e schiuma sono disegnati da codice.
- **Verifica**: `app.gd` accetta `tpl=<template>` (con `seed=...`) per entrare in una stanza precisa. Screenshot in `docs/plan/navata-shots/stanza_*.png`.

### Ostacoli nuovi senza nuova fisica

La sim conosce solo ostacoli **circolari** (`w.obstacles`: x, y, r), usati da collisioni (`Combat.collide_arena`), proiettili (`World._hits_obstacle`), bot (`bot.gd`, schivata e linea di tiro), comparsa dei nemici e delle buche. Invece di aggiungere rettangoli, **un oggetto lungo è una fila di cerchi**: tutto il resto della sim funziona già così, senza codice nuovo di collisione.

| Oggetto | Forma | Cerchi | Blocca |
|---|---|---|---|
| Panca | 40×10 (o 48×10) orizzontale | 5 (o 6) da r 5, passo 7,5 | movimento e proiettili: è un riparo, per te e per i nemici |
| Sarcofago | 34×14 | 3 da r 7, passo 10 | movimento e proiettili |

- **Dati**: le stanze rifatte stanno in `godot/data/json/rooms_gd.json`, che si sovrappone a `rooms.json` come `bosses_gd.json` fa coi boss (così `export-data.ts` non le sovrascrive). Chiave nuova `props`: `["pew", x, y, lunghezza, "h"|"v"]`, `["tomb", x, y]`. `Layout.build` le espande in cerchi con `prop` e `group`; lo specchio della stanza funziona come per i pilastri.
- **Vista**: si disegna lo sprite dell'oggetto una volta per gruppo, ordinato per y come i pilastri.
- **Spazi**: tra un ostacolo e l'altro restano almeno 16 px (l'eroe ha raggio 6), e nessun ostacolo copre ricompense, pozze o correnti.

### Stanze che cambiano

Sei stanze su dodici ricevono ostacoli; le altre sei cambiano solo nell'aspetto (colonnato, chiostro, gorgo, risacca e diagonale sono già piene di colonne e correnti, aperta deve restare aperta).

| Stanza | Aggiunte (coordinate prima dello specchio) | Perché |
|---|---|---|
| **navata** (anche la stanza di partenza) | 4 panche 40×10: (195, 118), (285, 118), (195, 158), (285, 158) | due file ai lati della corsia centrale larga 50 px: la navata si riconosce subito |
| **corrente** | 4 panche 48×10: (160, 84), (320, 84), (160, 192), (320, 192) | ripari ai due lati del fiume; la ricompensa in (240, 90) resta libera |
| **canale** | 4 panche 40×10: (175, 60), (305, 60), (175, 215), (305, 215) | panche in alto e in basso, il canale e la ricompensa (170, 138) restano liberi |
| **cripta** | 2 sarcofagi: (80, 140), (250, 195) | coperture basse tra le colonne irregolari |
| **allagata** | 2 panche 40×10: (300, 80), (180, 185) | panche mezze sommerse vicino alle pozze |
| **altare** | 2 panche 40×10: (175, 232), (305, 232) | le panche davanti all'altare, sotto i candelabri |

Le panche hanno 3 varianti di disegno (intera, rotta in un punto, con alghe e acqua sulla seduta). Più avanti si può renderle distruttibili; per ora no.

### Golden

La stanza di partenza di ogni run nella Navata è `navata` (`map_gen.gd`: `biome.rooms[0]`), quindi le run del bot si separano da TS **dal primo tick** invece che dall'Organaro. `test_runs` e `test_configs` cambiano criterio: si confronta con TS solo finché la run non entra in una stanza di `rooms_gd.json` o in un boss rifatto, poi valgono `runs_gd.json` / `configs_gd.json`, rigenerati da `tests/gen_runs_gd.gd`. Per la Navata, in pratica, il confronto con TS sparisce: restano i vettori di Godot.

### Arte (in `art/aseprite/navata_env.lua`)

- **Piastrelle** e **pareti** come al §5, con i pezzi d'angolo e le vetrate.
- **Ostacoli**: colonna intera / spezzata / con alghe (3 taglie: r 6–7, 8–10, 12), statua, candelabro, fascio di canne, acquasantiera, altare (r 16), panca (3 varianti, 40 e 48), sarcofago.
- **Porte**: arco, grata in 6 fotogrammi, varianti maledetta ed elite.
- **Acqua**: `godot/view/shaders/water.gdshader` per pozze e diluvio, correnti a schiuma da codice.
- **Speciali**: altare degli eventi, fontana, piedistalli, crepa, campane nello stile nuovo.

### Verifica

- Test verdi; il bot finisce le run di prova nelle stanze nuove senza restare incastrato (si guarda il tempo per stanza prima e dopo).
- Screenshot di ogni stanza in `docs/plan/navata-shots/`.

---

## 12. Scheda dei nemici (passo 3)

Stato: **approvata e implementata** (2026-12-19): tutti e 12 i nemici in `art/aseprite/navata_enemies.lua`. Fogli in `docs/plan/navata-shots/nemico_<id>.png` (24 fotogrammi: idle, move, windup, act, recover, hit, death); in gioco `nemici_piccoli_*.png`, `nemici_medi_*.png`, `nemici_pesanti_*.png`, `nemici_spoglie.png` (con il bot: spoglie a terra, basso a metà schianto). Verifica: `app.gd` accetta `spawn=id,id,...` (con `tpl=...`) per la prima ondata.

### Cosa c'è oggi nella sim (non cambia)

- Stati di un nemico comune: `idle` (fermo o in movimento), `windup` (carica, dura `def.windup` tick), `act` (colpo, `def.act`), `recover` (dopo il colpo, `def.recover`). Il colpo subito accende `e.flash`; chi ha `poise` non viene spinto.
- L'annegato sta sott'acqua con `e.under` (oggi non si disegna) e riemerge con l'evento `emerge`.
- La morte è l'evento `enemyDie` (posizione, raggio, colore), poi il nemico sparisce.
- Nessun cambiamento alla sim e ai golden per questo passo: è solo arte e vista.

### Disegno e taglie

I 12 disegni del §7, con le primitive dell'Organaro (sfere, cilindri, scatole a 5 toni, contorno `#080a14`, strato `fx` senza contorno). Taglie e celle:

| Nemico | Corpo | Cella | Palette (corpo + accento) |
|---|---|---|---|
| sordina | 14×14 | 24×28 | ottone ossidato + occhio ambra |
| stonatore | 14×18 | 24×28 | viola spettrale `#b07cf0` + nota chiara |
| goccia | 12×16 | 24×28 | acqua `#8fd6f0` + riflesso bianco |
| chierico | 14×18 | 24×28 | tonaca blu-grigia `#c8d0ff`, cero bianco |
| corista | 14×20 | 24×28 | verde acqua `#5fd6c4`, aureola ottone |
| annegato | 16×20 | 32×32 | pelle verde pallida, alghe |
| risacca | 22×14 | 32×32 | acqua `#4fb0e0` + schiuma |
| anguilla | 24×10 | 32×32 | blu profondo `#3f8fb0`, ventre chiaro |
| cappellano | 16×22 | 32×32 | viola-blu `#6a7ad0`, turibolo ottone |
| mantice | 22×22 | 40×36 | cuoio viola `#9a6fd0`, legno |
| zampillo | 24×22 | 40×36 | pietra `#5fb0d0`, acqua che trabocca |
| basso | 26×24 | 40×36 | tonaca scura con l'ocra `#d59a4a` del colore di gioco |

Il colore di ogni nemico resta quello di `enemies.json` (`color`, usato dagli effetti e dal codex): il disegno lo prende come colore principale. Eccezione: la sordina ha `#e0566f`, troppo vicino al rosa del pericolo; il corpo diventa d'ottone e quel rosso resta solo nell'imbuto, come accento.

### Pose (tag di Aseprite)

| Tag | Fotogrammi | Come si legge il tempo |
|---|---|---|
| `idle` | 4 | in tondo, 140–200 ms, sfasato per nemico |
| `move` | 4 | in tondo, 90–110 ms |
| `windup` | 4 | **stirata sulla durata della carica**: fotogramma = `e.t / def.windup` × 4; l'ultimo con il bagliore `#fff0b0` |
| `act` | 3 | in avanti a 70 ms, resta sull'ultimo |
| `recover` | 2 | stirata su `def.recover`: posa sbilanciata, nessun bagliore |
| `hit` | 1 | quando `e.flash > 0`: posa di contraccolpo, disegnata bianca nei primi 2 tick (con `poise`: solo il bianco, posa `idle`) |
| `death` | 6 | 60 ms l'uno, poi un segno a terra (pozza, note, cocci) che svanisce in 3 s |

Più, solo per l'annegato, `under` (2 fotogrammi: bolle e cerchi sull'acqua dove sta sotto, senza contorno né corpo: si vede dove sta ma non si può colpire, come oggi).

Le pose di carica e colpo sono quelle del §7: dalla sola sagoma si capisce se arriva un balzo, un tiro, uno schianto, uno scudo o un'evocazione.

### Codice

- **Arte**: `art/aseprite/navata_enemies.lua` (nuovo) → `godot/assets/anim/enemy2_<id>.png` (24 fotogrammi in fila) + `enemies2.json` (celle e tag). Nomi diversi da quelli di `enemies.lua` (`enemy_<id>.png`, `enemies.json`), così quello resta com'è e rigenerarlo non sovrascrive niente.
- **`pixel_art.gd`**: `has_enemy2`, `enemy2_index` (con `progress` 0..1 il tag si stira sulla durata della sim), `enemy2_frame`; `enemy_frame` e `has_enemy_anim` passano prima dai nemici rifatti (così anche codex e schede li mostrano).
- **`world_view.gd` / `_draw_enemy`**: sceglie il tag secondo lo stato come sopra (oggi `recover` usa `idle`) e la carica per avanzamento invece che per tempo; ombra a terra disegnata da codice per tutti; il lampo bianco della carica di oggi (sagoma gialla a intermittenza) resta solo per i nemici vecchi, perché i nuovi hanno il bagliore nei fotogrammi.
- **Annegato**: in carica la sim lo tiene ancora sott'acqua (`e.under`); la vista lo disegna lo stesso (fotogrammi `windup` = cerchi, bolle, poi capelli, occhi e mani che affiorano). La posa `under` della scheda non serve: sott'acqua restano le increspature di `_draw_ground`.
- **Barra della vita**: sopra il disegno nuovo (`PixelArt.enemy2_height`).
- **Camminata**: `move` quando il nemico si è spostato nell'ultimo tick (`x - px`), per tutti i nemici. Prima si guardava `vx`/`vy`, che nella sim sono solo il contraccolpo: chi camminava restava in `idle`.
- **Morte**: la vista tiene a mente i nemici della stanza; quando uno diventa `dead` lascia una "spoglia" che gioca `death` sul posto e poi il segno a terra. Niente eventi nuovi nella sim.
- **Proiettili**: restano rosa (`#ff5a7a`, il colore del pericolo). La forma per nemico (nota, goccia, sbuffo) è un ritocco possibile dopo, non in questo passo.

### Come lo verifico

1. Prima disegno **due nemici** (sordina e cappellano: piccolo rusher e tiratore medio) e te li mostro in gioco accanto all'eroe con tutte le pose; se lo stile va bene faccio gli altri dieci.
2. Test verdi (la vista non tocca la sim).
3. Screenshot in `docs/plan/navata-shots/`: un foglio per nemico con `idle`, `windup`, `act`, `hit`, `death` ingranditi, e ogni nemico in gioco in carica.

**Mini-boss (passo 4).** Arte di sagrestano e cantoria in `art/aseprite/navata_minibosses.lua` → `godot/assets/anim/mini_<id>.png/.json` (formato di `boss2_organaro.json`, cella 64×60, piede 58). Fatte attesa, sfinito, transizione e morte delle due forme, e le pose dei gesti della scheda approvata (`boss-redesign.md` §7–8): sagrestano `lancia`, `affonda`, `suona` (più `chiude` in forma 2), cantoria `sx`, `cx`, `dx`, `tutti` (in forma 2 senza `sx`), ognuna con `cast_` 6 f e `act_` 4 f. Anteprime: `navata-shots/miniboss_<id>.png`.

**Acqua viva.** `godot/view/water_ripples.gd` (chiamato da `NavataEnv.draw_water`): ogni pozza ha una griglia di altezze 2×1 px con l'equazione delle onde smorzata (un passo ogni 2 tick). Eroe e nemici in acqua lasciano passi e scia, entrando di corsa o scattando alzano schizzi che ricadono e increspano, attorno alle gambe c'è un anello di schiuma, dal soffitto cade ogni tanto una goccia. Nella navata allagata la griglia copre l'arena a 4×2 px. Solo vista. `WaterRipples.splash(w, x, y, potenza)` è per i boss (tuffi, schianti). Verifica: `--tpl=allagata --spawn= --wade` fa attraversare la prima pozza all'eroe.

## 13. Scheda degli eventi, le stanze "?" (passo 5)

Oggi: 10 eventi (`data/json/events.json`), uguali in tutti i biomi. Solo 4 hanno una scena (mercante, pozzo, cantore, metronomo: 46×38, vecchio stile, 8 fotogrammi + "usato"); gli altri 6 mostrano un altare liscio con l'icona "?". Il pannello è solo testo: titolo, due righe, 2-3 bottoni con l'esito scritto tra parentesi, metà riquadro vuoto. Scelta fatta: **solo grafica e pannello**, la sim non cambia (opzioni, costi, esiti, golden restano quelli).

### Le scene

Una per evento, cella 64×64 (piede a 60), palette e contorni del §2-3. La scena sta sull'altare (`w.altar`, 240,158) al centro della stanza `evento`, che non ha più la pozza, una luce calda propria (cero o bagliore) nello strato `props_add`. L'icona "?" sparisce: è la scena a dire che lì c'è qualcosa; il tasto E resta.

Pose per scena: `idle` (6-8 f in ciclo), per ogni opzione che non sia "lascia" una `react_<opzione>` (8-12 f, una volta) e una `after_<opzione>` (2-4 f in ciclo, lo stato finale); `after_lascia` è un gesto piccolo di congedo o niente.

| Evento | In attesa | Reazioni |
|---|---|---|
| **Organista cieco** | vecchio curvo su uno sgabello, occhi bianchi, organo positivo spaccato; le mani suonano, le canne sbuffano notine, accanto la ciotola di Note che brilla | `ascolta`: suona più forte, anelli caldi; dopo continua piano. `ruba`: la ciotola si svuota, lui smette e gira la testa verso di te; dopo resta fermo a "guardarti". `suona`: due paia di mani sui tasti, gocce rosse; dopo tasti macchiati |
| **Fonte torbida** | fonte di pietra (come quella della Navata) con acqua nera, vapore caldo che disegna righe di pentagramma | `bevi`: l'acqua cala, uno sbuffo viola; dopo vasca quasi vuota. `riempi`: una fiala sale luminosa, il vapore si schiarisce |
| **Spartito proibito** | leggio di ferro con catene, sul foglio le note **camminano** (pixel che si spostano) | `leggi`: le note si staccano e vorticano, pagina bianca, lampo viola. `brucia`: fiamma, la pagina si accartoccia, braci; dopo cenere sul leggio |
| **Coro dei muti** | tre cantori grigi con la bocca cucita, cantano senza suono; quello in mezzo tende la mano | `dona`: la mano si chiude con un filo rosso di luce, si inchinano, le cuciture brillano. `ascolta`: ondeggiano, anelli azzurri muti |
| **Scommessa** | giocatore senza volto seduto per terra, bicchiere e dadi, monete; batte il bicchiere | `punta`: scuote, sbatte, i dadi rotolano; poi **vinto** (oro che schizza, lui ride a scatti) o **perso** (alza le spalle, le monete svaniscono). La vista capisce l'esito dalle Note prima e dopo |
| **Specchio nero** | specchio alto con cornice dorata; dentro **il riflesso dell'eroe in ritardo** di mezzo secondo, scurito | `affronta`: il vetro si crepa e va in schegge, i riflessi escono (l'ondata élite c'è già); dopo cornice vuota. `lascia`: un drappo cade sullo specchio |
| **Mercante d'ombre** | incappucciato su un tappeto, oggetti sospesi neri bordati di bianco; **lui non ha ombra a terra** | `scambia`: un oggetto vola da te a lui e uno torna. `vendi`: tira da te un filo di luce. Dopo: si inchina e si sfa in fumo, resta il tappeto |
| **Pozzo dei desideri** | pozzo di pietra con corda e campanella, il fondo luccica, onde sonore leggere | `note`: monete in arco giù, la campanella suona, increspature. `reliquia`: un tonfo, colonna di luce dal fondo |
| **Cantore ferito** | cantore della Voce Sommersa accasciato contro una colonna, stringe lo spartito, respira | `aiuta`: fasciato, si tira su e canta. `finisci`: si ferma, lo spartito sparisce, si spegne. `lascia`: chiude gli occhi, sereno |
| **Metronomo infranto** | grande metronomo d'ottone a pezzi per terra, il pendolo oscilla **fuori tempo** con scintille | `ripara`: i pezzi si rimettono insieme, in piedi, oscilla a tempo con una luce. `pezzi`: i pezzi spariscono, resta la base, il pendolo si ferma |

Le scene valgono in tutti i biomi (gli eventi sono comuni); fuori dalla Navata stanno su un pavimento ancora vecchio finché quei biomi non si rifanno.

### Il pannello

Stesso riquadro 400×222, ma pieno:

- **A sinistra il ritratto**: la scena in `idle`, ingrandita 2×, in una cornice. Accanto titolo (font pixel grande) e testo.
- **Le scelte** sotto: la frase senza la parentesi, e a destra una fila di **icone degli esiti** 8×8: cuore (cura), cuore spezzato (vita massima), nota (Note, + oro / − rossa), reliquia (con il colore della rarità), Dissonanza (viola crepata), dono (sfera del colore del timbro, `?` se a caso), Partitura (rotolo), spada (scontro), dado (a sorte). Il costo sta prima, in rosso.
- **Scelte non pagabili**: grigie con il motivo sotto ("Ti mancano 20 Note", "Nessuna reliquia da cedere": le stringhe `event.lack.*` ci sono già e oggi non si usano).
- Tasti 1-3, clic e frecce come ora.

### Codice

- **Arte**: `art/aseprite/navata_events.lua` (nuovo) → `godot/assets/anim/event2_<id>.png` + `events2.json` (formato dei boss: `{w,h,foot,anims}`); icone degli esiti in `items.lua`/atlante o come sagome in `pixel_art.gd`.
- **`pixel_art.gd`**: `has_event2`, `event2_frame(id, anim, f)`. Se manca resta la scena vecchia.
- **`world_view.gd`**: la scena nuova al posto di quella vecchia; quale reazione suonare la legge da `w.offer_log` (`event:<id>:<opzione>`), quindi regge anche al caricamento di un salvataggio; `eventDone` fa solo partire la `react_` dall'inizio.
- **`hud.gd` / `_draw_event`**: il pannello nuovo.
- Sim, dati e golden: niente.

### Come lo verifico

1. Prima **due scene** (organista cieco e specchio nero, una figura e un oggetto) e il pannello nuovo, in gioco con `--room=event`; se vanno bene le altre otto.
2. Test verdi.
3. In `docs/plan/navata-shots/`: un foglio per scena con tutte le pose, la stanza in attesa, il pannello, e la stanza dopo ogni scelta.

**Fatte le prime due (passo 5).** Organista cieco e specchio nero in `art/aseprite/navata_events.lua` → `godot/assets/anim/event2_<id>.png/.json` (64×64, piede 60; lo specchio ha `glass` nel JSON). In gioco: `WorldView._draw_event_scene` (attesa → `react_` → `after_`, la scelta letta da `offer_log`; nello specchio l'eroe di mezzo secondo fa, scurito); pannello nuovo in `hud.gd` `_draw_event` (ritratto 2×, icone degli esiti, costi in rosso, motivo delle scelte non pagabili, riquadro alto quanto serve). Gli altri otto eventi restano con la scena vecchia finché non si disegnano. Verifica: `--room=event --event=<id>` per la stanza, `--bot` per il pannello, `--bot --pick=<n>` per la reazione alla scelta n. Anteprime: `navata-shots/evento_*.png`.

**Fatte le altre otto (passo 5).** Tutti e dieci gli eventi hanno la scena nuova, nello stesso file Lua. Fonte torbida (acqua nera che cala e sbuffa viola / fiala che si accende e l'acqua si schiarisce), spartito proibito (le note vorticano via e la pagina resta bianca / fiamma e cenere), coro dei muti (filo rosso dalla mano, inchino, cuciture d'oro / anelli muti), scommessa (scuote il bicchiere e i dadi rotolano; poi `after_punta_vinto` con oro e risata o `after_punta_perso` con spalle alzate e pila vuota), mercante d'ombre (oggetti neri col solo contorno; scambio, inchino, si sfa in fumo e resta il tappeto; senza ombra: `noshadow` nel JSON), pozzo dei desideri (monete in arco e campanella / colonna di luce), cantore ferito (fasciato, si alza e canta / si spegne grigio e lo spartito sparisce / chiude gli occhi), metronomo infranto (metà corpo spaccato e pezzi per terra, pendolo fuori tempo; si ricompone e batte a tempo / i pezzi svaniscono). "Lascia" senza animazione propria resta sull'attesa. La scommessa non ha l'esito nel log: la vista confronta le Note di quando il pannello era aperto con quelle dopo (la vincita rende le 50 pagate, la perdita no). Con la mappa a porte la stanza "?" nasce solo aprendo una porta, quindi `--room=event` trasforma la stanza di partenza; `--notes=N` dà le Note per pagare le scelte. Anteprime: `navata-shots/eventi_otto_scene.png`, `evento_pannello_mercante.png`, `evento_scommessa_esiti.png`.

**Stanze grandi e porte sui quattro lati (mappa esplorabile).** `NavataEnv` non usa più i bordi fissi: pavimento, muri, ombre, lapidi e parete alta seguono `w.ax0..ay1`; il tappeto si mette per cella secondo il modello di ogni parte (`node.parts`); la chiave del piano tiene arena e parti. Le sfumature dei canali guardano i muri veri della stanza. Porte `s`/`w`/`e`: `NavataEnv.draw_door_side`, varco nello spessore del muro con stipiti di pietra, grata di ferro che scorre via in mezzo secondo quando la stanza è vinta, luce della stanza dopo forte dal lato di fuori e che sfuma verso dentro e un poco sul pavimento. `world_view._navata()` non esclude più le stanze grandi. Verifica: `--grande=2x1` (1x2, 2x2) entra in una stanza grande pulita, `--porta=s` ne sceglie una con quella porta, `--at=x,y` sposta l'eroe e la camera.

**Porte chiuse per sempre (rami scartati).** Le porte con `dead` in `w.node.doors` non sono più muro liscio: `NavataEnv.draw_door_dead` le disegna murate su tutti e quattro i lati (resta l'arco o restano gli stipiti, il varco è pieno di mattoni storti con malta scura, una X rossa dipinta come quella della minimappa, calcinacci per terra dal lato della stanza). Le chiama `world_view._draw_dead_doors`; fuori dalla Navata c'è un riquadro scuro con la X rossa. La parete alta tiene lontane le vetrate anche dagli archi murati. Il metronomo del battito si sposta nell'angolo anche per le porte murate in basso (sessione della mappa). Prima e dopo: `navata-shots/porte_chiuse_prima_dopo.png`, `porte_chiuse_alto.png`.

**Porte a chiave (bottega e "?").** Con `locked: true`, nella Navata `draw_door_locked` disegna due ante di legno con fasce d'ottone; sopra, in tutti i biomi, `view/door_lock.gd` (`DoorLock`) mette uno spartito tenuto da due catene a V e da un lucchetto (la X è solo delle porte murate), girato con la porta: il lato alto del foglio guarda fuori dalla stanza, il lucchetto dentro. Sul pentagramma manca la chiave di violino: resta l'impronta, che pulsa d'oro se l'eroe ha una chiave. **Apertura:** si vede sulla porta che l'eroe ha davanti, prima di cambiare stanza. Il tempo sta nella sim (`d.opening`, da `World.UNLOCK_TICKS` a 0) e `WorldView._unlock_t` lo scala sui 78 tick di `DoorLock.draw_unlock`: la chiave di violino si accende, il lucchetto salta, le catene cadono, il foglio si arrotola. Verifica con una porta vera: `--serratura=n|s|e|w --chiavi=1 --apri=200`; `--serrate` mette a chiave tutte le porte (solo vista). Anteprima: `navata-shots/porte_spartito.png`.

**Resa della schermata iniziale (2026-12-22).** I personaggi del livello sono ridisegnati col dettaglio di `title.lua`: rampe corte, dithering a matrice 4×4, controluce freddo e caldo, bordi scuri tra le parti. Gli strumenti comuni sono `art/aseprite/lume_kit.lua` (tela, rampe, solidi torniti) e `lume_figures.lua` (teste, vesti, braccia, note). Rifatti: i 6 eroi (16×26 in celle 22×30), i 12 nemici (celle fino a 58×52), le 10 scene «?», Sagrestano e Cantoria, Organaro, Acquasantiera e Corale con i loro oggetti di scena. Nomi delle animazioni, conteggi e sim non cambiano. Nel Codex nemici e boss hanno caselle più grandi (`CODEX_BIG` in `app.gd`) e i boss rifatti usano il disegno nuovo (`PixelArt.boss_still`). I fogli di nemici, boss ed eventi restano in memoria (`PixelArt.STRIP_KEPT`). Restano fuori: personaggi del Sagrato, altri biomi, costumi e Strumenti, proiettili dei mini-boss.
