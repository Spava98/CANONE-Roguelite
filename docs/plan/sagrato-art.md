# Il Sagrato: scheda

Rifacciamo l'hub di CANONE nello stile della schermata iniziale: stessa palette, stessa pietra con la luce a gradini, stessa vetrata. Dev'essere solenne e grande: un santuario allagato e silenzioso in cui l'eroe è piccolo. Demon's Souls è il riferimento per la sensazione, non per il disegno.

Stato: **approvato e in gioco** (2026-12-21).

I bozzetti sono fatti con i pezzi veri (`art/aseprite/sagrato.lua`), montati fermi da `sagrato_mock.lua`. Riflessi, raggi e candele nel gioco si muoveranno.

| | |
|---|---|
| Pianta intera | `sagrato-shots/pianta.png` |
| Dove si arriva | `sagrato-shots/1_arrivo.png` |
| Davanti al Portale | `sagrato-shots/2_portale.png` |
| Bottega e biblioteca | `sagrato-shots/3_biblioteca_bottega.png` |
| Organo e campane | `sagrato-shots/4_organo_campane.png` |
| Personaggi, con la Corifea per la misura | `sagrato-shots/personaggi.png` |

---

## 1. L'idea

Nel titolo una persona sola sta davanti a una vetrata, e nel riflesso c'è il coro intero. **Il Sagrato è quel luogo, visto da dentro.** Il giocatore lo riconosce, e tre cose del titolo diventano cose che si usano:

- **La vetrata è il Portale.** Ai suoi piedi c'è una soglia d'acqua che la riflette: si parte entrando in quella luce.
- **Il riflesso è il coro.** Nelle due vasche si vedono i coristi, che nella sala non ci sono.
- **Un pentagramma d'ottone** nel pavimento va dall'ingresso alla soglia. È anche l'indicazione della strada.

È una chiesa a transetto: una parete altissima con cinque arcate, un asse centrale e due vasche. Non ha pianta circolare, livelli sovrapposti, statue giganti né pietre di viaggio, quindi non ricorda il Nexus.

## 2. Pianta e misure

- **Stanza: 960×480**, cioè due schermate di larghezza e quasi due di altezza. Oggi è 480×270.
- **Parete: 212 px di altezza**, undici volte l'eroe (19 px). La vetrata da sola è di circa 170 px. Oggi la parete è di 22.
- **Zona percorribile**: x 24..936, y 214..464. Anche le vasche si attraversano: l'acqua è bassa e fa cerchi sotto i piedi.
- **Quattro colonne colossali** ai lati dell'asse. Il fusto si perde nel buio dopo circa 100 px, così danno altezza e coprono poco.

**Camera.** Segue l'eroe e guarda verso l'alto: l'eroe sta nella parte bassa dello schermo e l'architettura gli sta sopra. Davanti al Portale la vetrata entra tutta nell'inquadratura.

## 3. Dove sta ognuno

Si arriva a (480, 330), già con la vetrata davanti. I tempi sono a passo normale (98 px/s), senza scatto, fino a quando compare il tasto; sono calcolati dalle distanze, non misurati in gioco.

| Chi | Dove | Sfondo | Tempo |
|---|---|---|---|
| **Portale** | centro, soglia d'acqua | la vetrata | 0,6 s |
| **Maestro** | a sinistra della soglia | riscrive il canone al leggio | 0,7 s |
| **Eco** | centro, verso l'ingresso | specchio d'acqua rotondo | 0,5 s |
| **Archivista** (Codex) | arcata a sinistra | biblioteca fino al soffitto | 2,5 s |
| **Custode** (Organo) | arcata a destra | organo monumentale | 2,5 s |
| **Liutaio** (Leggio) | arcata in fondo a sinistra | bottega con gli strumenti appesi | 3,7 s |
| **Campanara** | arcata in fondo a destra | cella con la campana che suona | 3,7 s |

- **La scelta viene prima** (2026-12-22): dal menu si scelgono personaggio e Strumento, poi si entra nel Sagrato già con quelli. Al Portale ci si immerge nella pozza sotto la vetrata e comincia la run (`passaggi.md`).
- **Il Liutaio cambia personaggio e Strumento**: dice al massimo una battuta nuova per visita, poi apre subito la scelta. Un Leggio separato c'è stato per poco: era un doppione.
- **I bersagli di prova sono i suoi contrabbassi rotti**, piantati nella vasca davanti alla bottega: fermi e indistruttibili, si riflettono, oscillano e ogni colpo manda onde nell'acqua (`DUMMIES` in `hub_gd.json`). Stanno sotto la fila dei coristi per non coprirne il riflesso.
- **Passo più svelto nel Sagrato**: +25%, solo qui. Le cappelle più lontane scendono a circa 3 s, meno ancora con lo scatto.
- **Scorciatoia**: Tab, o Select sul pad, apre l'elenco delle stazioni e porta subito a quella scelta.

## 4. Luce, movimento, suono

| Cosa | Come |
|---|---|
| Vetrata | fredda a riposo. Avvicinandosi alla soglia si scalda d'oro; quando si parte si accende come nel titolo |
| Raggi | gli stessi del titolo, scendono fino al pavimento e scorrono piano |
| Vasche | riflesso vero della parete, con onde; coro, candele che galleggiano; passi, scie e schizzi sono la stessa acqua delle run (`view/water_ripples.gd`) |
| Cappelle | lumi caldi che tremolano: il caldo dice "qui c'è qualcuno" |
| Organo e campane | le bocche delle canne si illuminano a turno; le corde oscillano |
| Aria | pulviscolo nella luce |
| Personaggi | ognuno al lavoro, si gira solo quando gli si parla (§8). L'Eco resta la copia d'acqua che ripete i movimenti |

**Suono**: l'inno del titolo molto basso, come venisse da lontano, più i rintocchi della Campanara (§5).

## 5. Il Sagrato che cambia (approvato)

Si legge tutto dal profilo che c'è già: nessun salvataggio nuovo. L'inizio desolato e il ritorno dei personaggi sono in `sagrato-desolato.md` (attivo per i profili nuovi).

- **Ogni boss maggiore diverso riporta un corista** nel riflesso, alla prima uccisione; le successive non contano. Sono 14, sette per vasca: i tre di ogni bioma, il Silenzio e la Prima Voce. I miniboss non contano. All'inizio le vasche sono vuote.
- **Ogni bioma raggiunto accende** tre spicchi del rosone; il Silenzio accende il centro.
- **Gli acquisti all'Organo accendono** le canne, dal centro verso l'esterno.

Il rintocco speciale dopo la prima vittoria non serve più, perché la Campanara suona sempre.

### La Campanara

Tiene davvero la corda: campana, corda e braccia usano la stessa posizione, da 0 a 8. Suona sei rintocchi e riposa nove secondi. Si ferma se le si parla o se si apre un menu, e la campana rallenta da sola; se si parla con altri continua, più piano. Il volume dipende dalla distanza. La campana grande è intera, le due piccole nella parete sono mute.

## 6. Cosa cambia nel codice

- **Dati**: un nuovo `hub_gd.json` con posizioni, misure e colonne, come `rooms_gd.json`. `hub.json` viene dalla versione TypeScript e non si tocca.
- **Simulazione** (`world.gd`): nel modo "hub" i confini della stanza vengono dai nuovi dati, come nelle stanze grandi. Le collisioni restano cerchi. Le run non cambiano, quindi i confronti registrati restano validi.
- **Disegno**: un file nuovo, `view/sagrato_view.gd`. In `world_view.gd` solo i punti di aggancio e la camera dell'hub.
- **60 fps**: parete e pavimento sono due immagini ferme; acqua, raggi e lumi sono shader; si disegna solo ciò che è inquadrato. Misuro il tempo per fotogramma prima e dopo.
- **Test**: restano quelli di oggi, compresi "la A non fa scattare" e "il boss abbandonato non compare". Ne aggiungo per i confini, le stazioni raggiungibili e i tempi di percorrenza.
- **Altre sessioni**: avviso "Mappa esplorabile" prima di toccare `world.gd`.

## 7. Com'è andata

- **Fatto** (2026-12-21): sala, sei personaggi più l'Eco, campana, progressi, scorciatoia (Tab o Select), inno lontano, passo +25%.
- **Tempi per fotogramma** senza vsync, 2000 fotogrammi: Sagrato mediana 1,3–1,4 ms e 99% entro 2,0 ms, contro 0,9 ms della schermata iniziale. Per i 60 fps ne bastano 16,7. Si rimisura con `screen=hub perf`.
- **Test**: `test_sagrato.gd` e `test_app.gd::test_scorciatoia_stazioni`.
- **Non fatto**: il respiro dell'organo e il suono dell'acqua.

Schermate dal gioco: `sagrato-shots/gioco_*.png`. Gli altri file della cartella sono i bozzetti di partenza e non mostrano la corda né il coro nuovo.

## 8. I personaggi al lavoro (2026-12-22)

Ridisegnati con la resa della schermata iniziale (`lume_kit.lua`, `lume_figures.lua`) in `art/aseprite/sagrato_npcs.lua`: celle 76×60, piedi alla riga 58, `npcs.json` con la sequenza di lavoro (fotogramma, millisecondi) e i fotogrammi del dialogo.

| Chi | Cosa fa | Perché |
|---|---|---|
| **Liutaio** | di spalle al banco: pialla un violino, soffia via i trucioli, lo guarda controluce, lo batte e ascolta | "Corde nuove, ance pulite" |
| **Archivista** | di spalle allo scaffale: scorre i dorsi, sfoglia un libro, scuote la testa, lo rimette, cerca in basso | "Tutto ciò che incontri finisce in questi scaffali" |
| **Maestro** | scrive una battuta, la prova con la mano a occhi chiusi, scuote la testa, la cancella e butta il foglio | "Un canone non finisce: si risolve". Scelto dall'utente |
| **Custode** | sullo sgabello, di spalle: batte una canna, accosta l'orecchio, muove l'anello, ribatte; quando è giusta si accende | "L'Organo respira piano". Scelto dall'utente |
| **Campanara** | tiene la corda vera, come prima | §5 |

Liutaio, Archivista e Custode stanno a ridosso della parete (`HUB_POS`), e il banco dipinto è sceso all'altezza delle mani. Nei dialoghi si girano con i loro attrezzi attorno. Tempi: mediana 1,95 ms, massimo 4,7 ms.
