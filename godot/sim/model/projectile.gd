class_name Projectile
extends RefCounted

var x := 0.0
var y := 0.0
var px := 0.0
var py := 0.0
var vx := 0.0
var vy := 0.0
var r := 3.0
var damage := 0.0
var life := 360
var bounce := false
## Proiettile del giocatore (frecce, Fendente riflesso, nova): colpisce i nemici.
var friendly := false
## Chi l'ha scoccato (-1 giocatore, 0..n Voce) e come conta il colpo.
var src := -1
var kind := "effect"
var pierce := 0
## Freccia dell'Arco: resta conficcata nel bersaglio.
var stick := false
var burst := false
## Insieme degli id colpiti (null finché non serve).
var hit_ids: Variant = null
## Passa sopra i banchi (le parole del Gran Bibliotecario).
var high := false
var dead := false
## Ricerca del giocatore: rotazione massima per tick (radianti) e tick rimasti; 0 = nessuna.
var home := 0.0
var home_t := 0
## Forma del proiettile nemico da disegnare ("" = punto; "croma", "goccia", "nota" per i boss rifatti).
var look := ""
