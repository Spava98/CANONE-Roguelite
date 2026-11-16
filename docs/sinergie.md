# Sinergie a tre pezzi

Dieci combinazioni che fanno qualcosa che nessuno dei pezzi fa da solo. Ognuna è verificata da un test in `tests/synergies.test.ts` (stesso numero). Servono anche da guida per chi vuole costruire una build.

| # | Nome | Pezzi | Cosa succede |
|---|---|---|---|
| 1 | Coro di fuoco | Coro di braci + Fanfara (Ottoni, Accordo) + Rogo (Ottoni) | Ogni Accordo carica di Bruciatura tutto il gruppo (3 + 4 cumuli); chi muore bruciando esplode. Un Accordo apre una catena di esplosioni. |
| 2 | Tempesta perfetta | Tempesta + Tutti (Organo, Accordo) + Cristallo | L'Accordo scatena un fulmine su 5 nemici; il fulmine li bagna e li incendia, quindi scatta Vapore su ognuno. |
| 3 | Canone di sangue | Pizzicato (Archi, attacco) + Arcata (Archi, Voce) + Legato (Archi) | Tu e la Voce accumulate Sanguinamento a turno: ogni colpo successivo fa più danno, e Legato aggiunge il 25% su chi sanguina. |
| 4 | Emorragia tossica | Pizzicato (Archi) + Canna (Legni, Voce) + Linfa rossa (Duetto Legni + Archi) | Sanguinamento dal tuo colpo, Veleno dalla Voce e dal Duetto: scatta Emorragia, che consuma entrambi in un colpo da 4 danni per cumulo. |
| 5 | Messa da requiem | Requiem + Mano sinistra + Bacchetta del direttore | Ogni quattro battiti un Accordo parte da solo; ogni terzo Accordo esplode più largo; ogni uccisione lascia un'eco che esplode. |
| 6 | Specchio d'eco | Specchio d'acqua + Eco detonante + Canone doppio | Due Voci, una delle quali riflessa: ogni tuo scatto diventa due esplosioni in punti diversi della stanza. |
| 7 | Fermata perfetta | Corona + Staccato + Plettro (Diapason) | Fermo per un battito: il colpo è critico (Staccato), vale +150% con onda d'urto (Corona) e, se è il terzo della combo, +40% (Plettro). |
| 8 | Direttore muto | Gesto muto + Canone doppio + Sordino rotto | I tuoi colpi non fanno danno ma contano per l'Accordo: tu dai il tempo, le Voci fanno il lavoro. |
| 9 | Risonanza segnata | Canto (Coro, attacco) + Canne d'eco (Organo, Voce) + Conduttore (Organo) | Tu segni, la Voce carica: scatta Risonanza e il fulmine colpisce tutti i nemici segnati della stanza. |
| 10 | Diluvio | Onda portante + Arpa eolia + Sasso di fiume | Le onde non ti toccano, fanno il triplo ai nemici e li bagnano; i nemici bagnati che colpisci restano storditi. |

Altre combinazioni trovate durante lo sviluppo, non ancora coperte da test:
- **Campane + Squillo + Brace viva**: ogni rintocco è un colpo dell'arma, quindi la Bruciatura arriva a tutti i nemici nel raggio di ogni campana.
- **Arco + Punta d'acciaio + Colla di pesce**: le note perforano più nemici e restano conficcate in tutti; la detonazione colpisce l'intera fila.
- **Metronomo + Metronomo d'oro + Unisono (Partitura)**: la serie di battiti non si azzera e per quattro battiti ogni impulso diventa un Accordo.
