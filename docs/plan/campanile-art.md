# Il Campanile Rovesciato: guida di stile

Il quarto livello allo stesso dettaglio di Navata, Canneto e Biblioteca. Qui ci sono solo le **differenze**: scala, contorni, profondità delle stanze, pose e tempi delle animazioni restano quelli di `navata-art.md`; la zona dei colpi e il modo di costruire una «pelle» di livello sono in `canneto-art.md` §6 e §7. La storia è in `storia-e-boss.md` §5, già approvata.

Stato: **guida approvata** (2026-12-26), con il sì alle tre domande in fondo. In gioco i passi 1, 2 e 3 del §10: rintocchi, campane e buche nuovi in tutti i livelli (`view/tolls.gd`); le otto stanze, quelle speciali, le porte e l'orologio (`view/campanile_env.gd`, arte da `art/aseprite/campanile_env.lua`). I dodici nemici (`art/aseprite/campanile_enemies.lua`), con zona dei colpi e vita. Del passo 4 sono in gioco il **Campanone** (`boss-redesign.md` §19), il **Contrappeso** (§20), il **Carillonista** (§21), l'**Orologio Rovescio** (§22) e lo **Scampanio** (§23), con le loro stanze: il passo 4 è completo. Anche i testi (passo 5) sono in gioco. **Il Campanile è completo.** Foto in `campanile-shots/`: `stanze.png`, `speciali.png`, `orologio_e_porte.png`, `stanza_grande.png`, `loggia.png`, `buca_da_vicino.png`, `campana_pose.png`, `rintocchi_altre_stanze.png`; i nemici: `nemici_pose.png`, `nemici_attesa.png`, `nemici_carica.png`, `nemici_morte.png`, `nemici_in_partita.png`, `zone_dei_colpi.png`.

---

## 0. Da dove partiamo

Foto di oggi: `campanile-shots/prima_tutte.png` (le otto stanze; quelle singole sono `prima_<stanza>.png`).

- **Non è rovesciato.** Pavimento a piastrelle, colonne in piedi, buio: potrebbe essere una cantina.
- **Le buche sono ellissi nere.** Nessun cielo, nessuna vertigine. L'avviso è un cerchietto arancio che quasi non si vede, eppure la buca ferisce.
- **Il disegno della buca è più basso della buca vera**: l'ellisse è alta l'80% del cerchio che ti respinge. Sopra e sotto ci si ferma contro niente.
- **I rintocchi sono beige**, vicini al colore delle Note da raccogliere. Quello che ti ferisce e quello che parte da te sono identici.
- **Il tempo delle stanze a tempo è solo una scritta**, «TEMPO 39», in un livello pieno di orologi.
- **I nemici sono sagome comuni ricolorate**: la stessa figurina tonda torna in più colori.

---

## 1. L'idea

Sotto la Biblioteca c'è il campanile della cattedrale, **appeso a testa in giù**: si cammina su quello che era il soffitto. Volte e costoloni sotto i piedi, travi di traverso, lampadari che spuntano da terra come cespugli di ferro. Le corde salgono e spariscono nel buio. Dove il pavimento cede, sotto c'è il cielo.

La sensazione è **vertigine**: finora sei sempre scesa, e in fondo trovi il cielo. La Navata ondeggia, il Canneto va a tempo, la Biblioteca è ferma. **Qui tutto pende dalla parte sbagliata.**

**La firma del livello: le cose cadono verso l'alto.** Polvere, calcinacci, gocce, schegge e scintille salgono. Quando la stanza è finita, il peso torna per un momento: la polvere scende, le corde si posano, e se c'è una campana **si raddrizza e suona una volta, giusta**. È lo stesso gesto con cui morirà il Campanone: chi arriva da lui l'ha già visto fare in piccolo.

---

## 2. Colori

**La regola principale: pietra fredda e spenta, bronzo caldo, cielo pallido.** Il bronzo è di chi suona, il cielo è di dove si cade.

Prova, oggi a sinistra e proposta a destra: `campanile-shots/prova_colori.png`. È una foto ricolorata: serve per i colori, non per le forme.

| Ruolo | Scala (scuro → chiaro) | Uso |
|---|---|---|
| Inchiostro | `#080a14` | contorni |
| Intonaco della volta | `#14171a` `#1b2023` `#23292c` `#2d3437` | pavimento |
| Costoloni | un tono sopra l'intonaco, con ombra sotto | le nervature della volta |
| Travi | scala `K.WOOD` ingrigita, primi tre toni | travi, ceppi, castello delle campane |
| Pietra delle pareti | scala `K.MARBLE`, toni bassi | bifore, cornici, balaustre |
| Bronzo | `#2a1c18` `#58432c` `#9a6a48` `#dba070` `#f8e0b8` | campane, battagli, nemici di bronzo: più rosso dell'ottone del Canneto |
| Verderame | scala `K.VERD`, a colature **verso l'alto** | sul bronzo vecchio |
| Ferro | scala `K.BLACK` | catene, perni, ruote |
| Corda | scala `K.HABIT` | corde, nodi, monconi |
| **Cielo** | `#1c2a36` `#2b3c49` `#3a4e5c`, bordo `#7f93a0` `#a9b8bc` | solo nelle buche e nelle bifore |

Regole:
- **Rosa `#ff5a7a` solo per il pericolo**, come sempre. Vale anche per l'avviso delle buche, oggi arancio.
- **Il cielo non è azzurro.** È grigio, prima dell'alba: l'azzurro `#6fd6ff` vuol dire «dalla mia parte». E non è mai chiaro al centro: con nuvole più luminose i proiettili rosa staccavano 2,2 a 1, così staccano 2,9. Resta il punto più debole, quindi il proiettile sopra una buca si guarda per primo.
- **Il viola resta del silenzio**, anche se qui le zone sono rare.
- **I nemici di bronzo** hanno sempre una parte che non è bronzo (legno, corda, ferro, stoffa) e un bordo chiaro: i toni scuri del bronzo da soli staccano dal pavimento 1,6 a 1.
- Il pavimento è un poco più chiaro di oggi. Su di esso il pericolo stacca 4,2–4,9 a 1, il bronzo dei rintocchi 5,6–6,5, l'avorio oltre 10. **Va giudicato in gioco**, non sulla carta.

---

## 3. Rintocchi, buche e tempo

Sono la meccanica del livello, quindi sono i disegni più importanti. **Le regole non cambiano**: stessi raggi, tempi e danni. Cambia come si leggono.

### Il rintocco

Un anello che si allarga fino a 220 px. Lo si attraversa con lo scatto. Ferisce te **e i nemici**: è un'arma per tutti e due, e oggi non si capisce.

| Stato | Come appare |
|---|---|
| Campana a riposo | appesa a rovescio, bocca in alto, battaglio dritto come un pistillo |
| Sta per suonare (il battito prima) | si inclina, il battaglio si alza, la corda si tende; un anello sottile le si stringe attorno |
| Anello che ti ferisce | onda di bronzo, polvere che salta, **filo rosa sul bordo esterno** |
| Anello che ti ha già preso | la stessa onda senza rosa: non può ferirti due volte |
| Anello tuo | il filo è **azzurro** |
| Colpisce un nemico | lì l'onda si accende e il nemico vibra |

- L'unico anello tuo di questo tipo è quello con cui il Campanaro, il personaggio giocabile, apre le stanze.
- **Vale in tutti i livelli**, dovunque compaia un rintocco, come è stato per le zone di silenzio.
- **L'onda resta sul pavimento**: ai muri si ferma, prima li attraversava. Il bronzo si attenua con la distanza, il filo rosa no, perché ferisce fino all'ultimo.
- La campana sta su un cavalletto. Dopo l'ultimo nemico aspetta 40 tick, si raddrizza in 20 e suona una volta (`Tolls.HOME_*`); la sua onda è piccola e senza filo.

### La buca

| Stato | Come appare |
|---|---|
| In arrivo (70 tick) | crepe che si allargano dal centro, intonaco che trema, **bordo rosa** che si completa in senso orario e si chiude quando la buca si apre; ne filtra luce |
| Si apre | i pezzi cadono verso il cielo, rimpicciolendo; una folata di polvere sale |
| Aperta | cielo che scorre piano, bordo spezzato con i mattoni in vista, luce fredda attorno |
| Ci passi sopra con lo scatto | la tua ombra sparisce per quell'istante |

- **Il disegno torna rotondo**, uguale alla zona che ti respinge.
- Fermano chi cammina, nemici compresi, ma non i proiettili.
- **L'unica cosa che cade verso il cielo** sono i pezzi di pavimento. Tutto il resto sale.

### Il tempo

`quadrante`, `cuspide` e `ingranaggi` sono a tempo: 45, 40 e 50 secondi. Se finisci prima c'è un mucchio di Note in più, se no arrivano tre rintocchi dal centro.

- La scritta resta. In più, sulla parete alta c'è **un orologio che gira all'indietro**: la lancetta arriva a mezzanotte quando il tempo finisce. Negli ultimi dieci secondi scatta a ogni battito.
- Nel Campanile l'orologio compare anche quando il tempo viene da una sfida o dal Contrappunto.
- Sta subito a destra della porta in alto: a sinistra lo copre la vita.

---

## 4. Luce

- **Fredda e dal basso**: buche, crepe e bifore. Più il pavimento cede, più la stanza si illumina: qui la luce arriva dal pericolo.
- **Una sola luce calda per stanza**. Canneto e Biblioteca ne hanno una sola fredda: qui è il contrario. È una lanterna, o l'ultimo lampadario acceso. Le fiamme puntano **verso il basso**.
- **La polvere sale** nei coni di luce, piano, in combattimento. A stanza finita scende.
- L'ombreggiatura degli sprite resta da in alto a sinistra: cambiano solo gli aloni. Alcuni di questi nemici tornano nel Silenzio, dove la luce è un'altra.

---

## 5. Pezzi da disegnare

**Pavimento (16×16)**: intonaco pulito (4), scrostato (3), con resti di affresco (4: stelle dorate sbiadite, un piede, un'ala, un pezzo di nuvola), costolone dritto e in diagonale, chiave di volta, trave di traverso (dritta, giunto, fine), crepa sottile (2), bullone (1).

Le **stelle dipinte** sono la prova che era un soffitto: chi le nota capisce il livello senza una parola. L'oro è spento, così non sembrano Note da raccogliere.

**Pareti**: bifora capovolta con il cielo in basso, muro di mattoni con anelli di ferro, scala a chiocciola appesa a testa in giù, ruota di campana con la corda, trave con corde che salgono, orologio, nicchia con un santo capovolto, balaustra, stemma.

**Ostacoli** (stessa base circolare di oggi):

| Raggio | Disegno |
|---|---|
| 7 | lampadario di ferro che spunta da terra; in `ingranaggi`, un perno con la sua ruota dentata |
| 8 | colonnina di pietra con il capitello in basso |
| 9 | argano con la corda avvolta |
| 9 (campane) | la campana capovolta nel suo telaio |

**Oggetti lunghi nuovi**, spessi 14 px:
- **Trave** 48×14: caduta di sbieco, ferri e chiodi in vista.
- **Ceppo** 40×14: il blocco di legno che reggeva una campana, con le staffe.
- **Ruota** 40×14: una ruota dentata coricata, che gira piano a scatti.

Fermano chi cammina e i proiettili, **non i rintocchi**: l'onda ci passa sotto. Si vede perché al suo passaggio sobbalzano.

**Porte**: una botola di assi tenuta da un contrappeso. Chiusa in combattimento, la corda è tesa; a stanza finita il peso sale e le assi si aprono. D'élite: ferro con le punte; maledetta: catene viola, come negli altri livelli; a chiave: una campanella senza battaglio con la toppa; murate: travi inchiodate di traverso. Segrete come negli altri livelli.

---

## 6. Le stanze

Colonne e campane restano dove sono. Quattro stanze ricevono ripari nuovi. Le altre quattro no: devono restare aperte per i rintocchi, oppure hanno già cinque o sei buche.

| Stanza | Che luogo è | Regola di oggi | Ripari nuovi (prima dello specchio) |
|---|---|---|---|
| `campanile` | l'arrivo: la grande volta stellata, una campana sola in alto al centro | 1 campana | — |
| `cella` | la cella campanaria: due campane, bifore su tutti i lati | 2 campane | 2 ceppi: (350, 92), (130, 184) |
| `scala` | la tromba delle scale: la chiocciola appesa gira tutto attorno alle pareti | 4 buche | 2 travi: (330, 96), (150, 184) |
| `quadrante` | dietro l'orologio: le ore dipinte a rovescio sul pavimento, la campana nel perno | 1 campana, 45 s | — |
| `loggia` | la loggia sul vuoto: balaustre, vento, cielo da tre lati | 1 campana, 6 buche | — |
| `cuspide` | la punta del campanile, il posto più basso: resta una luce sola | 3 buche, 40 s | 2 travi: (140, 170), (340, 170) |
| `ingranaggi` | la macchina dell'orologio: ruote nelle pareti che vanno all'indietro | 2 campane, 50 s | 2 ruote: (170, 96), (310, 180) |
| `castello` | il castello di travi che reggeva le campane, ora vuoto | 5 buche | — |

Spazi controllati sui dati delle stanze singole: almeno 45 px dalle colonne, 55 dalle campane, 64 dalla ricompensa, 73 dai punti d'ingresso, 63 dalle pareti. Le buche evitano da sole gli ostacoli, quindi anche i ripari. Le stanze grandi cuciono questi stessi pezzi e vanno provate a parte.

**Boss e mini-boss** avranno stanze dedicate, dipinte con la loro scheda. Oggi si combattono nella stessa stanza:

| Boss | Stanza |
|---|---|
| Campanone | la cella grande: il suo giogo in alto, sotto il pavimento solo il cielo |
| Orologio Rovescio | il quadrante: il pavimento è l'orologio, serve già alla fase 1 |
| Scampanio | la piazza dipinta: un affresco della festa sulla volta, con luminarie vere |
| Contrappeso | il pozzo dei pesi: catene, carrucole, i pilastri contro cui trascinarlo |
| Carillonista | la stanza del rullo: otto lastre di metallo a terra, una per nota |

Le mosse che hanno bisogno di regole nuove (`swing`, il rintocco che si chiude, `rewind`, `change`, `balance`, `tether`, `tune`) si decidono nelle schede, non qui.

**Stanze speciali**: bottega e offertorio nella stanza del campanaro, col letto inchiodato sopra la testa; fonte in una campana capovolta piena di pioggia, con le gocce che salgono; evento sotto l'affresco più intero; reliquiario fra i battagli appesi; segreta con l'unica campana **dritta** del livello; Anticamera con le corde tutte tagliate.

---

## 7. Nemici

Ruoli e animazioni come sempre: attesa, passo, carica, colpo, recupero, colpito, morte. Chi sono e come attaccano: `storia-e-boss.md` §5. Qui la regola visiva di ognuno. Danni, tempi e misure di gioco non cambiano.

| Nemico | Taglia | Materiale oltre al bronzo | Si riconosce da |
|---|---|---|---|
| Rintocco | piccolo | piedini di legno | campanella con le gambe, corre inclinata |
| Campanella | piccolo | manico di legno, nastro | sta sul manico, trema sempre |
| Lancetta | piccolo | ferro brunito | freccia lunga e sottile, in punta |
| Pendolo | medio | cassa di legno | il disco che dondola anche da fermo |
| Batacchio | pesante | ferro, cuoio | un pugno enorme su un corpo piccolo |
| Gargolla | medio | pietra, muschio | ali e collo lungo, bocca da grondaia |
| Carillon | medio | legno laccato, ballerina d'avorio | scatola aperta, la ballerina spezzata |
| Orologiaio | piccolo | panciotto, lente | un occhio enorme dietro la lente, chiave in spalla |
| Tiracorde | medio | saio, corda | aggrappato a una corda che sale fuori vista |
| Corda | piccolo | canapa | serpente sfilacciato, un nodo per testa |
| Cupola | pesante | tegole, rame verde | tetto con le gambe, croce storta |
| Bronzo | pesante | colature, terra di fusione | massa senza forma, metà campana |

- **Il segno comune: il moncone che sale.** Ognuno ha un pezzo di corda o di catena spezzata che **punta verso l'alto**, come se qualcosa lo tenesse ancora. È il segno del livello, come le braci nella gola nel Canneto e le bocche mancanti in Biblioteca.
- **La carica si legge dalla corda**: prima di colpire si tende e il corpo vibra, al colpo si allenta di scatto, nel recupero oscilla.
- **Morte**: la corda si affloscia, si sente un rintocco basso e il corpo **sale** nel buio rimpicciolendo, mentre a terra resta un'ombra che svanisce.
- **Zona dei colpi** per tutti e dodici in `enemies_gd.json`, e vita del livello in `HP_BY_BIOME` tarata col bot: **+10%**. Con la sola zona le stanze duravano il 6% in meno; con +10% il 3% in meno e quasi gli stessi colpi presi, con +15% il 3% in più ma più colpi presi (46 partite uguali, 140 stanze).
- **Gargolla, Carillon e Bronzo** compaiono anche nel Silenzio: lì si vedranno già quelli nuovi.
- **Prova di stile**: prima **Rintocco** (piccolo, in gruppo) e **Cupola** (enorme, lenta), in gioco accanto all'eroe. Se vanno, gli altri dieci.

**Nome nuovo**: il nemico *Campanaro* diventa **Tiracorde**, perché il Campanaro è un personaggio giocabile. Il codice interno resta `campanaro`.

**Fatto** in `art/aseprite/campanile_enemies.lua` → `enemy2_<id>.png`. Decisioni prese costruendo:
- **Bronzo più scuro della tabella**, con una sola striscia di luce netta: coi toni del §3 le campane piccole sembravano vasi di terracotta.
- **Campanella** sta sul manico con la bocca **in su**, come le campane rovesciate del livello: la corda le esce dal battaglio.
- **Bronzo** (il nemico) è diviso in due: davanti mezza campana col labbro netto, dietro la colata. Le crepe calde si accendono con la carica.
- **Morte** (`RISERS`, `_draw_rising` in `world_view.gd`): 42 tick di salita e 110 di ombra. I fotogrammi si rimpiccioliscono e si scuriscono già nel disegno, a farli salire è il gioco. Il rintocco basso (`fx.gd`) suona solo nel Campanile: nel Silenzio gli stessi nemici salgono, ma zitti.
- **Tiracorde**: la barra della vita sta sopra il cappuccio (`MARK_HEIGHT`), non in cima alla corda. Il nome in gioco è «Tiracorde» («Rope Puller»).

---

## 8. Come si costruisce

- Balaustre sul vuoto: tema con `"rails": true`. I pezzi `side_rail` e `bottom_rail` sono trasparenti fra le colonnine, dietro c'è il cielo. Una stanza grande usa la pelle nuova solo se tutte le sue parti hanno un tema.
- `view/campanile_env.gd`: la quarta «pelle» sopra `room_env.gd`, con i temi di ogni stanza in `THEMES`. Le stanze dei boss usano il tema comune finché non hanno la loro scheda.
- **Rintocchi e buche** in un file loro, `view/tolls.gd`, usato da tutti i livelli. La sim non cambia: sa già quando suona una campana, quando si apre una buca e se un anello può ancora ferirti. Per distinguere l'anello tuo da quello che ti ha già preso, la vista ricorda com'era quando è nato.
- Arte: `art/aseprite/campanile_env.lua` e `campanile_enemies.lua`, sugli strumenti di `lume_kit.lua`.
- Tema di una stanza: `paint` pitture a terra, `beams` travi di piatto, `ribs` nervature (con un peduccio dove finiscono sul pavimento), `side` muri laterali diversi. Una sola luce calda, nessuna nell'Anticamera; lo controlla `test_pelle_campanile`.
- Le ruote (pareti, perni, ripari) scattano di un dente a battito: all'indietro finché si combatte, per il verso giusto a stanza finita.
- Ripari in `rooms_gd.json`; `Layout.prop_circles` riceve `beam`, `yoke` e `gear`.
- **Cielo delle buche**: un'immagine sola già disegnata, che scorre dietro la forma della buca. Niente cielo calcolato a ogni fotogramma.
- **Effetto sui test**: i ripari cambiano le run del bot dal Campanile in poi. I confronti si rigenerano con `tests/gen_runs_gd.gd`, controllando che il bot non resti incastrato fra ripari e buche.

---

## 9. Fatto vuol dire

- Le 8 stanze, quelle speciali e una stanza grande fotografate in `campanile-shots/`, accanto a quelle di oggi.
- A colpo d'occhio si distinguono: rintocco che ferisce, già passato e tuo; buca in arrivo e aperta; nemico; riparo; Nota da raccogliere.
- Navata, Canneto e Biblioteca identici a prima, tranne rintocchi e buche dove compaiono.
- Test verdi.
- Fluidità misurata nel caso peggiore: 5 Voci che attaccano, due campane che suonano insieme, sei buche aperte, stanza piena, compresi i picchi al primo uso.

---

## 10. Ordine

1. Rintocchi e buche nuovi, e l'ambiente di **una stanza sola**, `loggia`: è l'unica con campana e buche insieme. Si guarda in gioco e si approva.
2. Le altre sette stanze, le porte, l'orologio delle stanze a tempo e le stanze speciali.
3. Rintocco e Cupola, poi gli altri dieci nemici, zona dei colpi e vita.
4. I boss uno alla volta, ognuno con scheda, approvazione e costruzione: **Campanone**, **Contrappeso**, **Carillonista**, **Orologio Rovescio**, **Scampanio**.
5. I testi, in italiano e inglese: codex dei boss, «Tiracorde», battute della Campanara che mancano (Contrappeso e Carillonista), consigli ricontrollati sulle regole nuove. **Fatto**, in `bosses_gd.json`. Codex di Contrappeso, Carillonista, Orologio Rovescio e Scampanio; il Campanone non ha una pagina `codex`, perché la sua storia è il frammento che c'era già. Della Campanara: consiglio dopo la sconfitta e battuta dopo la vittoria per i due mini-boss; gli altri consigli sono ancora veri e non cambiano. Nel codex Campanone, Orologio e Scampanio si vedono montati e interi (`PixelArt.boss_still`), e nessun nemico esce più dalla sua casella (`PixelArt.enemy_still`).

---

## Domande

1. **La firma**: tutto sale, e a stanza finita la campana si raddrizza e suona giusta.
2. **I nemici muoiono salendo** nel buio, invece di lasciare un pezzo a terra come negli altri livelli.
3. **Il filo rosa sui rintocchi** in tutti i livelli, azzurro se l'anello è tuo.

Approvate tutte e tre il 2026-12-26.
