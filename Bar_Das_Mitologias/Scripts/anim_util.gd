class_name AnimUtil
extends RefCounted
## Funções utilitárias para tocar animações. Não guarda estado.

const MISTURA: float = 0.15   # transição (s) entre uma animação e outra, para o deus não "pular" de pose

## Nomes "lógicos" -> nomes que existem nos AnimationPlayers dos deuses.
## O resolver ignora maiúsculas e a biblioteca ("shiva/Jogar_carta" == "Jogar_carta"),
## então cobre Shiva (Jogar_carta), Hefesto (jogar), Odin (Comprar_Carta) e o Anubis (JOGAR_CARTA).
const ALIASES: Dictionary = {
	"JOGAR_CARTA": ["jogar_carta", "jogar"],
	"COMPRAR_CARTA": ["comprar_carta", "comprar"],
	"RECLAMAR": ["reclamar"],
	"IDLE": ["idle"],
}

static func resolver(player: AnimationPlayer, nome: String) -> String:
	if player == null or nome == "":
		return ""
	if player.has_animation(nome):
		return nome
	var alvo: String = nome.to_lower()
	for a in player.get_animation_list():
		var s: String = String(a)
		var minusculo: String = s.to_lower()
		if minusculo == alvo or minusculo.ends_with("/" + alvo):
			return s
	return ""

static func tocar(arvore: SceneTree, player: AnimationPlayer, nome: String, reverso: bool = false) -> void:
	if player == null or nome == "":
		return
	var anim: String = resolver(player, nome)
	if anim == "":
		return
	if reverso:
		player.play_backwards(anim)
	else:
		player.play(anim)
	var dados: Animation = player.get_animation(anim)
	if dados.loop_mode != Animation.LOOP_NONE:
		await arvore.create_timer(dados.length, false).timeout
	else:
		await player.animation_finished

## Como `resolver`, mas também tenta os apelidos (ex.: "JOGAR_CARTA" -> "hefesto/jogar").
static func resolver_alias(player: AnimationPlayer, nome: String) -> String:
	var r: String = resolver(player, nome)
	if r != "":
		return r
	for alt in ALIASES.get(nome.to_upper(), []):
		r = resolver(player, String(alt))
		if r != "":
			return r
	return ""

## Duração (s) da animação, já considerando a velocidade do player. 0 = não existe.
static func duracao(animador: AnimationPlayer, nome_anim: String) -> float:
	if animador == null or not is_instance_valid(animador):
		return 0.0
	var anim: String = resolver_alias(animador, nome_anim)
	if anim == "":
		return 0.0
	return animador.get_animation(anim).length / maxf(absf(animador.speed_scale), 0.01)

## Deixa o deus no idle, em loop (o idle é forçado a repetir para nunca congelar na última pose).
static func tocar_idle(animador: AnimationPlayer) -> void:
	if animador == null or not is_instance_valid(animador):
		return
	var idle: String = resolver_alias(animador, "IDLE")
	if idle == "":
		return
	var dados: Animation = animador.get_animation(idle)
	if dados != null and dados.loop_mode == Animation.LOOP_NONE:
		dados.loop_mode = Animation.LOOP_LINEAR
	if not animador.is_playing() or animador.current_animation != idle:
		animador.play(idle, MISTURA)

## Toca a animação e espera ela acabar, SEM voltar ao idle (para encadear, ex.: poder_1 -> poder_2).
static func tocar_animacao(animador: AnimationPlayer, nome_anim: String) -> void:
	if animador == null or not is_instance_valid(animador):
		return
	var anim: String = resolver_alias(animador, nome_anim)
	if anim == "":
		return
	animador.play(anim, MISTURA)
	await animador.get_tree().create_timer(duracao(animador, nome_anim), false).timeout

## Toca a animação, espera ela acabar e volta ao idle. Se outra animação de ação já tiver
## assumido o deus nesse meio tempo, não a atropela. Se a animação não existir, não faz nada.
static func tocar_e_voltar_idle(animador: AnimationPlayer, nome_anim: String) -> void:
	if animador == null or not is_instance_valid(animador):
		return
	var anim: String = resolver_alias(animador, nome_anim)
	if anim == "":
		return
	animador.play(anim, MISTURA)
	await animador.get_tree().create_timer(duracao(animador, nome_anim), false).timeout
	if not is_instance_valid(animador):
		return
	var atual: String = animador.current_animation
	if atual == "" or atual == anim:
		tocar_idle(animador)

## Procura, dentro do nó do deus, o AnimationPlayer que tem as animações de jogo (idle/jogar/comprar/reclamar).
static func achar_animador(no: Node) -> AnimationPlayer:
	if no == null:
		return null
	var melhor: AnimationPlayer = null
	var melhor_nota: int = 0
	for n in no.find_children("*", "AnimationPlayer", true, false):
		var player := n as AnimationPlayer
		var nota: int = 0
		for chave in ALIASES.keys():
			if resolver_alias(player, String(chave)) != "":
				nota += 1
		if nota > melhor_nota:
			melhor_nota = nota
			melhor = player
	return melhor
