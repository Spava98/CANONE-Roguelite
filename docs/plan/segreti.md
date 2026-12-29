# I segreti: scheda

Personaggi che si sbloccano con un'impresa, una stanza nascosta per bioma, oggetti che non sai di poter trovare. I frammenti di storia, che oggi danno solo una Partitura o 30 Note, diventano gli indizi.

Stato: **approvata** (2026-12-28). **Tutti e sei i passi fatti** (imprese dei cinque personaggi, §11; fogli e indizi, §12; stanze nascoste e loro oggetti, §13; Tromba e Nastro, §14; Amanuense e Prima Voce, §15; misure finali, §16). Continua `sagrato-desolato.md`, che lasciava fuori questi temi.

---

## 1. Regole

- **Ogni segreto ha almeno un indizio** nel gioco, e funziona anche se lo scopri per caso.
- **Un segreto si vede.** C'è sempre un segno a schermo, mai solo un suono.
- **Si guadagna provando, non pagando.** Gli Echi restano per Arrangiamenti, pacchetti e potenziamenti.
- **Vale subito**, anche se poi muori o chiudi il gioco, come per chi torna al Sagrato.
- **Danno possibilità, non potenza fissa.**
- **Contano le run valide e fuori dalle sfide.** Niente nel «Da capo».
- **Chi ha già sbloccato qualcosa lo tiene.**

## 2. Com'è oggi

| Cosa | Oggi |
|---|---|
| Solista, Gemella, Organista | arrivano da soli entro la decima run (scala dei debutti), anche morendo subito, o si comprano |
| Campanaro, Muta | solo con gli Echi: 150 e 200 |
| Stanza segreta | la crepa in un muro, al più una per bioma. Il bot ne apre una nel 72% dei biomi in cui arriva |
| Frammenti | 8, due per bioma. Escono nel 15% delle segrete e il profilo **non ricorda** quali hai letto. La pagina «Frammenti» del Codex contiene altri testi |
| Oggetti unici | 10, dai boss e in parte dalle segrete, tutti disponibili da subito |

## 3. Personaggi: cinque imprese

Chi è bloccato appare al Leggio come **sagoma con un indizio**, senza prezzo.

| Personaggio | Impresa | Indizio (IT / EN) |
|---|---|---|
| **Solista** (nessuna Voce) | batti un boss di fine bioma con **zero Accordi** nello scontro | «Vinceva senza farsi aiutare.» / “She won without help.” |
| **Gemella** (due Voci) | affronta lo Specchio nero e vinci | «Aspetta dall'altra parte del vetro.» / “She waits on the other side of the glass.” |
| **Organista** (parte dall'Organo) | completa la Forma dell'Organo | «Tre canne della stessa famiglia.» / “Three pipes of one family.” |
| **Muta** (le Voci mirano da sole) | dona vita al Coro dei muti, poi batti il boss di quel bioma | «Qualcuno ti ha teso la mano.» / “Someone held out a hand to you.” |
| **Campanaro** (+25 vita, un rintocco per stanza) | con la Campanara già salva, batti un boss del Campanile | «Contava i rintocchi. Ne ha contato uno di troppo.» / “He counted the tolls. He counted one too many.” |

**Quanto capitano** (bot, 96 run, SIM6000–SIM6095; il bot non cerca le imprese):

- **Forma dell'Organo**: 15 run su 96. Va bene così.
- **Boss con zero Accordi**: 16 su 224, 11 con l'Arco e 5 con le Campane, nessuno con Diapason e Metronomo. La Voce ripete da sola due battiti dopo, e un Accordo scatta se i due colpi cadono entro 4 tick: per riuscirci bisogna colpire fuori tempo. È una sfida voluta. Finché il Solista manca, al primo Accordo contro un boss il conteggio a schermo si spegne: capisci subito che per questa volta è andata.
- **Si può con tutti gli Strumenti**, Metronomo compreso: si colpisce per meno di un secondo, poi si lascia rispondere la Voce e si riprende. Una prova automatica lo controlla.
- **Specchio nero e Coro dei muti**: 9 e 10 run su 96, troppo rari. Finché manca uno dei due personaggi, **metà degli eventi «?»** è il suo.
- **Boss del Campanile**: 30 run su 96.

**Scala dei debutti.** I tre personaggi escono e al loro posto entrano sblocchi dell'Organo, così le prime 10 run continuano a regalare qualcosa: Ottone, Duetti, Balestra, Biblioteca, Martello, Partiture, Campanile, Carillon, Pendolo, Rare 1. Dall'Organo spariscono i cinque personaggi.

## 4. Due personaggi segreti

Non compaiono al Leggio, nemmeno come sagoma, finché non li trovi.

### L'Amanuense

- **Impresa**: nel suo scontro, dagli l'ultima nota del *Canto a memoria* **due volte**. La mossa c'è già: canta sette note su otto, un cerchio si chiude, e un tuo colpo a tempo mette l'ottava.
- **Indizio**: il frammento *La scheda mancante*: «L'ho imparata a memoria prima di consegnarla.» L'Archivista ne parla già dopo una sconfitta.
- **Che cosa succede**: invece di andarsene in silenzio, ti lascia la penna. Al ritorno è al Leggio.
- **Da giocare**: la sua Voce ripete dopo **un battito invece di due**, a **metà danno**. Più Accordi, più piccoli. Il ritardo della Voce è già una statistica (`echoDelayBeats`).
- **Correzione**: la mia prima proposta era «non colpirlo mentre canta». È il contrario di ciò che lo scontro insegna, quindi l'ho cambiata.

### La Prima Voce

- **Impresa**: il finale vero. Oggi si apre dopo una vittoria con ognuno dei quattro Strumenti, poi bisogna battere lei. È il segreto più lontano, e va bene così.
- **Indizio**: il frammento *Il registro del coro*: trentadue nomi, e un trentatreesimo senza nome.
- **Da giocare**: ogni 8 battiti lascia vicino a te una **nota d'oro**. Se la colpisci prima che il cerchio si chiuda, la Voce rifà subito il tuo ultimo colpo. È la sua mossa nello scontro, passata dalla tua parte. Vita −10 (la proposta era −20: §15).
- **Arte**: il suo foglio da eroe (`hero_prima_voce.png`) esiste già, usato nel finale, con lo stesso formato degli altri personaggi. Restano da fare il ritratto e il controllo in gioco con i quattro Strumenti.

## 5. Una stanza nascosta per bioma

Una in più rispetto alla crepa, in una stanza di combattimento, a nemici sconfitti.

- **C'è sempre, finché non la trovi**: una per bioma, dalla scelta 2, in una stanza adatta.
- **Dopo averla trovata**, metà delle crepe di quel bioma si aprono con la stessa prova e danno le ricompense di una segreta normale.
- **Sbagliare non costa**: la prova ricomincia dopo due battiti.
- **Dentro**: la prima volta l'oggetto segreto di quel bioma (§6).

| Bioma | Che cosa si vede | Che cosa fai | Indizio |
|---|---|---|---|
| **Navata** — *Il muro che canta* | un tratto di muro si accende di quattro note, una per battito, poi tace | colpisci il muro **due battiti dopo l'ultima nota** (±10 tick) | *L'ultimo banco*: «Aspetta due battute. Poi rispondi.» |
| **Canneto** — *Il giro* | le canne hanno da 1 a 4 tacche | a stanza pulita si caricano piano, senza sparare: accordale con lo scatto **in ordine, e torna alla prima** | *Ordine di marcia*: «parte dalla piazza e vi ritorna» |
| **Biblioteca** — *Chi ascolta* | uno scaffale ha un solo libro bianco; se ti fermi, la polvere si ferma con te | **ferma e senza colpire per 8 battiti**, a meno di 40 px | *Nota a margine*: «qualcuno che ascolta e non dice nulla» |
| **Campanile** — *L'ora di troppo* | la campana batte dodici rintocchi innocui, e su un muro compaiono dodici tacche | colpisci la campana **al tredicesimo battito** (±10 tick) | *L'ora di troppo*: «Nell'ultima fila sono tredici» |

- **Anche la Voce può rispondere.** Ripete due battiti dopo: un colpo dato sull'ultima nota del muro apre il passaggio da solo. È il canone, usato come chiave.
- **Senza Voci** si fanno tutte e quattro lo stesso.
- **Stanze adatte già pronte**: nel Canneto 6 stanze su 8 hanno almeno due canne, nel Campanile 5 su 8 hanno una campana. Se nel bioma non ne capita nessuna, all'ultima scelta se ne forza una.

## 6. Sei oggetti segreti

Unici. La prima volta si ottengono solo così; da allora entrano fra gli altri unici, nelle run valide. Finché mancano, il Codex non mostra una casella vuota.

| Oggetto | Come | Effetto |
|---|---|---|
| **Il trentatreesimo nome** | stanza nascosta della Navata | se resti ferma 4 battiti, una Voce in più finché non vieni colpita |
| **Canna maestra** | stanza nascosta del Canneto | in ogni stanza di combattimento c'è una canna da accordare, che non spara mai a te |
| **Foglio bianco** | stanza nascosta della Biblioteca | conta come un oggetto del Timbro di cui ne hai di più |
| **Il tredicesimo rintocco** | stanza nascosta del Campanile | ogni tredicesimo colpo fa partire un anello che ferisce i nemici |
| **Tromba che sa smettere** | Ottonaio, vedi sotto | se non colpisci per 4 battiti, il colpo dopo fa il triplo |
| **Nastro della festa** | batti Fanfara e Scampanio **nella stessa run** | dopo un Accordo, le Voci ripetono quel colpo una seconda volta |

- **Tromba**: nella fase 3, dopo l'*Ultima fusione*, l'Ottonaio resta piegato per 45 tick (100 se accordi almeno due canne). Se per **tutta** quella finestra né tu né la Voce lo colpite, lui ti guarda e la canna sul petto si accende. Poi lo scontro continua. Quando muore e diventa una tromba, puoi raccoglierla. Veleni e simili non contano come colpi. Indizio: *Lo stampo vuoto*, «Deve sapere quando smettere».
- **Nastro**: col bot le due bande capitano insieme in 2 run su 96. Finché ti manca, se hai battuto la Fanfara **il boss del Campanile è sempre lo Scampanio**. Indizio: *Ordine di marcia*, con l'ultima parola cancellata.

## 7. Gli indizi

- **I fogli restano.** Un frammento letto finisce nel Codex, sotto «Frammenti», in un gruppo nuovo: **Fogli trovati**. Conservarlo o bruciarlo dà il premio di oggi; il testo resta comunque.
- **Escono più spesso**: finché in quel bioma manca un foglio, il 40% delle crepe lo contiene (oggi 15%), e mai uno già letto.
- **L'Archivista**, quando torna, ti dà un foglio che non hai.
- **L'Eco**, dopo una morte, può dire una riga sul segreto più vicino: al più una ogni tre run, e mai la soluzione.
- **Tutti gli 8 fogli servono**: cinque per stanze e oggetti (*Ordine di marcia* vale per due), *La scheda mancante* per l'Amanuense, *Il registro del coro* per la Prima Voce e *La corda tagliata* per il Campanaro.

| Segreto | Riga dell'Eco (IT) | EN |
|---|---|---|
| Muro che canta | «Nella Navata un muro cantava. Nessuno gli ha risposto.» | “In the Nave a wall was singing. No one answered it.” |
| Il giro | «Le canne avevano un ordine, e poi ricominciavano.» | “The reeds had an order, and then they began again.” |
| Chi ascolta | «In Biblioteca fai molto rumore. Anche quando cammini.» | “You are loud in the Library. Even when you walk.” |
| L'ora di troppo | «Ho contato i rintocchi. Tu quanti ne senti?» | “I counted the tolls. How many do you hear?” |
| Tromba | «Era piegato, e aspettava. Non sapevi che cosa.» | “He was bent over, waiting. You did not know for what.” |
| Nastro | «Da qualche parte, più in alto, li aspettano ancora per la festa.» | “Somewhere higher up, they are still expected at the feast.” |
| Amanuense | «Gli mancava una nota. Una volta non gli basta.» | “He was missing a note. Once is not enough for him.” |

## 8. Che cosa cambia nel codice

**Profilo** (`meta/profile.gd`): tre campi nuovi, `secrets`, `pages` e `hints` (quando l'Eco ha dato l'ultimo indizio). Le imprese non ne hanno bisogno: il personaggio finisce in `unlocks`, come sempre. La versione resta 3, come fu per `returns`: se mancano, si parte vuoti e i personaggi già in `unlocks` restano.

**Run**: `cfg.secrets` porta ciò che manca ancora, come `cfg.meet`. **Se è vuoto la mappa è identica a oggi**, quindi sfide, codici, bot e partite registrate non cambiano. Ogni sorteggio nuovo ha un seme suo. Le imprese mandano un evento (`feat`), salvato subito come `rescued`.

**Sfide e codici**

- La sfida del giorno sorteggia il personaggio fra tutti quelli in elenco: aggiungerne due **cambierebbe le sfide**. Il sorteggio va fermato ai sei di oggi, e i due segreti non ci entrano mai.
- Nei codici i due nuovi vanno in fondo all'elenco, così i codici già condivisi restano validi. Chi riceve un codice con un personaggio che non ha trovato legge «???»; la run non è valida, come oggi per ogni personaggio bloccato.
- Gli oggetti segreti non entrano nei codici né nelle sfide.

**Dati**: `unlocks.json`, `characters.json` e `fragments.json` vengono da TypeScript e non si toccano. Il nuovo va in `secrets_gd.json`, con i testi in due lingue.

**Arte**: sagome dei cinque personaggi (dai fogli che ci sono), quattro segni sui muri, l'interno delle stanze nascoste, sei oggetti, foglio da eroe e ritratto dell'Amanuense. Ogni oggetto ha un disegno suo e leggibile. L'Amanuense è la parte più lunga: serve in tutte le azioni e coi quattro Strumenti.

**Prove**: un argomento `segreto=<id>` che porta davanti a ogni segreto senza toccare il profilo.

## 9. Scelte confermate

1. **Solista con zero Accordi.** → **Zero** (deciso il 2026-12-28): è una sfida, e un errore la fa ricominciare dal boss dopo.
2. **I personaggi spariscono dall'Organo.** Chi preferisce comprare non può più farlo. → **Sì.**
3. **Le stanze nascoste ci sono sempre finché non le trovi.** L'alternativa è lasciarle al caso, ma allora capire un indizio può non bastare. → **Sempre.**
4. **Il Codex non dice quanti segreti mancano.** L'alternativa è un contatore senza nomi, che aiuta chi vuole completare tutto. → **Contatore solo dopo la prima vittoria.**

## 10. Passi

1. **Imprese** (fatto): profilo, evento `feat`, sagome al Leggio, scala dei debutti, eventi favoriti.
2. **Fogli e indizi** (fatto): Codex, frequenza, Archivista, Eco.
3. **Stanze nascoste** (fatto), con i loro quattro oggetti.
4. **Tromba e Nastro** (fatto).
5. **Amanuense**, poi **Prima Voce** (fatto).
6. **Test, misure col bot, schermate** (fatto).

Mi fermo dopo ogni passo. Prima delle stanze faccio un bozzetto dei quattro segni sui muri, da guardare insieme.

**Come si verifica**

- **Test**: ogni impresa scatta una volta sola e solo quando deve; mappa identica con `cfg.secrets` vuoto; sfida del giorno uguale a prima per 365 giorni; i codici vecchi si leggono; ogni stanza nascosta è sempre raggiungibile e si apre anche senza Voci.
- **Bot**: oggi vince il 23% delle run (65 su 288). Dopo i passi 3, 4 e 5 si rimisura, con e senza i nuovi oggetti e con i due personaggi. Oltre ±5 punti si ritara.
- **Quanto ci vuole**: carriere simulate come in `tools/ritorni.gd`, per le imprese che il bot può fare. Obiettivo: due personaggi entro 5 run e tutti e cinque entro 20.

## 11. Passo 1, com'è venuto (2026-12-28)

Regole in `godot/sim/feats.gd`, dati e testi in `secrets_gd.json`, prove in `test_imprese.gd`. Schermate: `segreti-shots/`.

- **Sblocco**: subito nel profilo, con la scritta «Il Solista ti aspetta al Leggio» e una riga nel riepilogo.
- **Leggio**: sagoma piena, «???» al posto del nome, indizio sotto.
- **Conteggio degli Accordi** contro un boss: chiaro finché è a zero, spento dal primo in poi. Vale finché manca il Solista.
- **Campanaro**: la Campanara può essere salvata anche nella stessa run.
- **Scala dei debutti**: chi era a metà della vecchia riceve tutti i regali che gli mancano.
- **Prove a mano**: `segreto=solista|gemella|organista|muta|campanaro`.

Bot, 64 run (SIM6000–SIM6063) con tutti e cinque da trovare e la Campanara già salva; il bot non cerca le imprese:

| Impresa | Run in cui riesce |
|---|---|
| Gemella | 21 (tutte le volte che ha affrontato lo Specchio) |
| Campanaro | 15 |
| Muta | 12 |
| Organista | 10 |
| Solista | 5 |

Almeno un'impresa in 37 run su 64. I tempi su una carriera intera si misurano al passo 6.

## 12. Passo 2, com'è venuto (2026-12-28)

Regole in `godot/meta/pages.gd`, testi in `secrets_gd.json`, prove in `test_fogli.gd`.

- **Foglio letto**: conta appena si apre, prima di scegliere se conservarlo o bruciarlo. Si salva subito, con una scritta e una riga nel riepilogo.
- **Codex**: la pagina «Frammenti» ha due gruppi, «Storie» e «Fogli trovati». I fogli mancanti si vedono come caselle spente, come le storie.
- **Frequenza**: 404 crepe su 956 contengono un foglio (42%), contro 142 di prima. Letti tutti quelli di un bioma, lì si torna al 15%.
- **Archivista**: dà il foglio la prima volta che gli parli dopo la presentazione, anche a chi l'aveva già nel Sagrato. Comincia da quelli della Biblioteca.
- **Eco**: dopo una morte, al più ogni tre run, solo su biomi raggiunti nell'ultima run. Per Ottonaio e Amanuense bisogna averli incontrati, per il Nastro aver battuto la Fanfara. A turno, il meno detto.
- **Indizi spenti**: le sette frasi dell'Eco riguardano segreti dei passi 3, 4 e 5, che non ci sono ancora. Ognuna si accende col suo segreto (`open` in `secrets_gd.json`).

## 13. Passo 3, com'è venuto (2026-12-28)

Regole in `godot/sim/hidden.gd`, vista in `godot/view/hidden_view.gd`, dati e testi in `secrets_gd.json`, arte in `art/aseprite/segreti.lua` e `oggetti/i_segreti.lua`, prove in `test_nascoste.gd`. Bozzetto dei segni: `segreti-shots/bozzetto_segni.png`; il resto: `varco.png`, `stanza_nascosta.png`, `canna_e_rintocco.png`.

- **Dove sta il segno**: sul muro nord, accanto alla porta, a destra o a sinistra. Solo in combattimenti di una cella, così è sempre a schermo intero.
- **C'è sempre**: 800 mappe su 800 esplorate a caso, 514 entro la terza scelta. Da metà bioma in poi il prossimo combattimento la ospita comunque, cambiando grandezza e modello se serve. Aspettare l'ultima scelta, come diceva §5, non bastava: può non essere un combattimento.
- **Muro**: durante le quattro note si può colpire liberamente. Dall'ultima in poi conta solo il battito giusto. Il giro dura otto battiti.
- **Giro**: le tacche si vedono sul piede della canna anche durante il combattimento. Sulla piastra al muro si accende un lume per canna, e l'anello si chiude solo tornando al primo.
- **Chi ascolta**: il libro bianco esce e si apre man mano. La polvere rallenta e si ferma.
- **L'ora di troppo**: accanto alle dodici tacche ce n'è una tredicesima, staccata e mai accesa. Il giro dura sedici battiti.
- **La Voce** apre muro e campana: provato con Diapason e Arco sul muro.
- **Trovata**: conta quando si apre il varco, e si salva subito. Una riga nel riepilogo della run.
- **Metà delle crepe**: 235 prove contro 242 crepe, contando solo le stanze di una cella; nel Canneto e nel Campanile servono anche le canne o la campana, quindi capita meno.
- **Mai** in codici, sfide e run non valide: lì la mappa è identica a prima.
- **Foglio bianco**: a pari merito va al Timbro arrivato prima. Può completare una Forma.
- **Tredicesimo rintocco**: 26 danni, anche ai boss. Contano anche i colpi delle Voci. L'anello ha il filo azzurro, come tutto ciò che è dalla tua parte.
- **Indizi dell'Eco**: accesi i quattro delle stanze.
- **Prove a mano**: `segreto=muro|giro|ascolta|ora` porta davanti al segno, a stanza pulita. Col bot: `tools/sim.gd` con `nascoste`, `trovate` o `dono=<reliquia>`.

**Bot**, stessi seed (SIM0–SIM287). Non cerca le prove, quindi misura la mappa e gli oggetti, non la difficoltà delle prove:

| Run | Vittorie | Senza niente |
|---|---|---|
| Tutte e quattro da trovare | 71 su 288 (25%) | 68 su 288 (24%) |
| Tutte trovate, oggetti fra le uniche | 61 su 288 (21%) | 68 su 288 (24%) |

Entro i ±5 punti: niente da ritarare. Con l'oggetto in mano dall'inizio, sui primi 144 seed (senza: 27, il 19%): trentatreesimo nome 31 (22%), Canna maestra 38 (26%), Foglio bianco 39 (27%), tredicesimo rintocco 44 (31%). Il confronto è un'unica di oggi, l'Ancia d'oro: 29% contro 18% su 87 seed. Il bot si ferma poco, quindi il trentatreesimo nome qui rende meno che in mano a una persona.

**Fotogrammi**: le quattro prove stanno sotto i 5,5 ms nel 99% dei casi. In combattimento, con i tre oggetti che si vedono, 2,7 ms di mediana contro 2,3; il massimo è lo stesso (25 ms, all'ingresso in una stanza).

## 14. Passo 4, com'è venuto (2026-12-28)

Regole in `godot/sim/trophies.gd`, il bis delle Voci in `sim/echo_sys.gd`, dati e testi in `secrets_gd.json`, disegni in `oggetti/i_segreti.lua`, prove in `test_trofei.gd`. Schermate: `segreti-shots/tromba_risparmiato.png`, `tromba_a_terra.png`, `nastro_a_terra.png`.

- **Tromba, la prova**: ogni *Ultima fusione* è un tentativo; sbagliarne una non toglie le altre. Contano i colpi d'arma e di scatto, tuoi e delle Voci. Non contano veleni, esplosioni e canne accordate. Siccome la Voce ripete due battiti dopo, bisogna smettere **prima** che lui si pieghi.
- **Il segno**: un rintocco, lui fermo un secondo a guardarti, e tre piccole canne accese sul petto fino alla fine dello scontro.
- **La consegna**: muore, cammina fino allo stampo e diventa tromba. Finita la sua nota, la Tromba esce e cade lì davanti. Vale solo se la raccogli; se esci prima, resta nella stanza.
- **Nastro**: cade dallo Scampanio, oltre alla reliquia di sempre. Finché manca, battuta la Fanfara, in cima al Campanile c'è sempre lo Scampanio; il resto della mappa non cambia.
- **Effetto della Tromba**: la pausa si conta dall'ultimo colpo, anche a vuoto. Quando è pronta l'arma diventa d'oro, con un suono. Vale anche per la detonazione dell'Arpa e per la Battuta del Metronomo. Le Voci ripetono il colpo senza il triplo. Lanciare una campana non la consuma.
- **Effetto del Nastro**: ogni Voce rifà quel colpo dallo stesso punto un battito dopo la sua ripetizione. Ogni tuo colpo ha al più un bis, quindi i bis non si chiamano fra loro. Col raggio del Metronomo si ripete un solo battito.
- **Solo nelle run valide**, mai in sfide, codici e «Da capo». Presi una volta, entrano fra le uniche.
- **Indizi dell'Eco**: accesi tutti e due. Resta spento solo quello dell'Amanuense.
- **Prove a mano**: `segreto=tromba` (Ottonaio in terza fase, sta per suonare la scala) e `segreto=nastro` (Scampanio, Fanfara già battuta).

**Bot**, stessi seed. In 288 run con tutto da trovare vince il 25% (senza niente: 24%).

- **Tromba**: 0 volte su 55 Ottonai battuti. Chi continua a colpire non la trova per caso.
- **Nastro**: le due bande cadono nella stessa run 29 volte su 288 (prima 2 su 96), cioè 29 delle 47 in cui batte la Fanfara.
- **In mano dall'inizio**, 144 run: Nastro 39 vittorie (27%), Tromba 33 (23%), senza 27 (19%).

**Da decidere: con tutto trovato il bot vince meno.** Su 576 run: 17% contro 23%, oltre i ±5 punti. Non dipende dalle crepe con la prova: con la mappa di sempre resta al 18%. Dipende dalle uniche: prima erano 10, con le segrete sono 16, e una segreta prende il posto di un'altra spesso più utile al bot. Chi la riceve come prima unica vince il 23% delle volte, contro il 29% (151 e 243 run); la Tromba da sola il 16%. Trentatreesimo nome e Tromba premiano le pause, che il bot non fa: ritararli su di lui li renderebbe troppo forti per una persona. **Non ho ritoccato niente**: deciso al passo 6 (§16). La misura del §13 (21%) era sulle prime 288 run e con quattro oggetti.

## 15. Passo 5, com'è venuto (2026-12-28)

Imprese in `sim/feats.gd`, nota d'oro in `sim/gold_note.gd`, risposta delle Voci in `sim/echo_sys.gd` (`answer`), personaggi e testi in `secrets_gd.json` (`SECRET_CHARACTERS`), prove in `test_segreti_pg.gd`. Schermate: `segreti-shots/leggio_segreti.png`, `amanuense_penna.png`, `amanuense_in_gioco.png`, `prima_voce_nota.png`.

**Sblocco**

- **Amanuense**: due note date nello stesso scontro, poi lo si batte. Se muori prima, si ricomincia. Andandosene lascia la penna sospesa sul banco, con la nota che gli mancava.
- **Prima Voce**: si batte nel finale vero. Chi l'aveva già visto la riceve al primo avvio.
- Al Leggio non compaiono, nemmeno come sagoma, finché non li trovi. Con sette o otto carte i nomi sono più piccoli e senza articolo.
- Nei codici, chi non li ha legge «???» e la run non è valida. Le sfide del giorno sono identiche a prima per 365 giorni.
- L'indizio dell'Eco sull'Amanuense è acceso: ora lo sono tutti.

**Da giocare**

- **Amanuense**: Voce dopo un battito, a metà danno. Gli Accordi hanno la forza di sempre: «più piccoli» viene dalle Voci.
- **Prima Voce**: la nota nasce a 32 pixel da te, dalla parte del nemico più vicino, e dura tre battiti. La prendono solo i colpi d'arma tuoi. Non è un nemico: non blocca le stanze e non attira la mira.
- **La risposta** è senza carica, vale il doppio di una ripetizione normale e mira il nemico più vicino. Se il tuo colpo ha preso nota e nemico insieme, col Diapason e con le Campane nasce subito un Accordo.
- Il cerchio che si chiude è azzurro, per non confonderla con la nota che accende lei nel suo scontro.

**Bot**, 288 run ciascuno, stessi seed (Corifea 24%)

| Personaggio | Vittorie |
|---|---|
| Amanuense | 26% |
| Prima Voce, vita −20 (la proposta) | 15% |
| Prima Voce, vita −10 (nel gioco) | 21% |

- **Vita −10 invece di −20**: con −20 era nove punti sotto, oltre i ±5 concordati. Raddoppiare la risposta e insegnare al bot a mirare le note non è bastato (17% e 15%).
- Con −10, vittorie su 72: Campane 22, Diapason 15, Arpa 12, Metronomo 11.
- **Le due note sono raggiungibili**: rispondendo a tempo, dieci scontri simulati per Strumento riescono 9–10 volte con quattro o sette reliquie e 7–8 con dieci, perché cade prima della seconda.
- **Fotogrammi** con più Voci e il Nastro: mediana 2,5 ms per tutti e due, come la Corifea.

**Prove a mano**: `segreto=amanuense` (sta per cantare), `segreto=prima_voce` (quasi vinta), `char=amanuense|prima_voce` per giocarli.

## 16. Passo 6, com'è venuto (2026-12-28)

**Aggiunto rivedendo la scheda**

- **Contatore nel Codex** (§9.4): era confermato ma mancava. Dopo la prima vittoria, in alto a sinistra: «Segreti da trovare: N», senza dire quali. Conta i sei oggetti e i due personaggi segreti; gli altri cinque si vedono già al Leggio.
- **Riepilogo**: una riga per genere, coi nomi in fila. Prima una riga per ritrovamento: tanti insieme uscivano dal pannello.

**Test**: 655 passati, 0 falliti. Nuovo `test_segreti_insieme.gd`: tutto trovato in una run sola, salvataggio e ripresa, sfide uguali per chi ha tutto e chi non ha niente, contatore. Le tredici entrate `segreto=` partono senza errori.

**Ritarato: le uniche segrete escono la metà delle altre** (`World._pick_unique`). Alla pari toglievano posto a quelle di sempre. Il bot ora sa anche fermarsi per la Tromba e per il trentatreesimo nome. Stessi seed, senza segreti 23–24%:

| Run | Run giocate | Vittorie |
|---|---|---|
| Oggetti trovati, mappa di sempre, alla pari (§14) | 576 | 18% |
| **Oggetti trovati, mappa di sempre, a metà** | 575 | **22%** |
| Tutto trovato, crepe con la prova comprese, a metà | 576 | 18% |
| Tutto da trovare, come chi comincia (incontri compresi) | 280 | 20% |

- **Resta una differenza di 5 punti con le crepe**: metà chiede la prova, che il bot non sa fare, quindi perde quelle ricompense. Chi gioca le apre.
- **In mano dall'inizio**, col bot che si ferma, 144 run (senza: 19%): trentatreesimo nome 26%, Tromba 21%.

**Quanto ci vuole** (`tools/carriere.gd`): 28 profili nuovi per riga, al più 20 run ciascuno. Il bot non cerca le imprese, non compra niente e gioca sempre la Corifea.

| | Bot normale | Bot che subisce il doppio |
|---|---|---|
| Vittorie | 105 su 434 run (24%) | 4 su 560 run (1%) |
| Due personaggi entro 5 run | 24 profili su 28 | 9 su 28 |
| Run del secondo personaggio (mediana) | 3,5 | 7 |
| Quattro personaggi entro 20 run | 28 su 28 | 4 su 28 |
| Tutti e cinque entro 20 run | 13 su 28 | 0 su 28 |
| Fogli letti | 6 su 8 | 3 su 8 |

- **L'obiettivo dei due è quasi centrato, quello dei cinque no**: a mancare è il **Solista** (13 su 28), gli altri quattro arrivano sempre. Il bot non prova a evitare gli Accordi; una persona che legge l'indizio sì. Resta a zero Accordi, come deciso.
- **Per chi muore spesso** pesano le imprese che chiedono un boss: Campanaro 4 su 28, Solista 1.
- **Nastro**: trovato da 21 profili su 28 col bot normale.
- Le run «fermate» dello strumento sono scontri oltre i 4 minuti, non blocchi: ne ho controllate tre, la vita del boss scendeva.

**Fotogrammi**: nessun oggetto segreto pesa da solo; con tutti e sei e tre Voci la mediana è 2,7 ms contro 2,4. Trovato un rallentamento che c'era già: la stanza **«diagonale»** della Navata costa 8,7 ms a fotogramma contro 2,1 della «cripta», anche senza segreti. Corretta subito dopo: le correnti erano disegnate pixel per pixel, ora le fa uno shader (`LANE_SHADER` in `view/navata_env.gd`) e la stanza costa 1,5 ms.

**Schermate**: `leggio_inizio.png`, `leggio_fine.png`, `leggio_fine_en.png`, `codex_contatore.png`, `riepilogo.png`.

**Manca**: una persona che ci giochi. Nessuna misura dice se gli indizi si capiscono.
