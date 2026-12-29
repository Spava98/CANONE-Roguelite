# Il Silenzio e la Prima Voce: guida di stile

L'ultimo livello, allo stesso dettaglio degli altri quattro. Qui ci sono solo le **differenze**: scala, contorni, pose e tempi delle animazioni restano quelli di `navata-art.md`; il modo di costruire una «pelle» di livello è in `canneto-art.md` §7. La storia è in `storia-e-boss.md` §6, già approvata.

Stato: **guida approvata** (2026-12-26), con il sì alle tre domande in fondo. In gioco i passi 1 e 2 del §10: **la Soglia, l'Anticamera, le porte, l'arrivo e i nemici sbiaditi e muti** (`view/silenzio_env.gd`, arte da `art/aseprite/silenzio_env.lua`). Foto in `silenzio-shots/`: `soglia.png` (in combattimento e finita), `soglia_da_vicino.png`, `soglia_finita.png`, `soglia_ritorno.png` (i ricordi che tornano uno alla volta). Passo 2: `anticamera.png`, `nemici.png` (sbiaditi, e la morte in righe). Passo 3: **il Silenzio e la sua stanza** (scheda in `boss-redesign.md` §24, foto in `boss-shots/silenzio/`). Passo 4: **la Prima Voce, con la Navata che torna** (§25, foto in `boss-shots/prima_voce/`). Passo 5: **i testi**, foto `testi.png`. **Livello completo.**

---

## 0. Da dove partiamo

Foto di oggi: `silenzio-shots/prima.png` (la Soglia in combattimento e a stanza finita, il Silenzio, la Prima Voce).

- **È solo buio.** Stesso pavimento a piastrelle degli altri livelli prima del rifacimento, quasi nero.
- **I quattro livelli ci sono già, ma non si vedono.** La Soglia ha una pozza, una croce di canne, una zona muta e una campana: una meccanica per livello. Sono in fila al centro, una sull'altra, e sembrano oggetti sparsi.
- **I nemici arrivano a colori pieni**, come se fossero a casa loro.
- **Il Silenzio è una sfera bianca** che fluttua e usa attacchi di altri boss.
- **La Prima Voce appare nella stessa stanza vuota**, senza che il luogo cambi.

Com'è fatto il livello: **tre stanze**. La Soglia, l'Anticamera (bottega e fonte) e la stanza finale. La Prima Voce arriva nella stanza finale, dopo il Silenzio, solo se hai già vinto con tutti e quattro gli Strumenti e sei al primo giro.

---

## 1. L'idea

Oltre il Campanile la cattedrale finisce. Restano una pagina nera, polvere chiara e cinque righi. **Non ci sono muri: il bordo della stanza è un pentagramma.** Dentro affiorano pezzi dei luoghi da cui sei passata, come ricordi, e svaniscono.

La sensazione è **assenza**. La Navata ondeggia, il Canneto va a tempo, la Biblioteca è ferma, il Campanile pende. **Qui manca tutto, tranne te.**

**La firma del livello: il colore torna dove canti.** Tutto è grigio tranne te, le tue Voci e il pericolo. Dove un colpo tuo o di una Voce va a segno, il ricordo lì vicino riprende colore per due battute, poi sbiadisce. Quando la stanza è finita, i quattro ricordi tornano interi e restano.

È anche la spiegazione del finale, data senza parole: il Silenzio è un luogo senza risposta, e la risposta sei tu. Nella stanza finale non ci sono ricordi, quindi non torna niente: lì il primo colore che non è tuo sarà la **Prima Voce**.

Prova: `silenzio-shots/prova_stanza.png`, combattimento a sinistra e stanza finita a destra. È un montaggio con disegni veri del gioco: serve per l'idea e i colori, non per le forme finali.

---

## 2. Colori

**La regola principale: nero caldo, bianco sporco e niente altro.** Il grigio tende all'osso, non al blu: il blu è già di Navata e Sagrato.

| Ruolo | Scala (scuro → chiaro) | Uso |
|---|---|---|
| Inchiostro | `#080a14` | contorni |
| Pagina nera | `#0e0e10` `#131314` `#18181a` `#1f1e20` | pavimento |
| Polvere di gesso | `#3a3936` `#5a5850` `#8c8a86` `#b9b5aa` | bordo della stanza, nemici, coro |
| Osso | `#d8d4c8` | righe che cadono, estremi del varco |
| **La nota** | `#fffaf0` | solo la nota tenuta: nient'altro è così chiaro |
| Ricordi | i colori del livello di provenienza | sbiaditi, pieni quando li risvegli |

Contrasti, calcolati sui colori della prova:

| | Sulla pagina nera | Sul chiaro (`#b9b5aa`) |
|---|---|---|
| Rosa del pericolo | 6,2 a 1 | 1,5 a 1 |
| Azzurro delle Voci | 11,2 a 1 | 1,2 a 1 |
| Grigio dei nemici | 5,4 a 1 | 1,7 a 1 |

Regole:
- **Dove si combatte il pavimento resta nero.** Sul chiaro non si legge più niente: il bianco sta solo ai bordi e dietro il coro, dove non si cammina.
- **Rosa solo per il pericolo, azzurro solo per te**, come sempre. Qui sono quasi gli unici colori, quindi il livello più spoglio può essere anche il più leggibile.
- **La linea del Silenzio ferisce**, quindi ha l'anima bianca e il **bordo rosa**. Quando nel finale non fa più male, il bordo rosa sparisce: è così che si capisce che la si può ascoltare.
- **I ricordi a colori restano scuri** (primi quattro toni della loro scala), per non coprire i proiettili.
- **Il viola resta delle zone mute**, anche nel ricordo della Biblioteca.

---

## 3. I quattro ricordi

Sono la meccanica del livello: ogni ricordo porta la sua, con le regole che conosci già.

| Ricordo | Dove | Cosa affiora | Meccanica |
|---|---|---|---|
| Navata | in alto a sinistra | lastre di pietra, un pezzo di vetrata riflesso | la pozza |
| Canneto | in alto a destra | mattoni blu, un canale spento | la croce di canne |
| Biblioteca | in basso a sinistra | assi, schede cadute | la zona muta |
| Campanile | in basso a destra | l'affresco, un costolone | la campana |

**Proposta: spostarle dal centro ai quattro angoli.** Oggi sono in colonna a x = 240, fra y 80 e 210, e la zona muta copre la pozza. Agli angoli ognuna ha il suo ricordo e il centro resta libero. Le regole non cambiano, ma il combattimento sì: il rintocco arriva a 220 px, quindi da un angolo non copre più tutta la stanza. **Fatto**: pozza (112, 80), canne (368, 80), zona muta (112, 196), campana (368, 196); se la stanza è specchiata si scambiano i lati e i ricordi le seguono. Col bot, 160 partite uguali: la stanza dura 36,4 secondi invece di 33,6 e i colpi presi scendono da 4,1 a 3,1, perché il rintocco non parte più dal centro. Se in mano risulta troppo facile si ritocca qui.

| Stato | Come appare |
|---|---|
| Spento | una chiazza grigia con i bordi sfrangiati a puntini |
| Risvegliato da un tuo colpo | il colore si allarga dal punto del colpo, resta due battute, si ritira |
| La sua meccanica sta per agire | si accende il **telegrafo di sempre**, a prescindere dal colore del ricordo |
| Stanza finita | i quattro si aprono interi, uno per battito, nell'ordine in cui li hai attraversati |

Il colore è **solo racconto**: non dà vantaggi e non annuncia pericoli. Chi non lo nota gioca allo stesso modo.

**Deciso costruendo**: un colpo apre un cerchio di 42 px (58 se pesante), al massimo otto insieme. Canne, campana e vasca si spengono e si accendono col loro ricordo, ma il preavviso è sempre a colori. Fra un ricordo e l'altro resta una striscia di pagina strappata.

---

## 4. Luce, aria, suono

- **Nessuna sorgente.** Il chiarore viene dai bordi, come se la pagina fosse bianca appena fuori. Attorno a te resta l'alone di sempre.
- **Righe che cadono**: gruppetti di cinque trattini color osso che scendono piano e si consumano prima di toccare terra. Lenti, sottili, mai sopra i proiettili.
- **La polvere non sale e non scende.** Sta ferma, e si sposta solo quando ci passi in mezzo.
- **I passi lasciano un segno** chiaro che sparisce dopo due battute: è lo stesso ritardo delle tue Voci, e prepara la mossa *Il tuo passo* della Prima Voce.
- **I nemici sono muti**, come da storia: niente versi né colpi loro. Restano i tuoi suoni, quelli delle Voci e il segnale di quando vieni ferita. Prima di togliere un suono va controllato, attacco per attacco, che ci sia già un segnale visivo: qui l'orecchio non aiuta. La musica del livello non cambia.
- **Niente musica** (2026-12-29): solo il cuore di chi gioca, un battito ogni due a stanza vuota e uno per battito in pericolo. Suonano i tuoi colpi e gli Accordi con le Voci. La musica torna quando canta la Prima Voce e quando lo batti.

---

## 5. Pezzi da disegnare

**Pavimento**: una pagina intera 480×270 invece di piastrelle, perché qui le stanze sono tutte 1×1: fibre di carta, macchie di gesso, righi cancellati con qualche nota che si indovina ancora.

**Bordo**: cinque righi che girano attorno alla stanza, spezzati e consumati. Quello di mezzo è intero, bianco e respira a battiti: **è la nota tenuta**, e ti accompagna dalla Soglia fino a lui. Nella stanza finale non è più sul bordo, perché è la linea che attraversa la stanza.

**Frammenti dei ricordi**: quattro immagini, una per livello, dipinte con i pezzi già fatti di quel livello. Ognuna ha una maschera a chiazze per crescere e ritirarsi.

**Ostacoli**: le due colonne della Soglia (raggio 8) sono **una colonna di pietra della Navata e una d'ottone del Canneto**, ognuna dalla parte del suo ricordo. Sono grigie e riprendono colore con lui, o se colpisci lì vicino. Stessa base di prima. All'inizio erano due grandi note di gesso: tolte il 2026-12-26 perché sembravano oggetti a caso.

**Porte**: una stanghetta di battuta che attraversa i righi. Chiusa, due stanghette fitte; aperta, i righi si interrompono e si passa. Quella del boss, nell'Anticamera, è la **doppia stanghetta di fine brano**, bianca: una sottile e una spessa.

**Arrivo**: la polvere che cade dal Campanile continua a cadere per qualche secondo, poi si ferma a mezz'aria. È color rame e diventa osso fermandosi. Il pozzo e la scena di discesa sono passati dal grigio viola al grigio osso.

---

## 6. Le stanze

| Stanza | Che luogo è | Che cosa cambia |
|---|---|---|
| **Soglia** | il bordo della cattedrale: quattro ricordi su una pagina vuota | le quattro meccaniche agli angoli |
| **Anticamera** | l'ultima pausa: bottega e fonte sono le uniche due cose rimaste, disegnate per intero, attorno niente | solo il disegno: tappeto con lanterna, l'unica luce del livello, e una vasca sulle lastre della Navata; le due colonne sono di Biblioteca e Campanile, spente |
| **Stanza finale** | il coro | dedicata, con le schede dei due boss |

Le altre stanze speciali qui non compaiono mai.

### La stanza del Silenzio

Prova: `silenzio-shots/prova_boss.png`.

Il coro occupa la parte alta, in controluce su una parete di chiarore: due file di figure nere, immobili, ognuna con la bocca aperta e un puntino bianco dentro. In mezzo una figura più grande, **senza volto**. Davanti, il pavimento nero è tutto tuo.

- **Il coro racconta quanto manca.** Le bocche si chiudono dai lati verso il centro man mano che la vita scende. Nella fase 2 tace una fila intera. La barra in alto resta.
- **Nessuna figura si muove**, mai. A muoversi è solo la linea. È l'unico boss così, e lo distingue da tutti gli altri.
- **«Ognuno lo vede diverso»**: due figure del coro hanno la sagoma di personaggi che conosci, scelti dal seme della partita. Senza volto e senza nome: chi le riconosce, le riconosce.
- Lo spazio per muoversi si accorcia in alto. Quanto, e come lo raggiungono le armi corte, lo decide la scheda.

### La stanza della Prima Voce

È la stessa stanza, svuotata: il coro non c'è più, la parete chiara nemmeno. Poi, una fase alla volta, **il luogo torna**:

| Fase | Il luogo |
|---|---|
| 1 | pagina nera; attorno a lei un cerchio di pavimento della Navata, a colori, che la segue |
| 2 | il cerchio lascia una scia dove passa: i suoi passi, e i tuoi |
| 3 | la Navata intera, com'era **prima della piena**: vetrata accesa, acqua bassa e calma |

Si chiude nel luogo da cui sei partita, finalmente in pace. La vetrata sta in alto e il pavimento resta scuro, per lo stesso motivo del §2.

---

## 7. Figure

### I nemici

I nove di oggi: Risacca, Basso, Tuba, Cimbasso, Copista, Censore, Gargolla, Bronzo e Carillon. **Nessun nemico nuovo e nessuna posa nuova**: stessi disegni e tempi, colori spenti. Prova, sopra come sono e sotto come diventano: `silenzio-shots/prova_nemici.png`.

- **Restano riconoscibili dalla sagoma**: è il motivo per cui ognuno ne ha una sua.
- **La carica resta a colori.** Braci, occhi e punte che si accendono prima di un colpo tengono la loro tinta: spegnerle toglierebbe un avviso.
- **I più scuri** (Censore, Bronzo, Basso) vanno schiariti più degli altri: nella prova si perdono un po'.
- **Morte**: riprendono i loro colori per un istante, poi si sfanno in righe che cadono. Niente spoglie a terra. Vale anche per quelli del Campanile, che oggi qui salgono.
- **Vita e zona dei colpi** restano quelle di oggi. Si ritoccano solo se il bot dice che la Soglia nuova dura troppo o troppo poco.
- I nemici chiamati dai boss seguono la stessa regola.

**Fatto** (`art/aseprite/silenzio_enemies.lua`): undici fogli `enemy2_<id>_off.png`, i nove più Rintocco e Tromba, chiamati dai boss. Restano a colori le tinte che il nemico accende in carica e a riposo non ha. Tutti sono portati alla stessa luminosità media, quindi i più scuri si schiariscono di più. Il cerchio che annuncia chi arriva e la barra della vita qui sono color osso: quello del Censore sul nero non si vedeva. **Muti**: tacciono carica, scatto, sparo, schianto, scudo, comparsa e morte; controllato che ognuno abbia già il suo segnale a terra (il Copista non ha mai avuto né carica né suono). Restano i suoni della stanza, del furto di una Voce e dei boss, che decideranno le loro schede.

### Il Silenzio

Sagoma nera con un filo di chiarore sul bordo. Il coro è fatto di sei sagome diverse, alternate. L'unica parte viva è la linea: bianca, con un tremito di un pixel. Colpito, non si muove lui: **trema la linea**.

### La Prima Voce

- La Corifea ragazza: stessa veste e stesso cappuccio della Corifea, più piccola, con i colori più pieni del gioco. Oggi è una bambina bionda in abito chiaro: **non si capisce che sei tu**.
- Usa le pose e lo scatto della Corifea, così il giocatore riconosce i propri gesti. Non porta un'arma: gli Strumenti che usa sono di luce.
- È la Corifea anche se giochi un altro personaggio.
- Le sue Voci sono **dorate**: l'azzurro resta delle tue. Nel finale lei sfuma nell'azzurro ed entra nel tuo coro.

---

## 8. Come si costruisce

- `view/silenzio_env.gd`: la quinta «pelle» sopra `room_env.gd`. Arte da `art/aseprite/silenzio_env.lua`, che prende pavimenti e pareti dai file dei quattro livelli: va rifatta se quelli cambiano.
- **Ricordi**: immagine già dipinta in due versioni, grigia e a colori, più poche maschere pronte per la crescita. Niente calcolo pixel per pixel durante la partita.
- **Nemici sbiaditi**: strisce già pronte, ricavate da `enemy2_<id>.png` con uno script. Nessun filtro in tempo reale.
- **Il colore che torna** è solo vista: legge i colpi già andati a segno, non tocca la simulazione e non usa numeri casuali della partita.
- **La Soglia** cambia in `rooms_gd.json`. Con i boss nuovi, è l'unica modifica che tocca le partite. I confronti del bot si rigenerano, controllando che gli altri livelli restino identici.
- Verbi nuovi dei boss, già approvati nella storia: `line`, `shade`, `fermata` per il Silenzio; `follow`, `call` per la Prima Voce. Regole e numeri vanno nelle loro schede.

---

## 9. Fatto vuol dire

- Soglia, Anticamera e stanza finale fotografate in `silenzio-shots/`, accanto a quelle di oggi.
- A colpo d'occhio si distinguono: tu, le tue Voci, un nemico grigio, un ricordo spento, uno risvegliato, un pericolo.
- Ogni attacco dei nove nemici si legge **a volume zero**.
- Gli altri quattro livelli identici a prima.
- Test verdi, compresi i confronti delle partite.
- Fluidità misurata nel caso peggiore: 5 Voci che attaccano, quattro ricordi accesi insieme, stanza piena, compresi i picchi al primo uso.
- Il finale provato con e senza Prima Voce, e dopo un «Da capo».

---

## 10. Ordine

1. **La Soglia**: bordo, pavimento, i quattro ricordi con il colore che torna, le meccaniche agli angoli. Si guarda in gioco e si approva.
2. L'Anticamera, le porte, l'arrivo dal Campanile e i nove nemici sbiaditi e muti.
3. Scheda del **Silenzio**, poi costruzione con la sua stanza.
4. Scheda della **Prima Voce**, poi costruzione con la Navata che torna.
5. I testi, in italiano e inglese: codex dei due boss e consigli del Sagrato ricontrollati sulle regole nuove. L'epilogo resta com'è, salvo contraddizioni. **Fatto**, in `bosses_gd.json`: codex dei due boss, con un conto loro (`boss.<id>.count`) perché non si «sconfiggono»; l'Eco spiega la regola del Silenzio alla prima sconfitta, Ombra e Punto coronato alla seconda, e la nota accesa dopo una sconfitta con la Prima Voce; descrizione del bioma. Epilogo, frammenti e battute dopo la vittoria riletti: nessuna contraddizione.

---

## Domande

1. **La firma**: tutto è grigio, e il colore torna dove tu e le tue Voci colpite. Va bene?
2. **La lunghezza**: propongo di lasciare il livello breve, con una sola stanza di combattimento prima del finale. Dopo quattro livelli pieni il vuoto si sente di più. L'alternativa è una stanza per ogni ricordo, cioè quattro combattimenti. Lo lascio breve?
3. **La Soglia**: posso spostare pozza, canne, zona muta e campana dal centro ai quattro angoli? Cambia un po' il combattimento, non le regole.

Approvate tutte e tre il 2026-12-26.
