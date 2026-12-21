# Doni → oggetti (scheda da approvare)

**Stato (2026-12-20): approvata e fatta.** L'utente ha approvato la scheda così com'è (Forme a 3 oggetti, pesi delle stanze, 13 doppioni tolti). Scostamenti in corso d'opera: lo sblocco dei Duetti tiene l'id `boons_duetti` (con `kind: "relics"`) per non rompere salvataggi, dialoghi e scala dei debutti; Tempesta e Fumo acre sono stati rivisti perché funzionassero da soli senza ostacolarsi (vedi le loro righe). La scheda sostituisce la parte sui doni di `m2-build-depth.md`, che resta come storia della versione TS.

**Decisione dell'utente:** i doni spariscono e il gioco resta sugli oggetti (le reliquie), come in The Binding of Isaac. I doni utili diventano oggetti. **Regola: ogni oggetto deve funzionare da solo.** Un oggetto che premia uno stato (Bruciatura, Segno…) deve anche saperlo applicare.

## In breve

| | Oggi | Dopo |
|---|---|---|
| Doni | 56 doni, livelli 1–3, scelta 1 su 3 | nessuno |
| Reliquie nel pool | 150 (80 comuni, 48 rare, 22 leggendarie) | **170** (86 comuni, 62 rare, 22 leggendarie) |
| Oggetti nuovi dai doni | — | **33** (19 comuni, 14 rare) |
| Doni fusi in un altro oggetto | — | 18 |
| Doni scartati | — | 5 |
| Reliquie esistenti tolte (doppioni) | — | 13 |
| Reliquie esistenti riviste perché da sole non funzionavano | — | 17 |
| Timbri | colore dei doni | **famiglie di oggetti**: 3 dello stesso Timbro danno una **Forma** (bonus e aspetto) |

Il conteggio dei 56 doni: 33 diventano oggetti nuovi, 18 sono fusi in un oggetto nuovo o in una reliquia esistente, 5 sono scartati (33 + 18 + 5 = 56).

## 1. Il Timbro diventa una proprietà dell'oggetto

- Ogni reliquia può avere `"timbro": "ottoni"`. I Duetti ne hanno due, `"timbri": ["coro", "organo"]`, e contano per entrambe le famiglie (in Isaac alcuni oggetti contano per due trasformazioni).
- Hanno un Timbro i 33 oggetti nuovi e 27 reliquie esistenti a tema, segnate con **[T]** più sotto; 2 di queste 27 sono uniche. Ogni famiglia ha da 9 a 14 oggetti, contando i Duetti in tutte e due le famiglie.
- Le icone ci sono già: sono i disegni dei doni in `art/aseprite/item_defs_boons.lua`, uno per dono, con il contorno del colore del Timbro (poi passato alla rarità, vedi in fondo). Cambia solo la chiave, da `boon:<id>` a `relic:<id nuovo>`, quindi ogni oggetto ha il suo sprite.

## 2. I 56 doni, uno per uno

Legenda: **N** = oggetto nuovo · **F→x** = fuso nell'oggetto x · **S** = scartato.
I numeri degli oggetti nuovi sono quelli del dono a livello 1 e rarità rara (potenza 1,5), arrotondati. Una reliquia ha sempre potenza 1.

### Ottoni (Bruciatura)

| Dono | Esito | Oggetto | Rarità | Effetto da oggetto | Perché |
|---|---|---|---|---|---|
| ottoni_squillo | N | **squillo** | rara | I colpi dell'arma danno Bruciatura ×1 | Applica lo stato da solo. È rara perché è la versione sicura (100%) di candela (15%). |
| ottoni_fiammata | N | **fiammata** | comune | Lo scatto ferisce chi attraversi: 12 danni e Bruciatura ×2 | Funziona da sola. |
| ottoni_eco_ardente | N | **eco_ardente** | comune | I colpi delle Voci danno Bruciatura ×2 | Funziona da sola, tranne con la Solista, che non ha Voci, come tutte le reliquie delle Voci. |
| ottoni_fanfara | F→coro_di_braci | — | — | coro_di_braci passa da ×3 a ×4 | Doppione di coro_di_braci. |
| ottoni_brace | F→fiammifero | — | — | — | Da solo non fa niente; fiammifero viene rivisto (§5). |
| ottoni_rogo | N | **rogo** | rara | I colpi hanno il 15% di dare Bruciatura ×1; chi muore bruciando esplode (20 danni) | Da solo non funzionava; ora applica anche la Bruciatura. |
| ottoni_tempra | F→candela | — | — | candela: +20% danni ai nemici che bruciano | È l'esempio dell'utente: chi applica lo stato ne prende anche il premio. |
| ottoni_tromba | N | **tromba_di_guerra** | comune | A ogni battito, Bruciatura ×1 ai nemici entro 44 px | Funziona da sola. |

### Organo (Carica e fulmini)

| Dono | Esito | Oggetto | Rarità | Effetto da oggetto | Perché |
|---|---|---|---|---|---|
| organo_registro | N | **registro_pieno** | rara | I colpi dell'arma danno Carica ×1; chi muore Carico passa 2 Cariche al nemico più vicino | Assorbe organo_scintilla. |
| organo_pedaliera | N | **pedaliera** | comune | Alla fine dello scatto un fulmine salta su 3 nemici (18 danni) | Funziona da sola. |
| organo_canne_d_eco | N | **canne_d_eco** | comune | I colpi delle Voci danno Carica ×1 | Funziona da sola. |
| organo_tutti | N | **tutti** | rara | L'Accordo scatena un fulmine su 4 nemici (24 danni) | Funziona da solo. |
| organo_conduttore | F→cristallo | — | — | — | Senza fulmini, +2 salti non fanno niente. |
| organo_tensione | F→cristallo | — | — | — | Come sopra (+50% ai fulmini). |
| organo_scintilla | F→registro_pieno | — | — | — | Senza Carica non funziona. |
| organo_risonanza | F→cristallo | — | — | cristallo: ogni 2 battiti un fulmine da 10 | Dà a cristallo una fonte di fulmini sua. |

### Archi (Sanguinamento e critici)

| Dono | Esito | Oggetto | Rarità | Effetto da oggetto | Perché |
|---|---|---|---|---|---|
| archi_pizzicato | N | **pizzicato** | rara | I colpi dell'arma danno Sanguinamento ×2 | Funziona da solo. |
| archi_glissando | N | **glissando** | comune | Lo scatto ferisce chi attraversi: 9 danni e Sanguinamento ×2 | Funziona da solo. |
| archi_arcata | N | **arcata** | comune | I colpi delle Voci danno Sanguinamento ×2 | Funziona da sola. |
| archi_sforzando | N | **sforzando** | comune | L'Accordo dà Sanguinamento ×4 nell'area | Funziona da solo. |
| archi_vibrato | F→spiccato | — | — | — | +8% di critico, da solo, è solo un numero. |
| archi_spiccato | N | **spiccato** | comune | +8% di critico; i critici danno Sanguinamento ×3 | **Il critico di base è 0%**, quindi da solo non funzionava. Ora porta il suo critico. |
| archi_legato | F→ceralacca_rossa | — | — | ceralacca: +20% danni a chi sanguina | Stesso schema di candela. |
| archi_martellato | S | — | — | — | +50% al danno critico: doppione di crine_di_cavallo e lente. |

### Legni (Veleno e vita)

| Dono | Esito | Oggetto | Rarità | Effetto da oggetto | Perché |
|---|---|---|---|---|---|
| legni_oboe | N | **oboe** | rara | I colpi dell'arma danno Veleno ×2; chi muore avvelenato sparge il Veleno (60 px) | Assorbe legni_linfa. |
| legni_flautato | N | **flautato** | comune | Alla fine dello scatto, Veleno ×4 entro 40 px | Funziona da solo. |
| legni_canna | N | **canna** | comune | I colpi delle Voci danno Veleno ×2 | Funziona da sola. |
| legni_corale | N | **corale_dei_legni** | comune | L'Accordo dà Veleno ×6 nell'area | Funziona da solo. |
| legni_radice | N | **radice** | comune | +3% danni per ogni uccisione nella stanza | Funziona da sola. |
| legni_germoglio | F→inchiostro_seppia | — | — | inchiostro_seppia: Veleno +30% | Doppione di sale_amaro, che viene tolta. |
| legni_muschio | N | **muschio** | comune | Ogni uccisione cura 1 | Funziona da solo. |
| legni_linfa | F→oboe | — | — | — | Senza Veleno non funziona. |

### Percussioni (Stordimento ed esplosioni)

| Dono | Esito | Oggetto | Rarità | Effetto da oggetto | Perché |
|---|---|---|---|---|---|
| perc_rullo | F→mazzuolo | — | — | mazzuolo: ogni 4° colpo dell'arma stordisce e fa 9 danni | Dà a mazzuolo uno stordimento suo. |
| perc_timpano | F→campana_di_bronzo | — | — | l'esplosione dello scatto di campana_di_bronzo ora stordisce | Doppione di campana_di_bronzo; inoltre l'id `timpano` è già una reliquia. |
| perc_grancassa | N | **grancassa** | comune | Ogni 3° colpo delle Voci stordisce e fa 6 danni | Funziona da sola. |
| perc_piatti | N | **piatti** | comune | L'Accordo stordisce nell'area ed esplode (15 danni) | Funzionano da soli. |
| perc_battente | F→colla_d_osso | — | — | — | Doppione di colla_d_osso (+25% agli storditi). |
| perc_rintocco | N | **rintocco** | comune | Ogni 2 battiti esplodi attorno a te (32 px, 9 danni) | Funziona da solo. |
| perc_ostinato | F→mazzuolo | — | — | — | Doppione di mazzuolo (allunga lo stordimento). |
| perc_cassa | S | — | — | — | +20 vita: doppione di cuscinetto e corda_di_budello. |

### Coro (Segno, Voci, Accordi)

| Dono | Esito | Oggetto | Rarità | Effetto da oggetto | Perché |
|---|---|---|---|---|---|
| coro_canto | N | **canto** | rara | I colpi dell'arma Segnano; +25% danni ai nemici Segnati, anche dalle Voci | Il Segno da solo raddoppia solo la finestra dell'Accordo; ora l'oggetto porta anche il premio. Assorbe coro_cantoria. |
| coro_passi | N | **kyrie** | comune | Alla fine dello scatto Segni i nemici entro 50 px; chi muore Segnato esplode (24 danni) | Assorbe coro_kyrie; nessuno dei due funzionava da solo. |
| coro_polifonia | S | — | — | — | +25% danni delle Voci: doppione di sordino_rotto. |
| coro_responsorio | F→tromba_d_argento | — | — | — | Doppione più debole di tromba_d_argento (raffica dall'Accordo). |
| coro_antifona | S | — | — | — | Finestra dell'Accordo ×2: doppione di incenso. |
| coro_cantoria | F→canto | — | — | — | Senza Segno non funziona. |
| coro_salmodia | N | **salmodia** | comune | Ogni Accordo cura 1 | Funziona da sola. |
| coro_kyrie | F→kyrie | — | — | — | Vedi coro_passi. |

### Duetti (diventano oggetti a due Timbri e si sbloccano con i Duetti del Sagrato)

| Dono | Esito | Oggetto | Rarità | Timbri | Effetto da oggetto | Perché |
|---|---|---|---|---|---|---|
| duo_saetta | N | **saetta** | rara | ottoni + organo | I colpi hanno il 15% di dare Carica; i fulmini danno Bruciatura ×2 | Prima servivano i fulmini di un altro oggetto; ora la Carica se la fa da sé. |
| duo_cauterio | N | **cauterio** | rara | ottoni + archi | I colpi hanno il 12% di dare Bruciatura e il 12% di dare Sanguinamento; +30% ai nemici con uno dei due | Ora applica i suoi stati. |
| duo_tuono | S | — | — | — | — | Richiede insieme fulmini e nemici storditi; ripensato, avrebbe copiato pedaliera e mazzuolo. |
| duo_linfa_rossa | N | **linfa_rossa** | rara | legni + archi | I colpi dell'arma danno Sanguinamento ×1; su chi sanguina anche Veleno ×1 | Da solo fa scattare l'Emorragia (Sanguinamento + Veleno). |
| duo_processione | N | **processione** | rara | coro + percussioni | L'Accordo esplode (50 px, 30 danni) e stordisce | Funziona da solo. |
| duo_inno | N | **inno** | rara | coro + organo | Chi muore per mano di una Voce scatena un fulmine su 3 nemici (21 danni) | Funziona da solo. |
| duo_fumo_acre | N | **fumo_acre** | rara | legni + ottoni | Ogni uccisione dà Veleno ×3 e Bruciatura ×2 entro 40 px | Prima richiedeva la Bruciatura; ora la porta da sé (Ottoni) insieme al Veleno (Legni). |
| duo_lacrimosa | N | **lacrimosa** | rara | archi + coro | +8% di critico; i critici delle Voci danno Sanguinamento ×3 e Segnano | Porta il suo critico (base 0%). |

## 3. Le Forme (i Timbri come le trasformazioni di Isaac)

Con **3 oggetti dello stesso Timbro** prendi la Forma di quel Timbro; un Duetto conta per i suoi due Timbri. La Forma resta per tutta la run, come in Isaac, e se ne possono avere più di una. Quando la prendi compare una scritta a schermo, col suono dell'Accordo.

| Timbro | Forma | Bonus | Aspetto |
|---|---|---|---|
| Ottoni | **Fanfara** | Bruciatura +50%; ogni 4 battiti Bruciatura ×2 ai vicini (60 px) | Costume: due trombe incrociate sulla schiena |
| Organo | **Ripieno** | Fulmini +2 salti e +30% danni | Costume: canne d'organo dietro le spalle |
| Archi | **Primo leggio** | +10% di critico; Sanguinamento +30% | Costume: violino e archetto sulla schiena |
| Legni | **Selva** | +15 vita massima; ogni uccisione dà Veleno ×2 entro 40 px | Costume: corona di foglie (testa) |
| Percussioni | **Banda** | Danni subiti −15%; alla fine dello scatto stordisci entro 40 px | Costume: tamburo sul petto |
| Coro | **Cappella** | +1 Voce | Costume: aureola (testa) |

- **Dati.** Le Forme stanno in `relics.json`, sotto `TIMBRO_FORMS`. Nella simulazione ognuna è una fonte in più, come il potere del Sagrato: non servono meccaniche nuove.
- **Aspetto.** Il costume della Forma vince sulla reliquia che occupa lo stesso slot, e si genera con `costume_defs.lua` e `costumes.lua` in Aseprite headless. Agli oggetti nuovi presi uno per uno non do un costume: hanno già un'icona unica, e il cambio d'aspetto si legge meglio quando arriva la Forma (così fa Isaac).
- **Aura ai piedi.** Prende il colore del Timbro dominante tra le reliquie possedute: vince il Timbro con più oggetti, e a pari merito quello dell'oggetto più recente. L'intensità parte da 1/3 e diventa piena con la Forma; con una Forma anche le motes prendono il colore del Timbro. Senza oggetti di famiglia l'aura non c'è.
- **Pausa.** La voce "Doni" diventa "Timbri": sei pallini colorati con il conteggio (per esempio Organo 2/3) e i nomi delle Forme prese.

Due leggendarie che contavano i Timbri dei doni ora contano le famiglie: **orchestra** dà +1 Voce per ogni Timbro di cui hai almeno un oggetto (fino a +3), **manoscritto** dà +6% danni per ogni Timbro posseduto.

## 4. Cosa prende il posto dei doni

| Dove | Oggi | Dopo |
|---|---|---|
| **Stanze** (`REWARD_WEIGHTS`) | boon 34, relic 30, notes 18, heal 14, partitura 9 | **timbro 28**, relic 28, notes 20, heal 15, partitura 9. La porta di una stanza `timbro` mostra l'icona del suo Timbro (`n.timbro` resta) e la stanza dà una reliquia di quella famiglia, con la rarità estratta coi pesi normali. Se esce leggendaria e la famiglia non ne ha, diventa rara; se la famiglia è esaurita, dà una reliquia qualsiasi. |
| **Stanza iniziale** | dono di un Timbro a caso | reliquia comune di un Timbro a caso |
| **Organista** (`startTimbro`) | dono dell'Organo | reliquia comune dell'Organo estratta dal seed: parte a 1/3 dal Ripieno |
| **Negozio** | dono di un Timbro a caso, 80 note | **reliquia del Timbro**: piedistallo col bordo del colore del Timbro, prezzo per rarità come le altre reliquie. Il rilancio la cambia. |
| **Eventi** | dono raro o epico | il dono raro diventa una reliquia rara di un Timbro a caso; quello epico (pozzo dei desideri) diventa una reliquia leggendaria |
| **Sblocco "Duetti"** | i Duetti compaiono tra le scelte | diventa un pacchetto di reliquie (`relics_duetti`) con i 7 oggetti a due Timbri. Il profilo converte l'id `boons_duetti`, quindi chi l'ha già comprato lo tiene. |
| **spartito_strappato** (Dissonanza) | i doni offrono due sole scelte, mai comuni | le reliquie non sono mai comuni; −25 vita massima |
| **Bot** | valuta doni e scelte | dà alla stanza `timbro` 3,8 punti (un po' meno di `relic`, che vale 4, e più di `notes`); se ha già 2 oggetti di un Timbro, preferisce quella porta |

Con questi pesi le stanze che danno un oggetto passano dal 61% al 56%. Senza i livelli dei doni, il potere della run viene tutto da oggetti e Forme. Finito il lavoro rifaccio la simulazione col bot (`tools/sim.gd`) e, se la run risulta troppo facile o troppo dura, ritocco i pesi.

## 5. Reliquie esistenti: solo numeri, doppioni e chi da sola non funziona

Conto come "solo numeri" le reliquie che hanno solo `mods`, comprese quelle condizionali e quelle che crescono durante la stanza: sono 83 su 150, divise in quattro gruppi.

### 5a. Tenute come sono (61)

Sono numeri che servono con qualunque build: colofonia, metronomo_tascabile, corda_di_budello, sordino_rotto, leggio, pece_greca, ottavino, cassa_armonica, obolo, plettro, pelle_di_tamburo, incenso, carta_da_musica, feltro, chiave_di_violino, chiave_di_basso, sordina_di_gomma, risonatore, moneta_forata, canone_doppio, controtempo, sangue_freddo, vetro_cantante, pendolo, fuga_perpetua, orchestra, sinfonia, voce_bianca, gesto_muto, ottone_lucido, bocchino, valvola, pagina_strappata, nastro_di_seta, bacchetta, corda_tesa, tappo_di_sughero, segnalibro_rosso, mantice_piccolo, grafite, bussola, lente, controcanto, assolo, legatura, forchetta_d_argento, rilegatura, pentagramma, ottava_alta, coro_infinito, partitura_perduta, bacchetta_del_maestro, manoscritto. Lente prende il posto di crine_di_cavallo e passa da +0,25 a +0,3 al danno critico.

Restano anche le 8 reliquie delle armi (faretra, pendolino, diapason_d_argento, batacchio, punta_d_acciaio, molla_d_acciaio, colla_di_pesce, campana_maggiore): valgono solo con la loro arma, ma il pool le offre solo a chi la usa.

Tre di queste entrano nel Coro **[T]**: canone_doppio, coro_infinito e controcanto.

### 5b. Tolte perché doppioni (13)

| Tolta | Doppione di |
|---|---|
| cuscinetto (+20 vita) | corda_di_budello (+25) |
| ciocca_di_crine (Voci +25%) | sordino_rotto (+30%) |
| sordina_d_ottone (danni subiti ×0,9) | pelle_di_tamburo (×0,85, che ha il costume) |
| crine_di_cavallo (danno critico +0,3) | lente (che ha il costume; passa a +0,3) |
| molla (impulso +20%) | molla_d_acciaio (+30%) |
| campanella_di_vetro (raggio delle campane +20%) | batacchio (+25%) |
| resina (parata +3) | diapason_d_argento (+4) |
| sale_amaro (Veleno +30%) | fusa in inchiostro_seppia |
| chiodo (Sanguinamento e Veleno) | lama_di_ottone e inchiostro_seppia |
| sbarra (fulmini +30%) | fusa in cristallo |
| polvere_di_gesso (stordimento) | mazzuolo |
| zolfanello (scatto che incendia) | fusa in fiammifero |
| scintilla (scatto che incendia, uguale a zolfanello) | fusa in fiammifero |

Sono tutte comuni e nessuna entra in una ricetta di fusione. Oggi `RELIC_PACKS` indica i pacchetti come intervalli di posizioni nell'array, che una cancellazione sposterebbe: lo riscrivo come elenco di id, con lo stesso contenuto di prima meno le reliquie tolte.

### 5c. Riviste perché da sole non funzionavano (17)

| Reliquia | Oggi | Dopo | Timbro |
|---|---|---|---|
| candela | 15% di Bruciatura | + 20% danni ai nemici che bruciano | ottoni [T] |
| fiammifero | Bruciatura +30% (inutile senza fuoco) | Lo scatto incendia entro 30 px (×1); Bruciatura +30% | ottoni [T] |
| lingua_di_fuoco | chi muore bruciando sparge il fuoco | ogni uccisione dà Bruciatura ×2 entro 50 px | ottoni [T] |
| vetrata | il 35% delle uccisioni sparge il fuoco | il 35% delle uccisioni dà Bruciatura ×2 entro 46 px | ottoni [T] |
| cristallo | +1 salto (inutile senza fulmini) | ogni 2 battiti un fulmine da 10; +1 salto; fulmini +30% | organo [T] |
| tempesta | i fulmini bagnano e bruciano | + i colpi d'arma hanno il 15% di scagliare un fulmine a catena (2 salti, 12 danni) | organo [T] |
| ceralacca_rossa | 12% di Sanguinamento | + 20% danni a chi sanguina | archi [T] |
| lama_di_ottone | Sanguinamento +30% | + i colpi pesanti danno Sanguinamento ×2 | archi [T] |
| vetro_di_murano | i critici esplodono (critico di base 0%) | + 5% di critico | archi [T] |
| pigna | i critici avvelenano (critico di base 0%) | + 5% di critico | legni [T] |
| inchiostro_seppia | 12% di Veleno | + Veleno +30% | legni [T] |
| zampogna | Veleno massimo +20 e Veleno +10% | + ogni 4 battiti Veleno ×2 entro 50 px | legni [T] |
| mazzuolo | stordimento +40% | ogni 4° colpo dell'arma stordisce e fa 9 danni; stordimento +40% | percussioni [T] |
| colla_d_osso | +25% agli storditi | + i colpi pesanti stordiscono | percussioni [T] |
| pedale_di_risonanza | durata degli stati ×2 | + i colpi hanno il 10% di dare uno stato a caso tra Bruciatura, Veleno e Sanguinamento | — |
| eco_di_pietra | +1 cumulo per ogni stato | come pedale_di_risonanza, 10% | — |
| trama | danni delle reazioni +30% | + i colpi hanno il 10% di Bagnare (l'Acqua reagisce con Carica e Bruciatura) | — |

Altre reliquie esistenti con un Timbro **[T]**: coro_di_braci, fiamma_eterna (ottoni); pila, marea (organo); filo_spinato (archi); campana_di_bronzo, timpano, battaglio (percussioni, battaglio è unica); tromba_d_argento, indice_proibito (coro, indice_proibito è unica).

Restano condizionali, e le tengo, spugna, sasso_di_fiume e marea, che premiano i nemici Bagnati: nella Navata Allagata l'acqua bagna, e bottiglia e fiala_d_acqua Bagnano da sole. Lascio com'è anche metamorfosi (leggendaria, raddoppia i cumuli): è il premio di una build di stati, non un oggetto da cui partire. Se vuoi le rivedo.

## 6. Cosa cambia nel codice (dopo l'ok)

- **Via i doni:**
  - simulazione: `sim/world.gd` (doni, scelte, pickup e piedistallo `boon`), `sim/run/inventory.gd` (`boon_options`, `apply_boon`, `_roll_rarity`), `sim/run/map_gen.gd`, `sim/run/run_events.gd`, `sim/bot.gd`;
  - interfaccia e vista: `game/hud.gd` (la riga dei doni e la schermata di scelta), `game/app.gd` (il Codex "Doni" e gli argomenti di debug `boons=` e `choice`), `view/world_view.gd`, `view/fx.gd`;
  - dati e meta: `core/game_data.gd`, `meta/profile.gd` (`seen.boons` si continua a leggere ma viene ignorato), `meta/challenges.gd`, `sim/run/meta_config.gd`, `tools/sim.gd`;
  - testi: le voci `boon.*`, `choice.*` e `rarity.duo` in `i18n_it.json` e `i18n_en.json`.

  Il file `boons.json` sparisce; `TIMBRO_IDS` e `TIMBRO_COLOR` passano in `relics.json`.
- **Scatto che ferisce:** oggi conta solo l'ultimo `dashStrike` raccolto, quindi fiammata, glissando, moto_perpetuo e battaglio si escluderebbero a vicenda. Lo cambio in modo che i danni si sommino e gli effetti si accodino: ogni oggetto deve funzionare anche insieme agli altri.
- **Dati:** gli oggetti nuovi e `TIMBRO_FORMS` vanno in `relics.json`, con i testi in italiano e in inglese e i numeri veri. Le icone passano da `boon:` a `relic:` in `items.lua` e l'atlante si rigenera. Nascono i 6 costumi delle Forme.
- **I dati non vengono più da TS:** da qui `godot/data/json/relics.json` diverge da `src/`, quindi non va più rilanciato `src/tools/export-data.ts` su reliquie e doni. Lo scrivo nel README.
- **Test, strada A:** rigenero `runs_gd.json` e `configs_gd.json` con `gen_runs_gd.gd`, dopo essermi accordato con la sessione dei boss. Diverge anche `test_builds.gd`, che gioca una run a copione per ogni reliquia e ogni dono e la confronta con TS: propongo un `builds_gd.json`, generato allo stesso modo, con le run delle reliquie e senza i doni. Aggiorno `test_costumes.gd` (aura dagli oggetti e Forme) e aggiungo test per le Forme, le stanze `timbro`, il negozio, la conversione dei Duetti e lo scatto che somma i danni.

## Da decidere con l'ok

1. Va bene la Forma a **3 oggetti**, con costume e bonus come in tabella? (In Isaac servono 3 oggetti.)
2. Vanno bene i pesi delle stanze, con `timbro` 28 e `relic` 28?
3. Tolgo davvero le 13 reliquie doppione, o preferisci tenerle?

## Dopo la prova dell'utente (2026-12-21)

- **Oggetti fuori dallo schermo.** L'HUD non mostra più le icone degli oggetti né le tacche delle Forme; restano il nome e il tasto della Partitura (l'attivo). In pausa c'è la voce **Oggetti**.
- **Gruppi per tipo, non per rarità:** Attivi (Partitura), Passivi, Del tuo Strumento (reliquie con `weapon`), Reliquie dei boss (`unique`), Fusioni, Dissonanze, Forme (in ombra quelle iniziate, col conteggio). I gruppi vuoti non compaiono. Li decide `App.item_type`.
- **Aura di rarità.** `PixelArt.draw_aura` disegna un alone che segue la sagoma, nel menu, nel Codex, a terra, sui piedistalli e in bottega. Il colore è `RELIC_RARITY_COLOR`: comune grigio e rara blu sono stati separati, perché prima erano due azzurri simili. Le Partiture non hanno rarità: usano il loro colore. Anche il contorno delle icone ora è della rarità, non più del Timbro.
- **Scheda.** A destra nome, etichette ed effetto completo dell'oggetto scelto, con mouse, tastiera e controller. Un test misura tutte le schede in italiano e in inglese.
- **Attivo scambiato.** La Partitura che lasci resta a terra e si può riprendere (anche tornando nella stanza; la mappa la segnala). Per non riscambiarla subito, torna raccoglibile quando ti allontani. Vale anche per gli eventi. Il bot la ignora.
- **Icone.** Le 10 reliquie uniche e le 6 Forme hanno ora un disegno proprio (`art/aseprite/item_defs_uniche.lua`).
