# La Biblioteca Muta: guida di stile

Il terzo livello allo stesso dettaglio della Navata e del Canneto. Qui ci sono solo le **differenze**: scala, contorni, profondità delle stanze, pose e tempi delle animazioni restano quelli di `navata-art.md`; la zona dei colpi e il modo di costruire una «pelle» di livello sono in `canneto-art.md` §6 e §7. La storia è in `storia-e-boss.md` §4.

Stato: **guida approvata** (2026-12-24). In gioco i passi 1, 2 e 3 del §10: il silenzio nuovo (`view/silence.gd`, in tutti i livelli), le otto stanze, quelle speciali e tutte le porte (`view/biblioteca_env.gd`, porte in `view/room_env.gd`, arte da `art/aseprite/biblioteca_env.lua`, ripari in `rooms_gd.json`). I dodici nemici sono rifatti, con zona dei colpi e vita (§7). Passo 4 cominciato: il **Gran Bibliotecario** è in gioco (`boss-redesign.md` §14); così il **Rilegatore** (§15). anche il **Palinsesto** è in gioco (§16). E l'**Amanuense** (§17). E l'**Indice** (§18): i cinque boss ci sono tutti, il passo 4 è finito. Anche i testi (passo 5) sono in gioco. **La Biblioteca è completa.** Vasche e fonte sono d'inchiostro. Foto in `biblioteca-shots/`: `tutte_le_stanze.png`, `stanze_speciali.png`, `porte.png`, `porte_chiave_murata.png`, `grande_1x2.png`, `silenzio.png`, `nemici_*.png`, `zone_dei_colpi.png`.

---

## 0. Da dove partiamo

Foto di oggi: `biblioteca-shots/prima_biblioteca.png`, `biblioteca-shots/prima_lettura.png`.

- **È tutto viola scuro**: pavimento, muri, colonne. Anche il silenzio è viola scuro, quindi la meccanica del livello quasi non si vede.
- **Le zone di silenzio intermittenti si accendono senza preavviso.** Spente, sono un cerchio appena visibile.
- **Non c'è un libro.** Le stanze si chiamano «scaffali», «lettura», «legatoria», ma hanno solo colonne.
- **I nemici sono sagome comuni ricolorate**: Tomo, Ceralacca e Censore sono la stessa massa in tre colori.
- **Le aure di silenzio dei nemici e le zone della stanza si sovrappongono** in un groviglio di cerchi.

---

## 1. L'idea

Una **grande sala di lettura dove è vietato fare rumore, e nessuno ricorda perché**. Legno scuro lucidato, file di libri tutti bianchi, lampade d'ottone col paralume. È asciutta: dopo l'acqua della Navata e il calore del Canneto, qui c'è solo polvere.

La sensazione è **ordine senza vita**. Nella Navata tutto ondeggia, nel Canneto tutto va a tempo. **Qui è tutto fermo.** Le fiamme non tremano, la polvere sta sospesa, le pagine non si voltano. Si muovono solo i nemici, il silenzio e tu.

**La firma del livello: quello che suoni si scrive.** Quando un tuo colpo va a segno a tempo, sui libri e sui fogli vicini compaiono per un attimo righe d'inchiostro, poi svaniscono. Quando la stanza è finita, le fiamme ricominciano a tremare e le pagine restano scritte finché non esci. È solo decorazione, ma racconta il livello senza una parola: la Biblioteca non è vuota, è zittita.

---

## 2. Colori

**La regola principale: il viola è solo del silenzio.** Pavimento, muri e mobili passano al legno caldo e scuro. Se una cosa è viola, lì le tue Voci tacciono.

Prova, oggi a sinistra e proposta a destra: `biblioteca-shots/prova_colori.png`.

| Ruolo | Scala (scuro → chiaro) | Uso |
|---|---|---|
| Inchiostro | `#080a14` | contorni, macchie, scritte |
| Parquet | `#120e10` `#1a1514` `#211a17` `#282019` | pavimento, a listoni sfalsati |
| Pannelli delle pareti | `#1c1414` `#33241f` `#4a3329` `#6a4a38` | boiserie, scale, ballatoi |
| Mobili | scala `K.WOOD` di `lume_kit.lua`, bordo alto chiaro | scaffali, banchi, schedari |
| Carta | scala `K.IVORY` | pagine, libri bianchi, schede |
| Marmo | scala `K.MARBLE`, toni bassi | busti, cornici, scale |
| Ottone | scala `K.BRASS`, a piccoli tocchi | lampade, targhette, serrature |
| Tappeto | `#16231f` `#1e2f29` `#294038` | guide verde bottiglia, consumate |
| **Silenzio** | `#26203c` dentro, `#3c2a70` e `#8e70cc` sul bordo | zone, aure, furto della Voce, e i nemici che le portano |

Regole:
- **Rosa `#ff5a7a` solo per il pericolo**, come negli altri livelli. Il rosso rubrica (Segnalibro, Ceralacca, Indice) è vino, `K.WINE` nei toni bassi: oggi `#d84a5a` è troppo vicino al rosa.
- **La quinta Voce del coro è lilla `#c4a6ff`.** Resta com'è: si distingue perché è chiara, piccola e si muove. Il silenzio è scuro, largo e fermo. Nessuna zona usa toni più chiari di `#8e70cc`.
- **Azzurro delle Voci** `#6fd6ff` vuol dire «dalla mia parte», come nel Canneto. Una Voce rubata tiene il **suo** colore in mano al ladro: si vede chi inseguire.
- **I nemici di carta** hanno sempre una parte che non è carta (inchiostro, nastro, cuoio, ottone), così non si confondono con i fogli a terra. I fogli a terra restano nei toni bassi di `K.IVORY`.
- La luminosità del pavimento è quasi quella di oggi: la carta stacca 12,8 a 1, il pericolo 5,3 a 1. Cambia la tinta, che fa risaltare il viola. **Va giudicato in gioco**, non sulla carta.
- **Il legno dei mobili stacca poco dal pavimento** (3 a 1): lo tengono su il bordo alto chiaro, i dorsi bianchi dei libri e l'ombra a terra.

---

## 3. Il silenzio

È la meccanica del livello, quindi è il disegno più importante. Le regole non cambiano (stesse zone, stessi raggi, stessi tempi): cambia come si leggono.

| Stato | Come appare |
|---|---|
| Spento | un anello sottile intarsiato nel legno, con un segno di pausa al centro |
| Sta per accendersi (il battito prima) | l'anello si riempie lungo il bordo, come una lancetta; il pavimento comincia a spegnersi |
| Acceso | dentro il colore sparisce: legno grigio-viola, bordo pieno e netto, polvere sospesa |
| Sempre acceso | uguale, con il bordo doppio: non c'è da aspettare |

- **Il preavviso di un battito è nuovo**, ma è solo nel disegno: la sim sa già quando la zona si accende.
- **La Voce dentro il silenzio** è già grigia oggi; si aggiunge un segno di pausa sopra. Quando esce riprende colore.
- **Le zone create dai boss** oggi si annunciano in rosa. Il silenzio non ferisce: si annunciano in viola, con lo stesso anello che si riempie, lungo quanto il loro avviso.
- **Le aure dei nemici** (Bibliotecaria, Zittitore, Censore) usano lo stesso interno, con il bordo tratteggiato: continuo è la stanza, tratteggiato si muove. Dove più zone si toccano si disegna **un contorno solo**.
- **Forma prima del colore**: pausa, bordo pieno e perdita di colore si leggono anche senza distinguere il viola.
- Si disegna sotto personaggi, proiettili e telegrafi. Il rosa di pericolo resta acceso anche dentro il silenzio.

---

## 4. Luce

- **Lampade da lettura**: cerchi piccoli e caldi sui banchi e alle pareti. Tante isole di luce e buio in mezzo, al contrario della Navata (luce dall'alto) e del Canneto (luce dal basso).
- **Fiamme ferme** finché la stanza è in combattimento, vive quando è finita.
- **Dentro il silenzio la luce calda si spegne**: una lampada coperta da una zona accesa diventa grigia, e torna quando la zona si spegne.
- **Una sola luce fredda per stanza**, come nel Canneto: qui è un lucernario alto, con la luna. Porta verso il Campanile.
- L'ombreggiatura degli sprite resta da in alto a sinistra.

---

## 5. Pezzi da disegnare

**Pavimento (16×16)**: parquet pulito (4), consumato (3), listone mancante (2), macchia d'inchiostro (3), fogli bianchi a terra (4), guida di tappeto (dritta, bordo, fine), anello del silenzio intarsiato, targhetta d'ottone (1).

**Pareti**: scaffale pieno di libri bianchi, scaffale con vuoti, scaffale con la scala su rotaia, schedario a cassetti, pannello con busto di marmo a cui manca la bocca, lampada a muro, cartello con un dito sulle labbra, lucernario, ballatoio.

**Ostacoli** (stessa base circolare di oggi):

| Raggio | Disegno |
|---|---|
| 7 | pila di libri legata con lo spago |
| 8 | colonna di legno con la base di marmo |
| 9 | pressa da rilegatore a vite |
| 10 | mappamondo tutto bianco |

**Oggetti lunghi nuovi**, spessi 14 px:
- **Scaffale** 48×14: basso, a due facce, pieno di dorsi bianchi.
- **Banco** 40×14: da lettura o da lavoro, con lampada e un libro aperto.
- **Schedario** 40×14: cassetti con le targhette, uno socchiuso.

Tutti e tre fermano chi cammina e i proiettili, come le casse del Canneto.

**Porte**: doppio battente di legno con le maniglie d'ottone. Chiusa in combattimento, è sbarrata da un nastro di carta con un sigillo: a stanza finita il sigillo si spezza e i battenti si aprono. D'élite: ferro con le punte; maledetta: battenti avvolti da un filo cucito stretto e macchiati d'inchiostro. Negli altri livelli si riconosce solo dal metallo viola; **qui il viola sarebbe silenzio**, quindi il segno è il filo; a chiave: serratura da archivio. Murate: chiuse da uno scaffale. Segrete come negli altri livelli.

---

## 6. Le stanze

Colonne e zone di silenzio restano dove sono. Sei stanze ricevono ripari nuovi. In due di queste il riparo sta **dentro** il silenzio: lì ti copri, ma senza coro. È la scelta che il livello deve insegnare.

| Stanza | Che luogo è | Ostacoli | Ripari nuovi (prima dello specchio) |
|---|---|---|---|
| `biblioteca` | l'atrio, primo sguardo sul livello: scaffali fino al soffitto, il silenzio al centro come un rosone nel legno | colonne | — |
| `scaffali` | i corridoi dei libri | pile di libri | 2 scaffali: (130, 140), (350, 140) |
| `lettura` | la sala di lettura, due isole di silenzio attorno al mappamondo | mappamondo | 2 banchi: (130, 138), (350, 138), **nel silenzio** |
| `archivio` | il deposito: schedari alle pareti, un solo grande silenzio che va e viene | colonne | — |
| `corridoio` | la galleria dei busti senza bocca | pile di libri | 2 schedari: (320, 88), (160, 188) |
| `scriptorium` | dove si copiavano i canti: calamai, penne, fogli stesi ad asciugare | colonne | 2 banchi: (170, 190), (310, 190), **nel silenzio** |
| `indice` | la sala del catalogo: cassetti ovunque, quattro silenzi che si accendono a turno | nessuno | 2 schedari: (240, 88), (240, 188) |
| `legatoria` | la bottega dei libri: presse, aghi, dorsi appesi | pressa e pile legate | 2 banchi: (130, 110), (350, 110) |

Spazi controllati sui dati delle stanze singole: almeno 40 px dalle colonne, 43 dalla ricompensa, 41 dai punti d'ingresso, 57 dalle pareti. Le stanze grandi cuciono questi stessi pezzi e i ripari davanti alle porte si tolgono da soli: vanno provate a parte.

**Boss e mini-boss** hanno stanze dedicate, dipinte con la loro scheda. Oggi si combattono nella stessa stanza:

| Boss | Stanza |
|---|---|
| Gran Bibliotecario | la sala grande: banchi in fila, pareti di cassetti dove tiene le voci |
| Palinsesto | la raschiatoia: pergamene appese agli uncini, lui è la più grande |
| Indice | il catalogo proibito: pavimento a riquadri, che servono già alla fase 2 |
| Rilegatore | la legatoria chiusa: rocchetti, fili fra le pareti |
| Amanuense | la cella del copista: piccola, una finestra, un solo banco |

Le mosse che hanno bisogno di regole nuove (`seize`, `rewrite`, `stitch`, `copy`, `lock` allargato) si decidono nelle schede, non qui.

**Stanze speciali**: bottega e offertorio al banco dei prestiti; fonte con una fontanella di marmo asciutta, dove l'acqua è inchiostro; evento metà scaffali, metà busti; reliquiario con i libri incatenati; segreta con l'unico scaffale di libri ancora scritti; Anticamera con le lampade già spente.

---

## 7. Nemici

Ruoli e animazioni come sempre: attesa, passo, carica, colpo, recupero, colpito, morte. Chi sono e come attaccano: `storia-e-boss.md` §4. Qui la regola visiva di ognuno. Danni, tempi e misure di gioco non cambiano.

| Nemico | Taglia | Materiale oltre alla carta | Si riconosce da |
|---|---|---|---|
| Tarlo | piccolo | chitina color cuoio | segmenti tondi, mandibole a pennino |
| Pagina Volante | piccolo | inchiostro ai bordi | foglio piegato, sta in aria |
| Copista | piccolo | saio grigio | cappuccio vuoto, dita lunghissime |
| Calamaio | piccolo | vetro blu notte | boccetta che trabocca, penna in testa |
| Tomo | pesante | cuoio e borchie | libro chiuso alto come l'eroe, serratura in faccia |
| Segnalibro | piccolo | nastro vino | striscia a due punte, si muove come una biscia |
| Ceralacca | piccolo | cera vino, manico d'ottone | goccia con un timbro in testa |
| Lettore | piccolo | tunica consunta, filo | labbra cucite, libro bianco davanti al viso |
| Bibliotecaria | piccolo | abito viola scuro | crocchia, occhiali tondi, dito alle labbra |
| Zittitore | piccolo | vetro e ottone | campana di vetro con le gambe |
| Schedario | medio | legno e targhette | mobile a cassetti che cammina piegato |
| Censore | pesante | benda nera, ferro | forbici più grandi di lui |

- **Senza bocca**: nessun nemico del livello ha la bocca. È cucita, coperta, piombata o manca. È il segno comune, come le braci nella gola degli strumenti nel Canneto.
- **Viola addosso solo a chi porta silenzio**: Bibliotecaria, Zittitore e Censore. Si capisce da lontano chi spegne il coro.
- **La carica si legge dall'inchiostro**: prima di colpire l'inchiostro sale (nella penna, nelle vene della pagina, negli occhi del Lettore), al colpo esce, nel recupero la carta resta bianca.
- **Chi ruba la Voce** (Copista, Bibliotecaria) la porta in mano, accesa del suo colore, e lascia una scia di gocce.
- **Morte**: l'inchiostro cola via e resta un foglio, su cui per un momento si legge una riga di musica. Poi svanisce.
- **Zona dei colpi** per tutti e dodici in `enemies_gd.json`, e vita del livello +25% in `HP_BY_BIOME`. Tarata col bot: senza vita in più le stanze duravano l'11% in meno, con +25% durano come prima.
- **Prova di stile**: prima **Copista** (piccolo, veloce, con il furto) e **Censore** (grosso, lento, con l'aura), in gioco accanto all'eroe. Se vanno, gli altri dieci.

**Fatto** in `art/aseprite/biblioteca_enemies.lua` → `enemy2_<id>.png`. Decisioni prese costruendo:
- **Tomo**: un occhio solo, la toppa della serratura. Due occhi e la toppa sotto sembravano una faccia con la bocca aperta. Per lo stesso motivo le targhette dello Schedario e il cartellino del Calamaio stanno di lato.
- **Ladri di Voci** (`view/thief_view.gd`): nella sim non hanno carica né colpo, camminano fino alla Voce. La carica si vede quando sono a meno di 34 px dalla Voce, il colpo quando la prendono. Poi guardano dove scappano.
- **Gesto di chi spara, protegge o evoca**: il colpo dura un tick solo, quindi il disegno continua per 11 tick dentro il recupero (`LONG_ACT` in `world_view.gd`). Lo usa anche il Campanile.
- **Foglio finale**: la riga di musica resta leggibile mentre il foglio svanisce.

**Nome nuovo**: il nemico *Archivista* diventa **Schedario**, perché l'Archivista è il personaggio del Sagrato. Il codice interno resta `archivista`.

---

## 8. Come si costruisce

- `view/biblioteca_env.gd`: la terza «pelle» sopra `room_env.gd`, con i temi di ogni stanza in `THEMES`. Le stanze dei boss usano il tema comune finché non hanno la loro scheda.
- **Il silenzio** si disegna in un file suo, usato da tutti i livelli: le zone compaiono anche altrove (mutatore «Biblioteca ovunque», boss). In Navata e Canneto cambia solo l'aspetto di quelle zone, e si controlla con le foto.
- Arte: `art/aseprite/biblioteca_env.lua` e `biblioteca_enemies.lua`, sugli strumenti di `lume_kit.lua`.
- Ripari in `rooms_gd.json`; `Layout.prop_circles` riceve `shelf`, `desk` e `drawers`.
- **Inchiostro sui libri**: al massimo 6 scritte accese insieme, già disegnate nell'immagine. Niente testo generato a ogni fotogramma.
- **Effetto sui test**: i ripari cambiano le run del bot dalla Biblioteca in poi. I confronti si rigenerano con `tests/gen_runs_gd.gd`, controllando che il bot non resti incastrato.

---

## 9. Fatto vuol dire

- Le 8 stanze, quelle speciali e una stanza grande fotografate in `biblioteca-shots/`, accanto a quelle di oggi.
- A colpo d'occhio si distinguono: silenzio acceso, spento e in arrivo; nemico; riparo; pericolo; Voce rubata.
- Navata e Canneto identici a prima, tranne le zone di silenzio.
- Test verdi.
- Fluidità misurata nel caso peggiore: 5 Voci che attaccano, quattro zone di silenzio più tre aure, stanza piena, compresi i picchi al primo uso.

---

## 10. Ordine

1. Il silenzio nuovo e l'ambiente di **una stanza sola**, `lettura`: ha zone, ripari dentro il silenzio e mappamondo. Si guarda in gioco e si approva.
2. Le altre sette stanze, le porte e le stanze speciali.
3. Copista e Censore, poi gli altri dieci nemici, zona dei colpi e vita.
4. I boss uno alla volta, ognuno con scheda, approvazione e costruzione: **Gran Bibliotecario**, **Rilegatore**, **Palinsesto**, **Amanuense**, **Indice**.
5. I testi, in italiano e inglese, in `bosses_gd.json`. **Fatto.** Codex e titoli di fase dei boss (aggiunti con ciascuno). Dell'Archivista: consiglio dopo la sconfitta per Palinsesto, Rilegatore e Amanuense, battuta dopo la vittoria per Rilegatore e Amanuense. Il nemico è «Schedario» («Card Cabinet»), e il Maestro dice «ha cancellato gli originali». Le altre battute, ricontrollate sulle regole nuove, sono ancora vere e non cambiano. Il Gran Bibliotecario non ha una pagina `codex`: la sua storia è il frammento che c'era già.
