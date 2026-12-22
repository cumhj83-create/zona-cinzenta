extends SceneTree
var bad=0
func check(ok,n):
	print(n,": ","ok" if ok else "FALHOU")
	if not ok: bad+=1
func _initialize():
	await process_frame
	var m=load("res://main.tscn").instantiate(); root.add_child(m)
	for i in 30: await physics_frame
	for n in ["Pistola","Fuzil","Sniper"]:
		m.press(n); var a=m.ammo[n][0]; m.cd=0; m.shoot(); check(m.ammo[n][0]==a-1,"tiro "+n)
		m.cd=0; m.reload(); check(m.ammo[n][0]==a,"recarga "+n)
	m.press("MIRAR"); check(m.aim,"mirar")
	m.hp=50; m.press("CURAR"); check(m.hp==90,"curar")
	m.press("MOCHILA"); check(m.inv,"mochila"); m.press("Fechar")
	if bad==0: print("TESTE OK")
	quit(bad)
