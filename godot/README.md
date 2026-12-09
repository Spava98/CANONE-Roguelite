# CANONE — versione Godot

Porting del gioco su Godot 4.6 (GDScript) per l'uscita su Steam. Piano completo in [docs/plan/godot-porting.md](../docs/plan/godot-porting.md).

## Aprire il progetto

1. Avvia l'editor Godot 4.6.2.
2. Scegli *Importa*, poi seleziona `godot/project.godot`.
3. Premi **F5** per avviare il gioco.

## Test

I test girano senza finestra e confrontano il codice GDScript con la versione TypeScript.

1. Dalla radice del repo, rigenera i vettori di confronto (solo se cambia il codice TS di riferimento):

   ```powershell
   npm run golden
   ```

2. Dalla cartella `godot/`, avvia i test (il percorso è quello dell'editor sul Desktop):

   ```powershell
   & "$env:USERPROFILE\Desktop\Godot_v4.6.2-stable_win64.exe\Godot_v4.6.2-stable_win64_console.exe" --headless --path . -s res://tests/run_tests.gd
   ```

Ogni metodo `test_*` dei file `tests/test_*.gd` è un test. Il codice d'uscita è 0 se passano tutti.

## Esportare per Windows

Serve una sola volta: nell'editor, *Editor → Gestisci modelli di esportazione → Scarica e installa*.

Poi, dalla cartella `godot/`:

```powershell
& "$env:USERPROFILE\Desktop\Godot_v4.6.2-stable_win64.exe\Godot_v4.6.2-stable_win64_console.exe" --headless --path . --export-release Windows build/windows/CANONE.exe
```

## Struttura

| Cartella | Contenuto |
|---|---|
| `core/` | RNG, matematica, tuning, azioni di input. Porting 1:1 dalla versione TS. |
| `sim/` | Simulazione deterministica, senza nodi (da G1). |
| `view/`, `ui/` | Grafica e interfaccia (da G1). |
| `assets/` | Sprite dipinti, shader, font, audio. Unità di disegno: 4 px per unità di simulazione. |
| `tests/` | Runner headless, test e `golden/` (vettori generati da `npm run golden`). |
