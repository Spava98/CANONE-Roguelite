# M4 — Meta e narrativa: il Sagrato, gli sblocchi, i personaggi

Riferimento: piano generale §4.2 (meta), §5 (narrativa reattiva), §7 (riga M4). M3 è approvata.

## Criteri di accettazione (dal piano generale)
- Le prime 10 run sbloccano qualcosa ogni volta.
- Il salvataggio sopravvive alla ricarica e a una migrazione di versione; si esporta e si importa come stringa.

## Contenuti

| Sistema | Obiettivo M4 | Note |
|---|---|---|
| Salvataggi | profilo versionato con migrazioni, export/import | `localStorage`; stringa di export con controllo d'integrità |
| Valuta | Echi Perduti | guadagnati in ogni run (stanze, boss, biomi), spesi all'Organo del Sagrato |
| Menu principale | Sagrato · Run rapida · Run con seed · Codex · Opzioni · Salvataggio | tutto in font pixel; il seed scelto a mano vive qui (richiesta dal playtest di M3) |
| Hub | il Sagrato, stanza giocabile | 6 personaggi con cui parlare, stazioni: Leggio (personaggio, Strumento, Arrangiamento), Organo (sblocchi), Biblioteca (codex), Portale (run) |
| Sblocchi | scala dei debutti + acquisti | ogni run fino alla decima sblocca qualcosa di garantito; il resto si compra con gli Echi |
| Personaggi | 6 | passiva e Voci iniziali diverse (es. il Solista senza Voci ma con danno doppio) |
| Arrangiamenti | 12 (3 per Strumento) | varianti con meccanica propria, non solo numeri |
| Potere permanente | tetto ≈ +15% | piccoli bonus all'Organo; la maestria conta più del grind |
| Dialoghi | ≥ 200 battute (IT+EN) | code per personaggio con priorità e condizioni (morte contro X, boss battuto, Strumento usato, oggetto trovato) |
| Codex | nemici, boss, reliquie, doni, biomi, frammenti di lore | si riempie con ciò che incontri |

## Scelte di design
- I quattro Strumenti restano disponibili da subito (già giocati in M1–M3); si sbloccano Arrangiamenti, personaggi, parte del pool di reliquie, doni ed eventi.
- Lo sblocco garantito non dipende dall'esito: anche una morte rapida porta avanti la scala.

## Ordine di lavoro (ogni blocco termina giocabile, con test e commit)
1. Profilo e salvataggi: schema, migrazioni, export/import, Echi a fine run, registrazione delle scoperte.
2. Menu principale in font pixel, run con seed scelto, opzioni (lingua, volume, scossa), salvataggio.
3. Il Sagrato: stanza hub, personaggi, stazioni, finestra di dialogo pixel.
4. Sblocchi: dati, Organo, scala dei debutti, pool di oggetti condizionati.
5. Personaggi (6) e Arrangiamenti (12).
6. Dialoghi reattivi e codex con frammenti di lore.
7. Simulazione di 10 run da profilo nuovo (ognuna sblocca qualcosa), bilanciamento, verifica nel browser.

## Esito (17/11/2026)
- **Salvataggi:** profilo v2 con migrazione dal v1 (`canone.arma`), export/import come stringa con controllo d'integrità, sopravvive alla ricarica (test).
- **Menu e Sagrato:** menu principale in font pixel (Sagrato, run rapida, run con seed, codex, opzioni, salvataggio, comandi); hub giocabile con 6 personaggi e 4 stazioni.
- **Sblocchi:** 29 voci all'Organo, scala di 10 debutti; test "10 run da profilo nuovo sbloccano qualcosa ogni volta" verde.
- **Personaggi e Arrangiamenti:** 6 personaggi (Corifea, Solista, Gemella, Organista, Campanaro, Muta), 12 Arrangiamenti.
- **Narrativa:** 97 conversazioni, 203 battute per lingua; codex in 6 categorie con 12 frammenti di lore.
- **Bilanciamento:** 300 run del bot, 29,3% di vittorie (M3: 29%), 0 bloccate, 0 crash, vittorie in 13,7 min di gioco del bot.
- **Test:** 187 verdi; typecheck pulito.
- **Rimandato a M5/M6:** battute fino a ~400, frammenti di lore da oggetti e stanze segrete, commenti dei boss alle run precedenti.
