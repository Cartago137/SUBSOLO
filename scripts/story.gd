extends RefCounted
## Original, optional environmental story. No entry gates survival or construction.
const RECORDS := {
	"radio": {
		"title": "01  ·  Frequência 07",
		"site": "Abrigo 07",
		"text": "Dia 17. Se alguém estiver ouvindo, o vale não foi evacuado por completo. A rede de energia caiu e o sinal das estações desapareceu. Deixei o Abrigo 07 abastecido para quem chegasse depois de mim. Não espere por ordens. Mantenha a água limpa e as luzes funcionando. — Iara, técnica do vale."
	},
	"workshop": {
		"title": "02  ·  Caderno da oficina",
		"site": "Oficina",
		"text": "O ruído começou nos transformadores, três noites antes do apagão. Alguns moradores deixaram de reconhecer os vizinhos. A prefeitura fechou a estrada, mas um caminhão ainda conseguiu partir para o depósito. Separei peças para o abrigo. Se eu não voltar, alguém ainda pode consertar o que sobrou."
	},
	"warehouse": {
		"title": "03  ·  Manifesto de carga",
		"site": "Depósito",
		"text": "A carga do comboio não era uma arma. Eram filtros, baterias e caixas de sementes. O destino mudou para uma estação de escuta nas colinas. A última anotação foi apagada pela chuva. Há uma coordenada riscada e uma frase: 'o silêncio não significa que estamos sozinhos'."
	},
	"relay": {
		"title": "04  ·  Sinal na colina",
		"site": "Relé Norte",
		"text": "Registro recuperado: uma voz repete o indicativo do Abrigo 07. A transmissão chega de além das montanhas, mas seu horário é sempre o mesmo. Talvez seja uma gravação, talvez um sobrevivente. Quem estiver no vale pode escolher responder... ou continuar construindo um lugar seguro. O próximo capítulo está em suas mãos."
	}
}
const ORDER := ["radio","workshop","warehouse","relay"]

static func render(discovered: Array[String]) -> String:
	var text := "DIA 17  /  O VALE DA CINZA\n\nVocê despertou em um vale isolado após o Grande Silêncio. A rede elétrica caiu, a estrada foi bloqueada e antigos moradores vagam entre as ruínas. O Abrigo 07 é sua chance de sobreviver.\n\nA história é opcional. Explore no seu ritmo, reúna recursos e reconstrua o abrigo.\n\nREGISTROS ENCONTRADOS  %d / %d\n" % [discovered.size(),ORDER.size()]
	for id in ORDER:
		var entry: Dictionary = RECORDS[id]
		text += "\n"+entry.title+"  /  "+entry.site+"\n"
		text += (entry.text if id in discovered else "Registro ainda não encontrado.")+"\n"
	return text
