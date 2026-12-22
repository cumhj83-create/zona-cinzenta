extends Node3D
const W={"Pistola":[25,12,.25,false],"Fuzil":[30,30,.11,true],"Sniper":[110,5,1.1,false]}
var p:=CharacterBody3D.new(); var cam:=Camera3D.new(); var gun:=Node3D.new()
var env:=Environment.new(); var sun:=DirectionalLight3D.new(); var rain:=GPUParticles3D.new()
var hud:=Control.new(); var mats={}; var ammo={}; var cur="Fuzil"; var hp=100.0; var meds=3
var cd=0.0; var t=0.3; var kills=0; var aim=false; var dot=false; var inv=false
var joy_id=-1; var look_id=-1; var fire_id=-1; var joy_o=Vector2.ZERO; var move=Vector2.ZERO; var foes=[]

func mat(n,s=0.3,metal=0.0):
	var k=n+str(s)
	if not mats.has(k):
		var m=StandardMaterial3D.new()
		m.albedo_texture=load("res://tex/%s.png"%n)
		m.normal_enabled=true; m.normal_texture=load("res://tex/%s_n.png"%n)
		m.uv1_triplanar=true; m.uv1_scale=Vector3.ONE*s; m.metallic=metal; m.roughness=0.45 if metal>0 else 0.9
		mats[k]=m
	return mats[k]
func mesh(par,me,pos,m):
	var i=MeshInstance3D.new(); i.mesh=me; i.position=pos; i.material_override=m; par.add_child(i); return i
func box(par,size,pos,m,solid=false):
	var b=BoxMesh.new(); b.size=size; var i=mesh(par,b,pos,m)
	if solid:
		var s=StaticBody3D.new(); var c=CollisionShape3D.new(); var sh=BoxShape3D.new(); sh.size=size; c.shape=sh; s.add_child(c); i.add_child(s)
	return i
func cyl(par,top,bot,h,pos,m,seg=24):
	var c=CylinderMesh.new(); c.top_radius=top; c.bottom_radius=bot; c.height=h; c.radial_segments=seg; return mesh(par,c,pos,m)

func _ready():
	var sky=Sky.new(); sky.sky_material=ProceduralSkyMaterial.new()
	env.background_mode=Environment.BG_SKY; env.sky=sky; env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.glow_enabled=true; env.fog_enabled=true; env.fog_density=0.006
	var we=WorldEnvironment.new(); we.environment=env; add_child(we)
	sun.shadow_enabled=true; sun.directional_shadow_max_distance=90; add_child(sun)
	var floor_body=StaticBody3D.new(); var fc=CollisionShape3D.new(); fc.shape=WorldBoundaryShape3D.new(); floor_body.add_child(fc); add_child(floor_body)
	var pl=PlaneMesh.new(); pl.size=Vector2(600,600); mesh(self,pl,Vector3.ZERO,mat("ground",0.15))
	seed(7); forest()
	for x in [-60,-25]:
		cyl(self,8,14,22,Vector3(x,11,-90),mat("concrete",0.1),48); cyl(self,10,8,14,Vector3(x,29,-90),mat("concrete",0.1),48)
	for i in 10:
		var o=Vector3(randf_range(-55,55),0,randf_range(-55,20)); var h=randf_range(4,14)
		box(self,Vector3(9,h,7),o+Vector3(0,h/2,0),mat("concrete"),true)
		for y in range(2,int(h),3):
			for x in [-3,0,3]: box(self,Vector3(1.4,1.5,0.1),o+Vector3(x,y,3.55),mat("metal",0.5,0.8))
	var cs=CollisionShape3D.new(); cs.shape=CapsuleShape3D.new(); cs.position.y=1; p.add_child(cs)
	p.position=Vector3(0,0,30); add_child(p); cam.position.y=1.7; cam.far=500; p.add_child(cam); cam.add_child(gun)
	for n in W: ammo[n]=[W[n][1],W[n][1]*4]
	equip(cur)
	var pm=ParticleProcessMaterial.new(); pm.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents=Vector3(20,1,20)
	pm.direction=Vector3.DOWN; pm.spread=2; pm.initial_velocity_min=18; pm.initial_velocity_max=22
	var drop=QuadMesh.new(); drop.size=Vector2(0.012,0.5); var dm=StandardMaterial3D.new(); dm.transparency=1; dm.albedo_color=Color(0.8,0.85,0.9,0.4); dm.billboard_mode=2; dm.shading_mode=0; drop.material=dm
	rain.process_material=pm; rain.draw_pass_1=drop; rain.amount=2500; rain.lifetime=0.8; rain.visibility_aabb=AABB(Vector3(-25,-20,-25),Vector3(50,30,50)); add_child(rain)
	for i in 8: spawn()
	var l=CanvasLayer.new(); add_child(l); l.add_child(hud); hud.set_anchors_preset(15); hud.mouse_filter=2; hud.draw.connect(draw_hud)

func forest():
	var trunk=CylinderMesh.new(); trunk.top_radius=0.15; trunk.bottom_radius=0.3; trunk.height=3; trunk.material=mat("bark",0.8)
	var crown=CylinderMesh.new(); crown.top_radius=0; crown.bottom_radius=1.9; crown.height=5; crown.radial_segments=9; crown.material=mat("leaf",0.7)
	var pts=[]
	for i in 1800:
		var v=Vector3(randf_range(-250,250),0,randf_range(-250,250))
		if Vector2(v.x,v.z).length()>65: pts.append(v)
	for d in [[trunk,1.5],[crown,4.5]]:
		var mm=MultiMesh.new(); mm.transform_format=1; mm.mesh=d[0]; mm.instance_count=pts.size()
		for i in pts.size(): mm.set_instance_transform(i,Transform3D(Basis(),pts[i]+Vector3(0,d[1],0)))
		var n=MultiMeshInstance3D.new(); n.multimesh=mm; add_child(n)

func equip(n):
	cur=n; aim=false; dot=false
	for c in gun.get_children(): c.queue_free()
	var long={"Pistola":0.25,"Fuzil":0.6,"Sniper":0.85}[n]; var m=mat("metal",3,0.85)
	box(gun,Vector3(0.07,0.1,long*0.7),Vector3(0,0,-long*0.35),m)
	cyl(gun,0.018,0.018,long*0.6,Vector3(0,0.02,-long),m).rotation.x=PI/2
	box(gun,Vector3(0.05,0.16,0.07),Vector3(0,-0.11,-0.04),mat("wood",3)).rotation.x=0.25
	if n!="Pistola":
		box(gun,Vector3(0.06,0.1,0.28),Vector3(0,-0.03,0.13),mat("wood",3)); box(gun,Vector3(0.045,0.2,0.08),Vector3(0,-0.14,-0.25),m)
	if n=="Sniper": cyl(gun,0.035,0.035,0.3,Vector3(0,0.1,-0.2),m).rotation.x=PI/2
	for s in [Vector3(0.02,-0.14,0),Vector3(-0.05,-0.1,-long*0.6)]:
		box(gun,Vector3(0.09,0.09,0.4),s+Vector3(0,0,0.22),mat("cloth",4))

func spawn():
	var f=StaticBody3D.new(); var c=CollisionShape3D.new(); var sh=CapsuleShape3D.new(); sh.radius=0.45; sh.height=1.9; c.shape=sh; c.position.y=0.95; f.add_child(c)
	box(f,Vector3(0.7,0.8,0.4),Vector3(0,1.15,0),mat("cloth",1))
	var head=SphereMesh.new(); head.radius=0.23; head.height=0.46; mesh(f,head,Vector3(0,1.78,0),mat("wood",1))
	for x in [-0.2,0.2]: cyl(f,0.13,0.11,0.8,Vector3(x,0.4,0),mat("metal",1))
	for x in [-0.47,0.47]: cyl(f,0.1,0.08,0.75,Vector3(x,1.15,0),mat("cloth",1))
	var tag=Label3D.new(); tag.position.y=2.3; tag.billboard=1; tag.font_size=48; f.add_child(tag)
	var a=randf()*TAU; f.position=p.position+Vector3(cos(a),0,sin(a))*randf_range(25,50); f.set_meta("hp",100); f.set_meta("tag",tag); tag.text="100"
	add_child(f); foes.append(f)

func shoot():
	var a=ammo[cur]
	if cd>0 or hp<=0: return
	if a[0]<=0: reload(); return
	a[0]-=1; cd=W[cur][2]; cam.rotation.x+=0.012; gun.position.z+=0.06
	var from=cam.global_position; var q=PhysicsRayQueryParameters3D.create(from,from-cam.global_basis.z*300,0xffffffff,[p.get_rid()])
	var h=get_world_3d().direct_space_state.intersect_ray(q)
	var fl=OmniLight3D.new(); fl.light_color=Color(1,0.7,0.3); fl.light_energy=3; fl.position=Vector3(0,0,-1); cam.add_child(fl); get_tree().create_timer(0.05).timeout.connect(fl.queue_free)
	if h and h.collider in foes:
		var f=h.collider; var v=f.get_meta("hp")-W[cur][0]; f.set_meta("hp",v); f.get_meta("tag").text=str(v); blood(h.position)
		if v<=0: foes.erase(f); f.queue_free(); kills+=1; spawn()
func blood(pos):
	var b=CPUParticles3D.new(); var s=BoxMesh.new(); s.size=Vector3.ONE*0.05; var m=StandardMaterial3D.new(); m.albedo_color=Color(0.4,0,0); s.material=m
	b.mesh=s; b.one_shot=true; b.explosiveness=1; b.amount=30; b.spread=180; b.initial_velocity_min=1; b.initial_velocity_max=4; b.position=pos; add_child(b); get_tree().create_timer(1.2).timeout.connect(b.queue_free)
func reload():
	var a=ammo[cur]; var n=min(W[cur][1]-a[0],a[1]); a[0]+=n; a[1]-=n; cd=1.2

func _physics_process(d):
	cd=max(cd-d,0); t=fmod(t+d/600.0,1.0)
	var k=clamp(sin(t*TAU)+0.3,0.03,1.0); sun.rotation=Vector3(-0.15-k*0.8,0.7,0); sun.light_energy=k*1.2; sun.light_color=Color(1,0.6,0.35).lerp(Color.WHITE,k*0.6)
	env.background_energy_multiplier=max(k,0.1); env.fog_light_color=Color(0.45,0.34,0.27)*max(k,0.15)
	rain.emitting=fmod(t,0.5)>0.3; rain.position=p.position+Vector3(0,12,0)
	var dir=p.basis*Vector3(move.x,0,move.y)
	p.velocity=Vector3(dir.x*6,p.velocity.y-18*d,dir.z*6)
	if hp>0: p.move_and_slide()
	cam.fov=lerp(cam.fov,(15.0 if cur=="Sniper" else 50.0) if aim else 75.0,d*12)
	gun.visible=not(aim and cur=="Sniper")
	gun.position=gun.position.lerp(Vector3(0,-0.11 if dot else -0.09,-0.3) if aim else Vector3(0.22,-0.22,-0.35),d*12)
	if fire_id>=0 and W[cur][3]: shoot()
	for f in foes:
		var to=p.position-f.position; to.y=0
		if to.length()>1.4: f.position+=to.normalized()*2.2*d
		else: hp=max(hp-12*d,0)
		if to.length()>0.1: f.rotation.y=atan2(to.x,to.z)
	hud.queue_redraw()

func buttons():
	var s=hud.size
	var b={"ATIRAR":[Vector2(s.x-170,s.y-210),80],"MIRAR":[Vector2(s.x-160,160),60],"RECARGA":[Vector2(s.x-340,s.y-130),55],"PULAR":[Vector2(s.x-70,s.y-90),50],"CURAR":[Vector2(150,210),60],"TROCAR":[Vector2(s.x/2+90,s.y-60),50],"MOCHILA":[Vector2(s.x/2-90,s.y-60),50]}
	if inv:
		b={}; var i=0
		for n in ["Pistola","Fuzil","Sniper","Red dot","Fechar"]:
			b[n]=[Vector2(s.x/2-360+i*180,s.y/2),80]; i+=1
	return b
func press(n):
	if n in W: equip(n); inv=false
	elif n=="Red dot":
		dot=not dot
		var old=gun.get_node_or_null("dot")
		if old: old.free()
		if dot:
			var m=StandardMaterial3D.new(); m.albedo_color=Color.RED; m.emission_enabled=true; m.emission=Color.RED
			box(gun,Vector3.ONE*0.012,Vector3(0,0.09,-0.2),m).name="dot"
	elif n=="Fechar": inv=false
	elif n=="MIRAR": aim=not aim
	elif n=="RECARGA": reload()
	elif n=="PULAR":
		if p.is_on_floor(): p.velocity.y=6
	elif n=="CURAR":
		if meds>0 and hp>0 and hp<100: meds-=1; hp=min(hp+40,100)
	elif n=="TROCAR": equip(W.keys()[(W.keys().find(cur)+1)%3]); dot=false
	elif n=="MOCHILA": inv=true; move=Vector2.ZERO
func _input(e):
	if e is InputEventScreenTouch:
		if not e.pressed:
			if e.index==joy_id: joy_id=-1; move=Vector2.ZERO
			if e.index==fire_id: fire_id=-1
			if e.index==look_id: look_id=-1
			return
		if hp<=0: get_tree().reload_current_scene(); return
		var b=buttons()
		for n in b:
			if e.position.distance_to(b[n][0])<b[n][1]:
				if n=="ATIRAR": fire_id=e.index; look_id=e.index; shoot()
				else: press(n)
				return
		if inv: return
		if e.position.x<hud.size.x*0.4: joy_id=e.index; joy_o=e.position
		else: look_id=e.index
	elif e is InputEventScreenDrag:
		if e.index==joy_id: move=((e.position-joy_o)/90).limit_length(1)
		elif e.index==look_id:
			var s=0.0012 if aim else 0.004
			p.rotation.y-=e.relative.x*s; cam.rotation.x=clamp(cam.rotation.x-e.relative.y*s,-1.4,1.4)
func text(pos,s,size=20):
	var f=ThemeDB.fallback_font; hud.draw_string(f,pos-Vector2(150,-size/3.0),s,HORIZONTAL_ALIGNMENT_CENTER,300,size)
func draw_hud():
	var s=hud.size
	if inv: hud.draw_rect(Rect2(Vector2.ZERO,s),Color(0,0,0,0.75))
	var b=buttons()
	for n in b: hud.draw_circle(b[n][0],b[n][1],Color(1,1,1,0.18)); text(b[n][0],n)
	if not inv:
		var o=joy_o if joy_id>=0 else Vector2(180,s.y-180)
		hud.draw_circle(o,90,Color(1,1,1,0.12)); hud.draw_circle(o+move*90,40,Color(1,1,1,0.35))
		hud.draw_circle(s/2,3,Color.RED if aim and dot else Color.WHITE)
	text(Vector2(s.x-170,45),"%s  %d / %d"%[cur,ammo[cur][0],ammo[cur][1]],28)
	text(Vector2(170,45),"VIDA %d  Kits %d  Abates %d"%[hp,meds,kills],24)
	if hp<=0: text(s/2,"VOCÊ MORREU - toque para voltar",40)
