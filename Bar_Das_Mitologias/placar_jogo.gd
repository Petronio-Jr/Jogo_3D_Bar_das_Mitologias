class_name PlacarVitorias3D
extends Node3D
## Placar da "melhor de 3" em texto 3D (Label3D), com 2 personagens por linha.
##
## USO: crie um Node3D, anexe este script e posicione/gire ele na frente do objeto
## (pode ser filho do objeto). Ele acha o controlador do jogo sozinho e se atualiza
## quando o placar muda. Ajuste o tamanho com `pixel_size` e o espaçamento no Inspector.

@export var titulo: String = "PLACAR"
@export var colunas: int = 2                      # personagens por linha
@export var mostrar_jogador: bool = true
@export var nome_do_jogador: String = "Você"      # no código o jogador é "Humano"
@export var nomes_antes_do_jogo: PackedStringArray = ["Humano", "Anubis", "Hefesto", "Odin"]
@export var pixel_size: float = 0.004             # tamanho do texto no mundo
@export var tamanho_fonte: int = 48
@export var espaco_x: float = 0.9                 # distância entre colunas (m)
@export var espaco_y: float = 0.35                # distância entre linhas (m)
@export var cor_nome: Color = Color.WHITE
@export var cor_vencedor: Color = Color(1.0, 0.82, 0.2)
@export var visivel_dos_dois_lados: bool = false

var _ctrl: ControladorJogo
var _assinatura: String = ""
var _acum: float = 0.0


func _ready() -> void:
	_atualizar()


func _process(delta: float) -> void:
	_acum += delta
	if _acum >= 0.25:
		_acum = 0.0
		_atualizar()


func _controlador() -> ControladorJogo:
	if _ctrl == null or not is_instance_valid(_ctrl):
		_ctrl = get_tree().get_first_node_in_group("controlador_jogo") as ControladorJogo
	return _ctrl


func _dados() -> Array:
	var lista: Array = []
	var c: ControladorJogo = _controlador()
	if c != null and not c.jogadores.is_empty():
		for j in c.jogadores:
			if j.eh_o_player and not mostrar_jogador:
				continue
			lista.append([j.nome, int(c.vitorias_jogadores.get(j.nome, 0))])
	else:
		for nome in nomes_antes_do_jogo:
			if nome == "Humano" and not mostrar_jogador:
				continue
			lista.append([nome, 0])
	return lista


func _novo_label(texto: String, pos: Vector3, tamanho: int, cor: Color) -> Label3D:
	var l := Label3D.new()
	l.text = texto
	l.position = pos
	l.font_size = tamanho
	l.pixel_size = pixel_size
	l.modulate = cor
	l.outline_size = 8
	l.double_sided = visivel_dos_dois_lados
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(l)
	return l


func _atualizar() -> void:
	var c: ControladorJogo = _controlador()
	var objetivo: int = c.objetivo_vitorias if c != null else 2
	var dados: Array = _dados()

	var assinatura: String = str(objetivo) + "|" + str(dados)
	if assinatura == _assinatura:
		return
	_assinatura = assinatura

	for filho in get_children():
		filho.queue_free()

	var cols: int = maxi(colunas, 1)
	var linhas: int = int(ceil(dados.size() / float(cols)))

	# Título no topo
	_novo_label("%s - Melhor de %d" % [titulo, objetivo * 2 - 1], Vector3(0.0, espaco_y, 0.0), tamanho_fonte, cor_nome)

	for i in range(dados.size()):
		var nome: String = dados[i][0]
		var vitorias: int = dados[i][1]
		var col: int = i % cols
		var linha: int = i / cols
		var x: float = (col - (cols - 1) / 2.0) * espaco_x
		var y: float = -linha * espaco_y
		var texto: String = "%s\nVitórias: %d" % [nome_do_jogador if nome == "Humano" else nome, vitorias]
		_novo_label(texto, Vector3(x, y, 0.0), tamanho_fonte, cor_vencedor if vitorias >= objetivo else cor_nome)
