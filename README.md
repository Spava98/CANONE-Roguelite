# CANONE

Roguelite d'azione top-down in pixel art. Sei l'ultima Corifea in una cattedrale sommersa: ogni tua azione viene ripetuta dalle tue Voci qualche battuta dopo, e quando un tuo colpo e quello di una Voce arrivano insieme scatta un Accordo.

![Menu principale di CANONE](docs/img/titolo.png)

| Navata Allagata | Organaro Annegato |
|---|---|
| ![Una stanza della Navata Allagata](docs/img/navata.png) | ![Il boss Organaro Annegato](docs/img/organaro.png) |

## Giocare su Windows

Non serve installare nulla.

1. Apri la pagina [Releases](https://github.com/Spava98/CANONE-Roguelite/releases) e scarica lo zip per Windows (`CANONE-…-windows.zip`) dalla versione più recente.
2. Estrai tutto lo zip in una cartella. `CANONE.exe` e `CANONE.pck` devono restare insieme.
3. Avvia `CANONE.exe`.

L'exe non è firmato, quindi Windows può mostrare l'avviso *PC protetto da Windows*: scegli **Ulteriori informazioni → Esegui comunque**.

Serve Windows a 64 bit con una scheda grafica e driver aggiornati. Per ora c'è solo la versione Windows.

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

Nelle **Opzioni** trovi lingua (italiano/inglese), schermo intero (anche con F11 o Alt+Invio), dimensione della finestra, vsync, volume generale, di musica ed effetti, scossa dello schermo, lampi, colori per il daltonismo, velocità del gioco, telegrafi marcati e ampiezza della mira assistita.

## Salvataggi

Il profilo (sblocchi, Codex, Contrappunto) e la run in corso stanno in `%APPDATA%\Godot\app_userdata\CANONE`, nei file `profile.json` e `run.json`. Sono separati dal gioco: per aggiornare basta sostituire i due file del gioco con quelli nuovi.

La **run in corso** si salva da sola all'ingresso di ogni stanza. Se chiudi il gioco, o scegli *Salva ed esci* dalla pausa, la ritrovi in **Continua la run** nel menu principale: riparte dall'ingresso della stanza in cui eri. Se inizi una run nuova, quella salvata conta come abbandonata (tieni metà degli Echi).

Da **Salvataggio**, nel menu principale, puoi esportare, importare o cancellare il profilo.

## Segnalare un problema

**Segnala un problema**, nel menu principale e in pausa, copia negli appunti versione, computer, seme della run e ultimi errori: incollali nel messaggio e racconta cosa è successo. Il gioco non manda niente da solo.

## Problemi comuni

- **Il gioco non parte:** controlla di avere estratto lo zip e che `CANONE.pck` sia accanto a `CANONE.exe`. Se non basta, aggiorna i driver della scheda grafica.
- **Non si sente l'audio:** controlla i volumi in **Opzioni** e, nel menu principale, il tasto M, che toglie e rimette l'audio.

## Sviluppare la versione Godot

Il gioco è in `godot/` e usa Godot 4.6.2. Importa `godot/project.godot` nell'editor e premi F5. Test, argomenti per le verifiche e arte sono spiegati in [godot/README.md](godot/README.md).

Per creare la build di Windows: *Progetto → Esporta → Windows* (servono i template di esportazione). I file finiscono in `godot/build/windows/`, che Git ignora. Il numero di versione sta in `meta/run_save.gd`, `project.godot` ed `export_presets.cfg`; le istruzioni per chi prova la beta in `docs/beta/LEGGIMI.txt`; l'icona si rigenera con `uv run art/icon.py`.

## Versione browser (TypeScript)

È la versione originale da cui è nato il porting. Le novità più recenti, come la mappa esplorabile e i boss rifatti, ci sono solo in quella Godot.

### Cosa serve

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

### Avviarla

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

### Comandi npm

| Comando | A cosa serve |
|---|---|
| `npm test` | Esegue i test (dati, determinismo dei seed, sistemi di gioco). |
| `npm run typecheck` | Controlla i tipi TypeScript. |
| `npm run build` | Crea la versione pubblicabile nella cartella `dist/`. |
| `npm run preview` | Serve la versione di `dist/` per provarla in locale. |
| `npm run sim -- 200` | Fa giocare 200 run a un bot senza grafica e stampa un report (vittorie, crash, durata, reliquie). Opzioni: `prudente`, `grado=N`, `endless`. |

**Strumenti di sviluppo:** aggiungi `?debug` all'indirizzo (per esempio <http://localhost:5173/?debug>). Così si attivano il pannello di tuning (F1), i tasti F2–F8 (Voci, stress test, libera la stanza, reliquia a caso, vai al boss), e seed e FPS nell'HUD. In modalità debug il browser non chiede conferma se chiudi la scheda durante una run. Senza `?debug` questi comandi sono disattivati.

La cartella `dist/` è statica: si può pubblicare su qualunque hosting di file (GitHub Pages, Netlify, itch.io come gioco HTML).

## Struttura

- `godot/`: il gioco in Godot (simulazione, interfaccia, arte, test).
- `art/`: sorgenti Aseprite e script che generano l'arte e l'audio del titolo.
- `src/`: versione browser in TypeScript.
- `tests/`: test della versione browser, con Vitest.
- `docs/`: piani e note di progetto.
