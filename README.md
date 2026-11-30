# CANONE

Roguelite d'azione top-down per browser. Sei l'ultima Corifea in una cattedrale sommersa: ogni tua azione viene ripetuta dalle tue Voci qualche battuta dopo, e quando un tuo colpo e quello di una Voce arrivano insieme scatta un Accordo.

Grafica e audio sono generati dal codice: oltre al progetto non c'è niente da scaricare.

## Cosa serve

- **Node.js 20 o più recente** (sviluppato con Node 24). Si scarica da <https://nodejs.org> (versione LTS). `npm` è incluso.
- **Git**, per clonare il progetto (<https://git-scm.com>). In alternativa, su GitHub: *Code → Download ZIP*, poi estrai la cartella.
- Un browser recente: Chrome, Edge, Firefox o Safari.

Per controllare cosa hai installato:

```bash
node -v
```

```bash
git --version
```

## Scaricare e avviare

1. Clona il progetto ed entra nella cartella:

   ```bash
   git clone https://github.com/Spava98/CANONE-Roguelite.git
   ```

   ```bash
   cd CANONE-Roguelite
   ```

2. Installa le dipendenze (la prima volta, o dopo un aggiornamento):

   ```bash
   npm install
   ```

3. Avvia il gioco:

   ```bash
   npm run dev
   ```

4. Apri nel browser l'indirizzo che compare nel terminale, di solito <http://localhost:5173>. Se la porta è occupata, Vite ne usa un'altra (5174, 5175…) e la scrive.

Per chiudere il server: `Ctrl+C` nel terminale.

Per aggiornare a una versione nuova: `git pull`, poi di nuovo `npm install` e `npm run dev`.

## Comandi di gioco

| Azione | Tastiera e mouse | Gamepad |
|---|---|---|
| Muoversi | WASD o frecce | Levetta sinistra |
| Mirare | Mouse | Levetta destra (mira assistita regolabile) |
| Attaccare | Click sinistro o J | RT o X |
| Scatto | Spazio o Shift sinistro | A, RB o LT |
| Speciale | Click destro o F | B |
| Partitura (attivo) | Q | LB |
| Interagire | E | Y |
| Pausa / indietro | Esc o P | Start / B |

I tasti della tastiera si cambiano in **Comandi** (menu principale o pausa): scegli l'azione, premi il tasto nuovo. Ogni azione ha due tasti; un tasto già usato passa all'azione nuova. Esc, Invio, P, Tab e i tasti F restano ai menu e non si assegnano. Il mouse e il gamepad hanno i comandi fissi.

Nelle **Opzioni** trovi lingua (italiano/inglese), volume generale, di musica ed effetti, scossa dello schermo, lampi, colori per il daltonismo, velocità del gioco, telegrafi marcati e ampiezza della mira assistita.

## Salvataggi

Il profilo (sblocchi, codex, Contrappunto) si salva nel browser, nel `localStorage`, alla voce `canone.profile`. È legato al browser e all'indirizzo usato: con un altro browser o un'altra porta si parte da zero. Per spostarlo usa **Salvataggio → Esporta negli appunti / Importa** dal menu principale.

La **run in corso** si salva da sola all'ingresso di ogni stanza (chiave `canone.run`). Se chiudi la scheda, o scegli *Salva ed esci* dalla pausa, la ritrovi in **Continua la run** nel menu principale: riparte dall'ingresso della stanza in cui eri. Se inizi una run nuova, quella salvata conta come abbandonata (tieni metà degli Echi).

## Altri comandi

| Comando | A cosa serve |
|---|---|
| `npm test` | Esegue i test (dati, determinismo dei seed, sistemi di gioco). |
| `npm run typecheck` | Controlla i tipi TypeScript. |
| `npm run build` | Crea la versione pubblicabile nella cartella `dist/`. |
| `npm run preview` | Serve la versione di `dist/` per provarla in locale. |
| `npm run sim -- 200` | Fa giocare 200 run a un bot senza grafica e stampa un report (vittorie, crash, durata, reliquie). Opzioni: `prudente`, `grado=N`, `endless`. |

**Strumenti di sviluppo:** aggiungi `?debug` all'indirizzo (per esempio <http://localhost:5173/?debug>). Così si attivano il pannello di tuning (F1), i tasti F2–F8 (Voci, stress test, libera la stanza, reliquia a caso, vai al boss), e seed e FPS nell'HUD. In modalità debug il browser non chiede conferma se chiudi la scheda durante una run. Senza `?debug` questi comandi sono disattivati.

La cartella `dist/` è statica: si può pubblicare su qualunque hosting di file (GitHub Pages, Netlify, itch.io come gioco HTML).

## Problemi comuni

- **`npm` non è riconosciuto:** Node non è installato, oppure il terminale era aperto prima dell'installazione. Chiudilo e riaprilo.
- **Errori durante `npm install`:** quasi sempre Node troppo vecchio; installa la versione LTS.
- **Non si sente l'audio:** il browser attiva l'audio solo dopo un tasto o un click; premi un tasto nella schermata iniziale.
- **Il gamepad non risponde:** con la finestra del gioco in primo piano premi un pulsante del gamepad, così il browser lo rileva.

## Struttura

- `src/engine/`: motore (ciclo a 60 Hz, input, rendering, audio, salvataggi).
- `src/game/`: simulazione, Voci, run, interfaccia.
- `src/data/`: contenuti (armi, reliquie, nemici, boss, biomi, dialoghi, testi in italiano e inglese).
- `tests/`: test con Vitest.
- `docs/`: piani e note di progetto.
