# Mappa esplorabile (stile Isaac) — scheda

> **Icone sulle porte (2026-12-27):** le hanno solo le stanze speciali, vedi «Icone delle stanze» in fondo. Dove sotto si dice che la porta mostra la ricompensa, non vale più.
>
> Pesi delle stanze, ricompense, segrete e serrature sono cambiati il 2026-12-22: valgono i numeri di `bilanciamento-stanze.md`.

Stato: prima versione approvata e fatta il 2026-12-20. **Revisione 2 (percorso ramificato) approvata dall'utente il 2026-12-20**: le
regole qui sotto valgono dove la revisione non dice altro.

## Revisione 2 — percorso ramificato (richiesta dell'utente, 2026-12-20)

Cosa cambia rispetto alla prima versione:

- **Niente scelta del tipo alla porta.** Ogni porta inesplorata ha già il suo tipo di stanza, deciso dal seed
  quando nasce la stanza in cui si trova. Il giocatore sceglie solo quale porta attraversare. Il pannello a due
  carte sparisce: cammini contro la porta (a stanza pulita) ed entri.
- **Il tipo si vede sulla porta.** Sopra ogni porta inesplorata c'è l'icona della stanza (combattimento con la sua
  ricompensa, élite, maledetta, negozio, evento "?", fonte, mini-boss, Anticamera). Lo stesso sulla minimappa.
- **Le porte non prese si chiudono.** Quando attraversi una porta inesplorata, tutte le altre porte inesplorate della
  stanza da cui esci si chiudono per tutta la run (spariscono dal muro). La mappa diventa un percorso che si
  ramifica una volta sola per stanza: dietro di te resta solo la strada che hai fatto.
- **Si torna indietro lungo il percorso.** La porta da cui sei entrato resta aperta: puoi tornare nelle stanze già
  visitate (oggetti lasciati a terra, negozio), ma i rami scartati restano chiusi.
- **Le stanze scartate restano sulla minimappa, sbarrate da una X**, con l'icona del loro tipo (come nello schizzo
  dell'utente). Le loro celle restano occupate: il percorso non ci passa sopra (salvo l'ultimo ripiego qui sotto).
- **Stanze uniche scartate = sparite per il piano.** Negozio, evento "?", fonte e mini-boss: se una porta te ne
  offriva uno e prendi un'altra porta, quel tipo non compare più in questo bioma. Al bioma successivo tornano nel
  pool. Due porte della stessa stanza non offrono mai lo stesso tipo unico.
- **Un solo incontro "?" per piano** (`LIMITS.event = 1`): visitato o scartato, non ricompare fino al bioma dopo.
- **Mini-boss = stanza unica.** Compare dietro una porta dalla scelta ⌈N/2⌉ in poi (al più una porta per stanza);
  se lo scarti, sparisce per il piano. Se lo prendi, la stanza dopo offre negozio e/o fonte (se non sono già spariti).
- **Il boss resta obbligatorio.** Dopo N scelte (7–8) la stanza in cui entri ha una sola porta nuova, l'Anticamera, e
  da lì il boss.
- **Mai bloccati.** Una porta nasce solo verso una cella che ha almeno un'altra cella libera accanto. Se una stanza
  nuova restasse comunque senza uscite, ne riceve una verso una cella sbarrata (che torna libera) e, come ultimo
  ripiego, fuori dal limite 9×9.
- **Codice.** La porta inesplorata porta con sé la sua offerta (`d.offer`); le porte chiuse hanno `closed`. La mappa
  ricorda `banned` (tipi unici spariti) e `ghosts` (celle sbarrate con il loro tipo). `open_door(m, stanza, porta)`
  non ha più l'indice dell'opzione; la fase `door` del mondo e il pannello dell'HUD vengono tolti. Il bot sceglie la
  porta col tipo che gli conviene di più. Test e golden `*_gd.json` da rifare.

Restano come prima: griglia e seed, stanze grandi (2×1, 1×2, 2×2), stanze segrete dalle crepe, backtracking con lo
stato delle stanze, camera, minimappa in alto a destra e mappa nella pausa, checkpoint v2.

Oggi ogni bioma è una mappa a strati (Slay the Spire): dalla stanza si esce solo dal muro in alto, e ogni porta
porta a una stanza dello strato dopo. Non si torna indietro. La nuova mappa è una **griglia esplorabile** che
nasce mentre giochi: ogni porta nuova chiede quale stanza vuoi dietro, e la stanza si genera in quel momento.

---

## 1. Regole di generazione

- **Griglia per bioma.** Celle intere `(x, y)`; la stanza iniziale sta in `(0, 0)`. Limite 9×9 celle (−4…4) per
  tenere piccola la minimappa.
- **Uscite casuali.** Quando una stanza nasce, tira quante uscite *nuove* ha oltre a quella da cui sei entrato:
  1 (35%), 2 (45%) o 3 (20%). Le direzioni (N, S, E, O) si scelgono a caso fra le celle libere accanto.
  La stanza iniziale ha 2–3 uscite.
- **Mai bloccati.** Se dopo la nuova stanza la mappa non avesse più porte inesplorate, la stanza riceve per forza
  un'uscita su una cella libera. Se non c'è nessuna cella libera (caso quasi impossibile), nel pavimento compare una
  botola che porta all'anticamera del boss.
- **Aggiornamento: le stanze vicine si collegano.** Quando apri una stanza che tocca altre già aperte, nasce una porta
  verso ognuna (`_link_neighbours`), anche dove c'era una porta chiusa. Fa eccezione il boss, raggiungibile solo
  dall'Anticamera. La regola qui sotto vale quindi solo per il primo collegamento.
- **Albero, niente anelli.** Una porta collega solo la stanza madre alla figlia. Due stanze accostate senza porta
  restano separate da un muro: si torna indietro per la strada fatta.
- **Seed deterministico.** Tutto deriva da `seed::mappa::bioma`, dalla cella e dalla direzione della porta:
  le opzioni di una porta non cambiano se esplori in un altro ordine, e le stesse scelte danno la stessa mappa.
  Le azioni di combattimento non spostano la mappa, come oggi.

## 2. Scelte prima del boss

- Ogni porta inesplorata aperta è **una scelta**. Un bioma ne concede **N = 7 o 8** (`roomsMin − 1` …
  `roomsMax − 1`, tirato col seed). Il Silenzio: 0 scelte.
- Dopo N scelte **tutte** le porte inesplorate rimaste offrono un'unica stanza: l'**Anticamera** (negozio con
  fontana, come l'ultimo strato di oggi). L'Anticamera ha una sola porta, col teschio: il **boss**.
  Puoi ancora tornare indietro nelle stanze già viste (per esempio al negozio), ma ogni porta nuova porta al boss.
- Durante il boss le porte sono chiuse. Dopo il boss si passa al bioma dopo, come oggi.
- **Mini-boss:** alla scelta ⌈N/2⌉ una delle due opzioni è il mini-boss. Se la rifiuti torna alla scelta
  successiva; rifiutata due volte, sparisce. La porta subito dopo il mini-boss offre **Bottega o Fonte**, come lo
  strato di riposo di oggi.
- Una run vista dall'alto: inizio → 7–8 stanze scelte (dentro c'è il mini-boss) → anticamera → boss. È lo stesso
  ritmo di oggi (9–10 stanze più il boss), più il tempo per tornare indietro.

## 3. Tipi di stanza e pesi

Ogni porta offre **2 opzioni diverse**, estratte senza ripetizione:

| Opzione | Peso | Da quale scelta | Note |
|---|---|---|---|
| Combattimento | 50 | 1 | Ricompensa estratta come oggi (Timbro 28, reliquia 28, note 20, cura 15, partitura 9) e **mostrata sull'opzione** |
| Élite | 10 | 3 | Nemici élite, ricompensa doppia |
| Maledetta | 6 | 2 | Una Dissonanza all'ingresso, ricompensa doppia |
| Evento "?" | 14 | 2 | Evento casuale, al più 3 per bioma |
| Bottega | 8 | 3 | Al più 1 per bioma (l'Anticamera non conta) |
| Fonte (riposo) | 8 | 3 | Al più 1 per bioma |

- Se le ultime due stanze scelte non erano combattimenti, almeno un'opzione è un combattimento (o un'élite o una
  maledetta).
- La **stanza segreta** resta com'è: una crepa nel muro di una stanza di combattimento (35% dalla scelta 2).
- La stanza iniziale è quella di oggi: combattimento con ricompensa di un Timbro.
- La **profondità** di una stanza (che decide nemici e rarità) è il numero della scelta che l'ha creata:
  inizio 0, poi 1…N, anticamera N+1, boss N+2. Così le formule di oggi su `depth` non cambiano.

## 4. La scelta alla porta

- **Porte su quattro muri.** Le porte stanno al centro di ogni muro di cella: in alto, in basso, a sinistra, a
  destra. Attraversi la porta nord di una stanza ed entri dalla porta sud della stanza dopo. Le porte si aprono
  quando la stanza è pulita, come oggi.
- **Porta inesplorata:** chiusa da una grata, con un "?" sopra. Quando le cammini contro (a stanza pulita), il
  gioco si ferma e sopra la porta compare un **pannello con due carte**. Ogni carta ha l'icona del tipo, il nome
  e la ricompensa: per esempio *Combattimento · reliquia* e *Evento ?*.
  - **Tastiera:** ←/→ (o A/D) per scegliere, Interagisci per confermare, Esc o allontanarsi per annullare.
  - **Controller:** levetta o croce ←/→, **A** per confermare, **B** per annullare.
  - **Mouse:** clic sulla carta.
- Confermata la scelta, la stanza nasce e ci entri subito. Annullando, l'eroe fa un passo indietro e la porta resta
  da scegliere: le due opzioni sono fisse, non si rimescolano.
- **Porta già esplorata:** mostra l'icona della stanza che c'è dietro. Ci passi attraverso senza pannello.
- Nella sim è una fase nuova, `phase = "door"`, gemella di `"event"`: usa lo stesso `InputFrame.choose`
  (0 o 1; −2 annulla). Il bot e i replay passano di lì.

*Alternativa scartata:* porta sdoppiata (passi a sinistra o a destra per scegliere). È più "fisica", ma con il
pixel art a 480×270 le due metà sono strette e ambigue col controller.

## 5. Backtracking: cosa resta nelle stanze

- Una stanza pulita **resta pulita**: niente nemici di nuovo, porte aperte.
- Le cose lasciate a terra (note, reliquie non prese, cure) **restano lì** quando torni.
- La Bottega ricorda i piedistalli comprati e i rilanci; la Fonte e l'altare dell'evento ricordano se li hai usati;
  la crepa ricorda se è aperta.
- Il cronometro, le zone di silenzio e le campane della stanza ripartono da zero (sono legati ai nemici, che non ci
  sono più).
- Tornando in una stanza **non** scatta l'effetto "entri in una stanza" delle reliquie (rintocco del Campanaro,
  Fiato pieno…): conta solo la prima volta. Così tornare indietro non diventa un trucco.

## 6. Grandezze delle stanze e camera

- **1×1** come oggi (480×270, arena 448×232). **2×1** (largo, 960×270), **1×2** (alto, 480×540) e **2×2**
  (960×540). Come in Isaac, una stanza grande ha una porta possibile per ogni cella su ogni muro.
- Solo i **combattimenti normali** possono essere grandi, dalla scelta 2: 1×1 70%, 2×1 o 1×2 22%, 2×2 8%, se le
  celle sono libere. Inizio, élite, boss, mini-boss, negozio, fonte, eventi e segrete restano 1×1.
- **Template:** una stanza grande cuce insieme i template 1×1 del bioma (uno per cella, ognuno specchiato a caso) e
  toglie i muri in mezzo. Niente template nuovi da disegnare; `rooms_gd.json` (panche, sarcofagi) vale cella per
  cella. In tutte le stanze gli ostacoli a meno di 28 px da una porta vengono tolti, perché i template di oggi
  lasciano libero solo il passaggio in basso e in alto.
- **Nemici:** una stanza 2×1 o 1×2 ha un'ondata in più; una 2×2 ne ha due in più e una seconda ricompensa.
- **Camera:** segue l'eroe e si ferma ai bordi della stanza. In una 1×1 resta ferma, come oggi. L'HUD non si
  muove.
- **Codice:** oggi i confini dell'arena sono costanti (`SimConst.ARENA_*`). Diventano i confini della stanza
  (`w.arena`) in mondo, nemici, combattimento, echi, campane e vista. I boss restano 1×1 e tengono le costanti:
  `boss_sys.gd` non si tocca.

## 7. Minimappa

- **Aggiornamento 2026-12-23, stanze separate** (richiesta dell'utente). Le celle hanno 3–4 px di spazio, attraversati
  da un corridoio: grigio fra stanze collegate, d'oro verso una porta da aprire, spento verso una stanza scartata.
  La minimappa è 60×50; la mappa in pausa sceglie la misura più grande che ci sta (`MAP_FULL` in `hud.gd`). Anche la
  generazione tiene le stanze larghe: uscite, stanze grandi e boss preferiscono le celle che toccano meno celle
  occupate (`MapGen._crowding`). Numero di uscite, tipi e pesi non cambiano; gli anelli sono più rari.
- **In alto a destra**, sotto il nome del bioma: una finestra di 5×5 celle intorno alla stanza in cui sei.
  Ogni cella è 9×7 px, con 1 px di spazio fra le celle.
- Come in Isaac: la stanza **attuale** è bianca, le **visitate** grigio chiaro, le **porte inesplorate** sono un
  trattino sul bordo della stanza. Le stanze grandi sono rettangoli unici. Icone piccole per Bottega, Fonte,
  evento, élite, mini-boss, Anticamera e boss.
- Le scritte "uccisioni" e "accordi" a destra si spostano sotto la minimappa. "Stanza 3/10" diventa
  "Scelte 3/8".
- **Nella pausa**, la mappa intera del bioma in grande al posto della fila di reliquie (che va sotto il pannello).
- Prima di disegnarla mando alla sessione della Navata la proposta di colori e icone, per restare nella guida di
  stile.

## 8. Impatto

**Simulazione** (`sim/run/map_gen.gd` riscritto, `sim/world.gd`):
- `MapGen` non genera più tutto all'inizio: crea la stanza iniziale, le opzioni di una porta e la stanza scelta.
  La mappa diventa `{seed, biome, choices, n, cells, rooms}`. `rooms` sostituisce `nodes` (stesse chiavi di oggi più
  `cell`, `size`, `doors`, `state`); `layers` sparisce.
- `world.gd`: porte su quattro muri, fase `"door"`, ingresso dal lato giusto, stato delle stanze salvato all'uscita,
  confini dell'arena per stanza.

**Bot** (`sim/bot.gd`):
- A stanza pulita e bottino raccolto cerca la porta inesplorata più vicina (BFS fra le stanze), ci cammina e sceglie
  con `prefer_rewards` adattata alle due opzioni. Torna indietro solo per Bottega e Fonte quando servono.
- Dopo N scelte va verso l'Anticamera e il boss. Deve completare le run della simulazione come oggi.

**Salvataggi** (checkpoint in `world.gd`, `meta/run_save.gd`, `meta/profile.gd`):
- La mappa non si può più rigenerare dal seed, quindi il checkpoint la salva intera, con lo stato di ogni stanza.
  Formato `v: 2`. Un salvataggio `v: 1` (mappa vecchia) non si riprende: si vede il messaggio "impossibile
  continuare" che c'è già.

**Test:**
- `test_map.gd`: niente più `map_hash` sugli strati. Nuovi test: stesse scelte → stessa mappa; opzioni di una porta
  indipendenti dall'ordine; mai senza porte; boss dopo N scelte; mini-boss alla scelta ⌈N/2⌉; stanze grandi solo
  su celle libere; ostacoli tolti davanti alle porte. `maps_gd.json` registra un percorso fisso di scelte per seed.
- Backtracking: test sul bottino lasciato a terra, sulla Bottega ricordata e sul salvataggio `v: 2`.
- `test_bosses`, `test_endgame`, `test_relics`, `test_timbri`, `test_world` e i comandi di verifica di `app.gd`
  (`boss`, `room=`, `tpl=`) usano `map.layers` / `map.nodes`. Passano a funzioni di aiuto (`w.debug_room(kind)`,
  `w.debug_boss_room()`).
- **Golden, strada A:** rigenero da Godot `runs_gd.json`, `configs_gd.json`, `maps_gd.json` (ed eventualmente
  `builds_gd.json`) con `tests/gen_runs_gd.gd`. Aggiorno il README (argomento di verifica nuovo `door=1`, che apre
  subito il pannello di una porta per gli screenshot).

**Altre sessioni:**
- *Doni in oggetti:* `map_gen.gd` e `world.gd` si toccano entrambi. Chiedo prima di partire.
- *Navata:* porte su quattro muri e stanze grandi cambiano `_draw_doors`, `_draw_floor` e `navata_env.gd`. Io
  sposto i calcoli (posizioni, lati); a loro chiedo l'arte delle porte laterali e in basso, e del pavimento
  ripetuto nelle stanze grandi. Fino ad allora: porte laterali disegnate in modo semplice.
- *Boss:* nessun file comune; `boss_sys.gd` resta con l'arena fissa.

## 9. Ordine di lavoro

1. `map_gen.gd` nuovo + test della generazione (senza vista).
2. `world.gd`: porte su quattro muri, fase `"door"`, backtracking, checkpoint `v: 2`.
3. Pannello della scelta (HUD + input) e minimappa.
4. Bot, poi golden rigenerati e suite verde.
5. Stanze grandi e camera (la parte più larga: confini dell'arena in tutta la sim e nella vista).
6. Screenshot: minimappa, pannello della porta, stanza 2×2, mappa nella pausa.

## Domande per l'utente

1. **Numero di scelte:** 7–8 per bioma (lo stesso ritmo di oggi) va bene, o ne vuoi di più?
2. **Mini-boss:** opzionale (si può rifiutare due volte) come proposto, o obbligatorio?
3. **Stanze grandi:** tutte e tre (2×1, 1×2, 2×2) subito, o prima solo 2×1 e 1×2?
4. **Scelta alla porta:** pannello con due carte (gioco fermo), come proposto?

---

## Come è stata fatta (2026-12-20)

File: `sim/run/map_gen.gd` (riscritto), `sim/run/layout.gd` (`build_room`, `clear_doorways`), `sim/world.gd`,
`sim/bot.gd`, i confini dell'arena per stanza in `combat`, `enemy_sys`, `env_sys`, `echo_sys` e `weapons/campane`,
`view/world_view.gd` (porte su quattro muri, camera, pavimento delle stanze grandi), `game/hud.gd` (minimappa,
pannello della porta, `Hud.draw_map`), `game/game.gd`, `game/app.gd` (mappa nella pausa, argomenti di verifica) e
i testi in `i18n_*.json`. Test: `test_map` riscritto, `test_world` con porta, backtracking e stanza 2×2; gli altri
usano `w.debug_room(kind)` e `w.debug_boss_room()`. I golden `*_gd.json` sono rigenerati.

Differenze rispetto alla scheda:
- **Anelli.** Se una porta inesplorata dà su una cella che un'altra scelta ha appena occupato, diventa un passaggio
  verso quella stanza (come in Isaac), invece di restare un muro. L'Anticamera non ne riceve.
- **Le opzioni di una porta** sono fisse per quella porta e per il numero della scelta. Si rimescolano solo dopo che
  hai fatto un'altra scelta altrove (per esempio quando diventano "Anticamera").
- **Boss e mini-boss**: si compare sempre alla porta da cui si entra (2026-12-23; prima sempre dal fondo). Se la porta
  è in alto, il mini-boss aspetta in basso, così non te lo trovi addosso. I boss di fine bioma, spesso legati alla parte
  alta della stanza, non hanno mai la porta in alto.
- `map.nodes` resta il nome della lista delle stanze (lo usano molti test). Non c'è più `map.layers`.
- **Arte:** l'arte della Navata copre per ora solo le stanze 1×1 e le porte in alto. Le porte in basso e laterali e
  le stanze grandi usano il disegno semplice, finché la sessione della Navata non le rifà.
- **Mappa nella pausa:** a sinistra del pannello, in scala 1× (in quello spazio non ci sta il 2×).
- **Bilanciamento da rivedere:** in 8 run il bot ha 62 reliquie in media (prima circa 41), perché ci sono più stanze
  segrete e stanze grandi con due ricompense. Vanno calati i pesi delle segrete e delle 2×2 giocando.

Screenshot in `docs/plan/mappa-shots/`: `porta.png` (pannello della scelta), `minimappa.png`, `pausa.png`.

### Revisione 2, fatta (2026-12-20)

- `map_gen.gd`: `_roll_offers` dà il tipo a ogni porta quando nasce la stanza; `open_door(m, stanza, porta)` chiude
  le altre porte (`closed`), sbarra le loro celle (`ghosts`) e fa sparire i tipi unici scartati (`banned`). Contro i
  vicoli ciechi, una porta nasce solo verso uno spazio libero abbastanza grande da proseguire (`_room_ahead`); in
  600 mappe esplorate a caso nessuna si è bloccata.
- `world.gd`: niente più fase `door`; contro una porta inesplorata (a stanza pulita) si entra subito. `w.doors` ha
  anche `offer` e `reward`. Debug: `debug_room(kind)` (se nessuna porta lo offre, la prima porta riceve quel tipo),
  `debug_explore(n)`, `debug_frontier_room()`.
- Vista: `WorldView.offer_node` mette sopra la porta inesplorata l'icona del tipo; la minimappa disegna le celle
  offerte e quelle sbarrate (X rossa). Tolti il pannello a due carte e le sue stringhe `door.*`.
- Bot: sceglie la porta col tipo che gli conviene (stesso punteggio di prima). 8 run: 7 vittorie, una morte, nessun
  blocco; 58,8 reliquie in media.
- Screenshot rifatti in `docs/plan/mappa-shots/`: `porta.png` (tre porte col loro tipo), `minimappa.png`, `pausa.png`.

### Oggetti lasciati (richiesta dell'utente, 2026-12-21)

Una stanza già visitata con qualcosa da raccogliere lo mostra su minimappa e mappa della pausa (`Hud.left_behind`,
letto da `node.state`): reliquia, Partitura, cura o Note, il più prezioso. Contano anche i banchi non comprati (non il
cambio merce) e i resti di una stanza segreta, segnati sulla stanza con la crepa. Dove c'è già l'icona della stanza,
un bollino colorato nell'angolo. Fonti e altari non usati non contano.

## Chiavi di violino (richiesta dell'utente, 2026-12-21)

- **Porte chiuse a chiave:** Bottega ed evento "?" (`MapGen.LOCKED`, `offer.locked`). Anticamera, boss, mini-boss,
  fonte e combattimenti mai.
- **Mai bloccati:** ogni stanza ha almeno una porta nuova senza serratura, quante che siano le chiavi in tasca. Quindi
  una stanza con una porta sola non offre mai Bottega o evento; dopo il mini-boss, con una porta sola c'è la fonte (o
  un'altra stanza libera se la fonte è già uscita).
- **Uso:** camminando contro la porta con una chiave, la chiave si consuma subito e la serratura si apre sulla porta che
  hai davanti. Finché l'apertura non finisce (`World.UNLOCK_TICKS`, 60 tick = 1 secondo) la porta blocca, anche
  spingendo; poi si passa come da una porta normale, senza rilasciare il tasto. Nella stanza nuova non si ripete.
  Il tempo sta nella sim (`opening` nelle voci di `w.doors`), la vista lo segue: in pausa si ferma anche lei.
- **Allontanarsi:** durante o dopo l'apertura la porta resta aperta (`offer.locked = false`) e non chiede altre chiavi,
  anche tornando da un'altra stanza. Se si prende un'altra porta nuova, quella aperta si chiude come le altre scartate
  e la chiave è persa.
- **Salvataggio:** la run si salva all'ingresso di ogni stanza. Chi apre la porta ed esce dal gioco senza cambiare
  stanza ritrova la porta chiusa e la chiave in tasca.
- **Senza chiave:** lo spartito trema, scritta "SERVE UNA CHIAVE" e suono metallico. Una Bottega o un evento scartati
  spariscono per il bioma come prima.

Valori scelti da Claude, da confermare giocando (costanti in cima a `sim/world.gd`):

| Cosa | Valore |
|---|---|
| Chiavi all'inizio della run | 1 (`START_KEYS`) |
| Caduta a fine combattimento | 15% (`KEY_DROP`; col 30% il bot ne avanzava circa 8); il mini-boss la lascia sempre |
| Prezzo nella Bottega e nell'Anticamera | 30 Note (`KEY_PRICE`, con gli sconti) |
| Scorta per negozio | 2 (`KEY_STOCK`); il cambio merce non la rinnova |
| Fra un bioma e l'altro | le chiavi restano |

- **Vista:** `PixelArt.key_art` (chiave di sol con i denti di una chiave), spartito incatenato con lucchetto sulla
  porta (`view/door_lock.gd`; evento `doorUnlock` all'inizio dell'apertura), contatore sotto le Note, bordo d'oro sulla cella chiusa nella minimappa. Una chiave
  lasciata a terra, o non comprata, conta fra gli oggetti rimasti.
- **Salvataggio:** `keys` nel checkpoint v2; una run salvata prima delle chiavi riprende con 1.
- **Bot:** scarta le porte chiuse se non ha chiavi; in negozio compra prima una chiave se è a zero, poi una di scorta.
- **Test:** `test_keys.gd`. Screenshot `chiave-*.png` in `docs/plan/mappa-shots/` (argomento `serrature=<n>`).

## Icone delle stanze (2026-12-27)

- **Stanze normali:** niente icona sulla porta, luce del varco neutra e uguale per tutte (`WorldView.NORMAL_LIGHT`), cella vuota
  sulla mappa. La ricompensa è una sorpresa.
- **Stanze speciali:** un disegno 24×24 in stile «lume» davanti alla porta (`art/aseprite/oggetti/h_stanze.lua`, chiavi `cat:stanza_<tipo>:`,
  `WorldView.room_icon`). Bottega: banco con la tenda; Fonte: vasca con lo zampillo; evento: «?» con la testa di una nota
  per punto; Offertorio: cassetta con la nota che cade; Reliquiario: teca d'oro; élite: teschio rosso con le corna;
  maledetta: teschio viola sulle ossa; mini-boss: figura incappucciata; Anticamera e boss: teschio con la corona.
  Incontri: il volto di chi manca nel Sagrato, col suo attrezzo (`cat:stanza_<chi>:`): il Liutaio col violino, l'Archivista con
  penna e libro, la Campanara con la campana. Sulla mappa violino, libro e campana (`WorldView.MEET_ICONS`).
- **Élite e maledetta non dicono la ricompensa**, solo il teschio.
- **Mappa:** nelle celle da 9×7 sta solo un simbolo 7×7 (`PixelArt.ICONS`), diverso per ogni tipo.
- **Bot:** non conosce più la ricompensa, usa il valore medio dei pesi (`Bot.expected_reward`). Vittorie su 96 run
  (SIM500–SIM595): 14 prima, 15 dopo, cioè nessuna differenza misurabile.
- Immagini: `mappa-shots/porta.png`, `mappa-shots/icone-stanze.png`. Per rifarle: `explore=2 door offerte=shop,elite,combat`.

### Quando si vedono (2026-12-28, `view/door_signs.gd`)

- **In combattimento niente:** né icone, né colore della grata, né simboli sulla mappa per le porte di quella stanza (celle vuote).
  Resta visibile solo il lucchetto delle porte a chiave, che sta sulla porta.
- **A stanza pulita:** 16 tick dopo, le icone escono una ogni 8 tick dalla luce del varco (26 tick: crescono, saltano, si assestano) e
  restano sospese a 21 px dal muro, a tempo con la musica. I simboli sulla mappa compaiono con la prima. Una stanza senza
  nemici è pulita appena entri.
- **Passandoci sopra** si sciolgono in scintille; se ti allontani si riformano.
- **Verso una stanza già visitata** niente icona e luce neutra: il simbolo resta sulla mappa. Se torni in una stanza senza aver scelto,
  le icone ci sono già, ferme.
- **Incontri:** come le altre stanze speciali; la vecchia finestrella con la sagoma non c'è più.
- È solo vista. Tempi (`perf`): col bot e cinque Voci mediana 2,5 ms come prima; con tre icone ferme 3,0 ms contro 2,7.
- Animazione: `mappa-shots/icone-animate.gif`.
