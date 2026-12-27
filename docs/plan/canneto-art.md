# Il Canneto d'Ottone: guida di stile

Il secondo livello allo stesso dettaglio della Navata. Qui ci sono solo le **differenze** rispetto a `navata-art.md`: scala, contorni, profondità delle stanze, pose e tempi delle animazioni restano quelli (§1, §3, §4, §8). La storia è in `storia-e-boss.md` §3.

Stato: **approvata** (2026-12-23). In gioco: §9, passi da 1 a 10 (ambiente, dodici nemici, Ottonaio, Trombettiere, Ventilabro, Timpanista, Fanfara) e i testi. **Il Canneto è completo.** Foto: `canneto-shots/` (`stanza_*`, `speciale_*`, `grande_*`, `porte_*`, `nemici_*`).

---

## 0. Da dove partiamo

Foto di oggi: `canneto-shots/prima_canneto.png`, `canneto-shots/prima_consolle.png`.

- **È tutto dello stesso marrone.** Pavimento, colonne e canne d'organo si confondono: l'oggetto più importante della stanza, la canna che spara, non si stacca.
- **I nemici sono sagome comuni ricolorate**: Tromba e Cornetta sembrano la Sordina e lo Stonatore di una volta.
- **Porte e grate sono blu**, cioè della Navata.
- **La canna accordata è gialla**, come l'ottone e come i tuoi colpi: si capisce soprattutto dalla scritta «ACCORDATA!».

---

## 1. L'idea

Una **fonderia abbandonata che continua a lavorare**. L'ottone è cresciuto come canne di palude: spunta dalle fughe del pavimento, si piega sotto le volte, copre le macchine. L'acqua della Navata gocciola dall'alto ed evapora.

La sensazione è **calore senza persone**. Tutto si muove a tempo e nessuno lo suona.

**Il battito si vede.** A ogni battuta le canne vibrano di un pixel, i mantici sulle pareti si comprimono e i crogioli danno un guizzo di luce. È la firma del livello, ed è anche utile: canne e nemici attaccano a tempo.

---

## 2. Colori

**La regola principale: il pavimento è freddo e scuro, l'ottone è caldo e chiaro.** Il calore viene dalla luce e dal metallo, non dalle piastrelle. Così il Canneto resta dorato ma ogni cosa si stacca.

| Ruolo | Scala (scuro → chiaro) | Uso |
|---|---|---|
| Inchiostro | `#080a14` | contorni |
| Mattone di fuliggine | `#0c0e14` `#12141c` `#1a1c28` `#22242f` | pavimento |
| Mattone delle pareti | `#1c1620` `#30242c` `#4a3638` `#6a4c44` | pareti, archi, forni |
| Ottone | scala `K.BRASS` di `lume_kit.lua` | canne, strumenti, tubi, grate |
| Verderame | scala `K.VERD` | ossido dove gocciola l'acqua: il «muschio» del livello |
| Ferro | scala `K.BLACK` | incudini, catene, telai |
| Legno bruciato | scala `K.WOOD` | casse, mantici, rastrelliere |
| Metallo fuso | scala `K.FIRE`, dal quarto tono in su | crogioli e colate |
| Vapore | `#b4bcd0` al 10–25% | sbuffi e foschia |

Regole:
- **Rosa `#ff5a7a` solo per il pericolo**, come nella Navata. Il metallo fuso resta arancio-giallo e non scende mai verso il rosso.
- **Il metallo fuso acceso non sta mai dove si cammina**, se non fa danno. Nelle stanze comuni è nelle pareti, nei margini o sotto una grata. Nell'arena compare solo come attacco dell'Ottonaio, con il suo avviso rosa.
- **Canna accordata: azzurro delle Voci `#6fd6ff`**, non più giallo. Vale per la luce della canna e per i colpi che spara per te. «Azzurro» vuol dire già «dalla mia parte».
- **I nemici d'ottone** hanno sempre una parte che non è ottone (stoffa di divisa, smalto, legno, cuoio), così non si confondono con le canne.
- Il pavimento più chiaro (`#22242f`) stacca dall'ottone poco più di quello di oggi in luminosità (contrasto 5,3 contro 5,1): la differenza la fa la tinta, fredda contro calda. **Va giudicato in gioco**, non sulla carta.

---

## 3. Luce

- **Dal basso e dai lati**, al contrario della Navata, dove scende dalle vetrate. Le sorgenti sono bocche di forno, crogioli e grate illuminate. L'ombreggiatura degli sprite resta quella di sempre, da in alto a sinistra: cambiano solo gli aloni.
- **Forno** nella parete alta: alone caldo largo sul pavimento, che pulsa col battito.
- **Grate nel pavimento** con bagliore basso: pochi pixel, niente zone accese che sembrino pericolo.
- **Vapore**: sbuffi brevi dalle fughe, sempre dopo un battito. Mai sopra proiettili e telegrafi: si disegna sotto i personaggi.
- **Una sola luce fredda per stanza**: la goccia o il filo d'acqua che scende dalla Navata. Ricorda da dove vieni.

---

## 4. Pezzi da disegnare

**Pavimento (16×16)**: mattone pulito (4), consumato (3), crepato (3), con ottone colato nelle fughe (3), verderame (3), grata illuminata (1), germogli d'ottone bassi (3), binario del carrello (dritto e fine corsa), macchia di fuliggine (2).

**Pareti**: mattone semplice, arco con forno acceso, arco spento, mantice che si comprime, fascio di tubi, strumenti appesi, stampi appesi, canne cresciute dal muro, catene.

**Ostacoli** (stessa base circolare di oggi):

| Raggio | Disegno |
|---|---|
| 7 | ceppo con incudine |
| 8 | fascio di canne selvatiche, oppure colonna di mattoni fasciata d'ottone |
| 9 | crogiolo coperto |
| 10 | campana di grammofono piantata a terra |

**Oggetti lunghi nuovi** (come le panche, cioè file di cerchi):
- **Rastrelliera** 40×10: strumenti in fila, coperti di polvere.
- **Tubo a terra** 48×10: grossa canna caduta.
- **Staffa** 40×14: cassa da fonderia con lo stampo dentro.

**Porte**: arco di mattoni e saracinesca d'ottone fatta di canne affiancate. Aprendosi salgono una dopo l'altra, come una scala. Murate, a chiave, maledette ed élite hanno la versione del livello.

**Canna d'organo**, l'oggetto più importante. Quattro stati, tutti leggibili dalla sagoma oltre che dal colore:

| Stato | Come appare |
|---|---|
| A riposo | tre canne su una base di ferro, ottone medio |
| Carica (il battito prima) | si gonfia, le bocche si aprono, luce arancio che sale dal basso |
| Salva | contraccolpo di 2 px, sbuffo di vapore |
| Accordata | canne dritte e lucide, luce azzurra, una nota sopra |

La base cambia secondo lo schema di tiro: a croce, ad anello, a mira (un perno che gira verso di te), a ventaglio. Oggi sono tutte uguali.

---

## 5. Le stanze

Posizioni di canne e colonne invariate. Cinque stanze ricevono ripari nuovi, perché hanno canne che ti prendono di mira o poca copertura.

| Stanza | Che luogo è | Ostacoli | Ripari nuovi (prima dello specchio) |
|---|---|---|---|
| `canneto` | la palude d'ottone, il primo sguardo sul livello: canne ovunque ai margini, un sentiero in mezzo | fasci di canne selvatiche | — |
| `fanfara` | sala prove della banda: divise appese, leggii piegati, segni di marcia a terra | crogiolo usato come podio | 2 rastrelliere: (150, 138), (330, 138) |
| `mantici` | sala dell'aria: due mantici enormi nelle pareti laterali | colonne fasciate | — |
| `tubi` | intrico di tubature, vapore dalle giunture | colonne fasciate | 2 tubi: (240, 92), (240, 188) |
| `registro` | quattro colonne attorno alla canna maggiore, pomelli dei registri alle pareti | colonne fasciate | — |
| `cassa` | magazzino degli stampi, una canna in ogni angolo | nessuno | 2 staffe: (160, 138), (320, 138) |
| `pedaliera` | pedali giganti nel pavimento, che si abbassano col battito (solo decorazione) | campana di grammofono | 2 rastrelliere: (120, 120), (360, 120) |
| `consolle` | la sala comandi: tastiera rotta nella parete, tre canne | incudini | 2 rastrelliere: (190, 116), (290, 116) |

Spazi controllati sui dati delle stanze singole: almeno 43 px dagli altri ostacoli, 36 dalla ricompensa, 43 dai punti d'ingresso. Le stanze grandi cuciono questi stessi pezzi: vanno provate a parte.

**Boss e mini-boss** hanno stanze dedicate, dipinte con la loro scheda:

| Boss | Stanza |
|---|---|
| Ottonaio | la fonderia: incudine, crogiolo, stampo vuoto sulla parete |
| Ventilabro | dentro l'organo crollato: lui è la parete di fondo |
| Fanfara | piazza d'armi con il percorso segnato a terra |
| Trombettiere | torretta del segnale |
| Timpanista | sala delle caldaie, due metà ben distinte |

**Stanze speciali**: bottega e offertorio con crogioli coperti e attrezzi; fonte e segreta con colonne verdi di ossido, gocce e canne; evento metà canne metà colonne; reliquiario con le divise della banda; Anticamera con catene e quattro forni. Le vasche usano l'acqua vera della Navata (`RoomEnv.draw_pools`).

**Porte**: grata di canne d'ottone; d'élite, ferro con le punte; maledetta, metallo viola; a chiave, assi color ottone con fascia di ferro. Murate e segrete come nella Navata.

---

## 6. Nemici

Ruoli e animazioni come nella Navata: attesa, passo, carica, colpo, recupero, colpito, morte. Chi sono e come attaccano: `storia-e-boss.md` §3. Qui la regola visiva di ognuno.

| Nemico | Taglia | Materiale oltre all'ottone | Si riconosce da |
|---|---|---|---|
| Tromba | piccolo | giubba rosso vino, spalline | campana puntata in avanti |
| Cornetta | piccolo | nappe blu | tre pistoni in testa |
| Ottavino | piccolo | legno nero e argento | sottile, sta in punta |
| Flicorno | medio | gualdrappa da parata | quattro zampe |
| Piatti | medio | cinghie di cuoio | due dischi, vuoto in mezzo |
| Sassofono | medio | gilè verde | la curva a S |
| Tuba | pesante | panciotto di velluto | la bocca enorme in alto |
| Trombone | medio | sciarpa grigia | la coulisse lunga come una lancia |
| Fagotto | pesante | legno rossiccio | il fascio di canne sulla schiena |
| Leggio | piccolo | ferro battuto e carta | il foglio aperto come ali |
| Bombarda | pesante | ferro nero | ruote da cannone |
| Cimbasso | pesante | smalto blu notte | piega bassa, vicino a terra |

- **Nessuno dentro**: le divise sono vuote, tenute su dal suono. Due braci nella gola dello strumento fanno da occhi: basse a riposo, bianche quando sta per colpire, spente quando muore. È il segno comune del livello.
- **La carica si legge dallo strumento**: la campana si alza e si allarga, i pistoni scendono, la coulisse si ritira, le canne del Fagotto si accendono, la Bombarda si impenna con la miccia accesa.
- **Fatto** in `art/aseprite/canneto_enemies.lua` → `enemy2_<id>.png`; le celle stanno in `enemies2.json`, condiviso con la Navata (ogni generatore tiene quelle degli altri). Mosse, danni e misure di gioco non cambiano.
- **Il rosso delle divise** è vino (`K.WINE`, toni bassi), lontano dal rosa di pericolo.
- **Morte**: il suono si spegne prima del corpo. Lo strumento emette un'ultima nota, si affloscia e resta a terra un pezzo di metallo che svanisce.
- **Prova di stile**: prima **Tromba** (piccola e veloce) e **Tuba** (grossa e lenta), in gioco accanto all'eroe. Se vanno, gli altri dieci.

### Zona dei colpi

Regola per **ogni nemico ridisegnato**, qui, nella Navata e nei livelli che verranno.

- Il **corpo** resta il cerchio ai piedi (`radius`): muri, ripari, distanza fra nemici, danno da contatto, onde e rintocchi usano solo quello.
- I **colpi del giocatore** (armi, proiettili, Voci, scoppi, stati ad area) usano la zona dei colpi: il cerchio allungato fino al busto. `sim/hurt_box.gd`, misure in `data/json/enemies_gd.json` come `[mezza larghezza, altezza]`, a cui si somma il raggio.
- La zona copre **busto e ventre**. Restano fuori pennacchi, coulisse, ali di carta, canne sulla schiena e di solito la cima della testa: un colpo che passa dietro la testa non deve contare. È simmetrica, quindi non cambia quando il nemico si gira.
- Contiene sempre il cerchio: nessun colpo che prima andava a segno può mancare.
- I nemici si colpiscono più facilmente, quindi hanno più vita: `HP_BY_BIOME`, +10% nella Navata, +25% nel Canneto e nella Biblioteca, +10% nel Campanile, tarati col bot. Il Silenzio vale 1: si tara quando si rifanno i suoi nemici.
- `test_colpi` fallisce se un nemico ridisegnato non ha la sua zona o se la zona esce dal disegno. Figura: `canneto-shots/zone_dei_colpi.png` (rosso il corpo, verde la zona).
- I boss tengono il cerchio: si decide boss per boss. L'Ottonaio ha la sua zona, `[8, 20]`; la vita dei boss si tara a parte, senza il bonus del livello.

---

## 7. Come si costruisce

Prima `navata_env.gd` faceva due lavori insieme: *come* si compone una stanza e *che aspetto ha* la Navata. Ora sono separati: `view/room_env.gd` (comune), `view/navata_env.gd` e `view/canneto_env.gd` (una «pelle» per livello). Il tema di ogni stanza del Canneto (pareti, canne, verderame, ottone, grate) sta in `CannetoEnv.THEMES`; quelle dei boss usano il tema comune finché non hanno la loro scheda.

1. **Parte comune**: pavimento cotto una volta per stanza, scelta delle pareti, porte in tutti gli stati, ostacoli, luci, stanze grandi.
2. **Parte del livello**: immagini, tema di ogni stanza, regole proprie (acqua per la Navata, battito e vapore per il Canneto).
3. **Prova che la Navata non è cambiata**: foto delle stesse stanze, con lo stesso seed e allo stesso fotogramma, prima e dopo. Devono essere identiche. Fatto: 27 su 27, fissando nella copia di prova il ritmo delle onde, che dipende dal numero interno degli oggetti di Godot.

**Condotti** (aggiunti nella prova): canali d'ottone nel pavimento portano l'aria a ogni canna: dalla consolle, dai mantici laterali (`mantici`), dalla parete (`tubi`, `registro`), dai pedali (`pedaliera`). In `canneto`, `fanfara` e `cassa` le canne stanno da sole; durante la carica ci corre una luce, arancio o azzurra se accordata.

**Muro destro**: era disegnato 16 px fuori vista, anche nella Navata; corretto per tutti in `RoomEnv.draw_floor`.

Arte: `art/aseprite/canneto_env.lua` e `canneto_enemies.lua`, sugli strumenti di `lume_kit.lua`. Ripari nuovi in `rooms_gd.json`; `Layout.prop_circles` riceve i tre tipi nuovi.

**Effetto sui test**: i ripari cambiano le run del bot dal Canneto in poi. I confronti registrati si rigenerano con lo script già usato per la Navata (`tests/gen_runs_gd.gd`), controllando che il bot non resti incastrato.

---

## 8. Fatto vuol dire

- Le 8 stanze, quelle speciali (bottega, fonte, evento, segreta) e una stanza grande fotografate in `docs/plan/canneto-shots/`, accanto a quelle di oggi.
- A colpo d'occhio si distinguono: canna a riposo, in carica, accordata; nemico; riparo; pericolo.
- Navata identica a prima.
- Test verdi.
- Fluidità misurata nel caso peggiore: 5 Voci che attaccano, 4 canne in salva, stanza piena, compresi i picchi al primo uso.

---

## 9. Ordine

1. Separare la parte comune, con la prova sulla Navata.
2. Ambiente di **una stanza sola**, `consolle`: ha canne, ripari e incudini. Si guarda in gioco e si approva.
3. Le altre sette stanze, le porte e le stanze speciali.
4. Tromba e Tuba, poi gli altri dieci nemici.
5. Scheda dell'Ottonaio: `boss-redesign.md` §9, approvata.
6. L'Ottonaio in gioco: fonderia dipinta (`ottonaio_room.lua`), tre forme, canne seminate.
7. Il Trombettiere: scheda in `boss-redesign.md` §10, torretta dipinta (`trombettiere_room.lua`), due forme. In gioco.
8. Il Ventilabro: scheda in `boss-redesign.md` §11, organo crollato dipinto (`ventilabro_room.lua`), tre forme. In gioco.
9. Il Timpanista: scheda in `boss-redesign.md` §12, sala delle caldaie dipinta (`timpanista_room.lua`), due forme. In gioco.
10. La Fanfara: scheda in `boss-redesign.md` §13, piazza d'armi dipinta (`fanfara_room.lua`), tre forme e la seconda fila. In gioco.
11. I testi, in italiano e inglese, in `bosses_gd.json`. Codex e titoli di fase dei cinque boss (aggiunti con ciascuno). Della Custode: consiglio dopo la sconfitta e battuta dopo la vittoria per Trombettiere e Timpanista, battuta dopo la vittoria per la Fanfara. Le battute che c'erano già non cambiano, come deciso nelle schede. I mini-boss battuti ora si contano nel codex: prima restavano a 0.
