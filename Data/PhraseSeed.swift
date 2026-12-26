import Foundation

/// Coleção inicial embutida com 150 frases completas em inglês americano
/// organizadas em 10 situações reais da rotina do Lucas (enfermeiro e coordenador APH em SP).
///
/// IDs determinísticos (UUIDv5-style fixos) garantem que o progresso de revisão espaçada
/// nunca se perca entre atualizações ou reinstalações.
public enum PhraseSeed {
    private static let baseDate = Date(timeIntervalSince1970: 1_766_707_200) // Dez/2026

    private static func make(
        _ index: Int,
        _ situation: PhraseSituation,
        _ english: String,
        _ portuguese: String,
        note: String? = nil
    ) -> PhraseItem {
        let hex = String(format: "00000000-0000-4000-8000-%012d", index)
        let id = UUID(uuidString: hex) ?? UUID()
        return PhraseItem(
            id: id,
            english: english,
            portuguese: portuguese,
            situation: situation,
            source: .seed,
            note: note,
            createdAt: baseDate.addingTimeInterval(Double(index))
        )
    }

    public static let all: [PhraseItem] = [
        // 1. Acordar e manhã (15 frases)
        make(101, .acordar, "I'm hungry, so I'm going to have breakfast", "Estou com fome, então vou tomar café da manhã"),
        make(102, .acordar, "I need five more minutes.", "Preciso de mais cinco minutos."),
        make(103, .acordar, "I didn't sleep well last night.", "Não dormi bem ontem à noite."),
        make(104, .acordar, "How's the weather today?", "Como está o tempo hoje?"),
        make(105, .acordar, "I need a strong cup of coffee right now.", "Preciso de um café forte agora."),
        make(106, .acordar, "I forgot to set my alarm.", "Esqueci de colocar o despertador."),
        make(107, .acordar, "I'm running a little late this morning.", "Estou um pouco atrasado hoje de manhã."),
        make(108, .acordar, "Let me take a quick shower.", "Deixa eu tomar um banho rápido."),
        make(109, .acordar, "Have you seen my keys?", "Você viu minhas chaves?"),
        make(110, .acordar, "I feel way more rested today.", "Me sinto muito mais descansado hoje."),
        make(111, .acordar, "It's pretty chilly outside this morning.", "Está bem friozinho lá fora hoje de manhã."),
        make(112, .acordar, "I'm heading out in ten minutes.", "Vou sair em dez minutos."),
        make(113, .acordar, "Don't forget to grab your jacket.", "Não esquece de pegar sua jaqueta."),
        make(114, .acordar, "I woke up before my alarm went off.", "Acordei antes do despertador tocar."),
        make(115, .acordar, "Today is going to be a long day.", "Hoje vai ser um dia longo."),

        // 2. Indo para o trabalho / transporte (15 frases)
        make(201, .transporte, "I missed the train", "Perdi o trem"),
        make(202, .transporte, "Traffic is crazy today.", "O trânsito está uma loucura hoje."),
        make(203, .transporte, "The subway is super crowded.", "O metrô está lotado."),
        make(204, .transporte, "I'm waiting at the bus stop.", "Estou esperando no ponto de ônibus."),
        make(205, .transporte, "I'll be there in about twenty minutes.", "Chego aí em uns vinte minutos."),
        make(206, .transporte, "There was an accident on the avenue.", "Teve um acidente na avenida."),
        make(207, .transporte, "I'm taking the next train.", "Vou pegar o próximo trem."),
        make(208, .transporte, "Is this seat taken?", "Este lugar está ocupado?"),
        make(209, .transporte, "Where do I transfer to the green line?", "Onde faço baldeação para a linha verde?"),
        make(210, .transporte, "My ride just canceled on me.", "Meu carro de aplicativo acabou de cancelar."),
        make(211, .transporte, "I'm stuck in bumper-to-bumper traffic.", "Estou preso no trânsito parado."),
        make(212, .transporte, "I should make it on time.", "Acho que consigo chegar no horário."),
        make(213, .transporte, "Excuse me, I'm getting off here.", "Com licença, vou descer aqui."),
        make(214, .transporte, "Let me check the route on the map.", "Deixa eu ver o caminho no mapa."),
        make(215, .transporte, "It's raining hard, so traffic is slow.", "Está chovendo forte, então o trânsito está lento."),

        // 3. No plantão / atendimento pré-hospitalar (15 frases)
        make(301, .plantao, "I'm on call tonight.", "Estou de plantão hoje à noite."),
        make(302, .plantao, "We're on our way to the scene.", "Estamos a caminho da ocorrência."),
        make(303, .plantao, "Let me check your blood pressure.", "Deixa eu verificar sua pressão arterial."),
        make(304, .plantao, "Can you tell me where it hurts?", "Pode me dizer onde dói?"),
        make(305, .plantao, "He's conscious and breathing normally.", "Ele está consciente e respirando normalmente."),
        make(306, .plantao, "Do you take any daily medications?", "Você toma algum medicamento todos os dias?"),
        make(307, .plantao, "Are you allergic to any medication?", "Você tem alergia a algum medicamento?"),
        make(308, .plantao, "We need to keep the airway clear.", "Precisamos manter a via aérea pérvia."),
        make(309, .plantao, "I'm handing off the patient now.", "Estou passando o caso do paciente agora."),
        make(310, .plantao, "What time did the symptoms start?", "A que horas começaram os sintomas?"),
        make(311, .plantao, "Please stay calm, we're here to help you.", "Fique calmo, estamos aqui para ajudar você."),
        make(312, .plantao, "On a scale from one to ten, how bad is the pain?", "De um a dez, qual é a intensidade da dor?"),
        make(313, .plantao, "Let's double-check the ambulance supplies.", "Vamos conferir novamente os materiais da ambulância."),
        make(314, .plantao, "I'm coordinating two units right now.", "Estou coordenando duas equipes agora."),
        make(315, .plantao, "My shift ends at seven in the morning.", "Meu plantão termina às sete da manhã."),

        // 4. Chegando em casa cansado (15 frases)
        make(401, .chegandoCasa, "I'm almost home", "Estou quase em casa"),
        make(402, .chegandoCasa, "I need a shower and some water", "Preciso de um banho e um pouco de água"),
        make(403, .chegandoCasa, "I'm completely wiped out today.", "Estou completamente esgotado hoje."),
        make(404, .chegandoCasa, "Finally, I'm home.", "Finalmente cheguei em casa."),
        make(405, .chegandoCasa, "What a day. I just want to lie down.", "Que dia. Só quero deitar."),
        make(406, .chegandoCasa, "I left my bag by the door.", "Deixei minha mochila perto da porta."),
        make(407, .chegandoCasa, "I'm not going anywhere else tonight.", "Não vou sair para lugar nenhum hoje à noite."),
        make(408, .chegandoCasa, "Let me kick off my shoes and relax.", "Deixa eu tirar os sapatos e relaxar."),
        make(409, .chegandoCasa, "I'm going to bed early tonight.", "Vou dormir cedo hoje."),
        make(410, .chegandoCasa, "Do we have anything easy for dinner?", "Temos algo prático para jantar?"),
        make(411, .chegandoCasa, "My feet are killing me after that shift.", "Meus pés estão doendo muito depois desse plantão."),
        make(412, .chegandoCasa, "I just need ten minutes of silence.", "Só preciso de dez minutos de silêncio."),
        make(413, .chegandoCasa, "Let's watch something light tonight.", "Vamos assistir algo leve hoje à noite."),
        make(414, .chegandoCasa, "I forgot to put my phone on the charger.", "Esqueci de colocar o celular para carregar."),
        make(415, .chegandoCasa, "Tomorrow is my day off, thank goodness.", "Amanhã é minha folga, ainda bem."),

        // 5. Comida e dieta (15 frases)
        make(501, .comida, "I'm trying to eat healthier lately.", "Estou tentando comer melhor ultimamente."),
        make(502, .comida, "I'm starving. Let's grab something to eat.", "Estou morrendo de fome. Vamos comer alguma coisa."),
        make(503, .comida, "Could I get that without onions?", "Pode trazer isso sem cebola?"),
        make(504, .comida, "I prepped my meals for the whole week.", "Preparei minhas marmitas para a semana toda."),
        make(505, .comida, "I need to drink more water today.", "Preciso beber mais água hoje."),
        make(506, .comida, "I'm cutting back on sugar and soda.", "Estou diminuindo açúcar e refrigerante."),
        make(507, .comida, "That smells amazing.", "Isso está com um cheiro incrível."),
        make(508, .comida, "Can I have the sauce on the side?", "Pode colocar o molho à parte?"),
        make(509, .comida, "I'm pretty full already, thanks.", "Já estou bem cheio, obrigado."),
        make(510, .comida, "Let's split the dessert.", "Vamos dividir a sobremesa."),
        make(511, .comida, "I usually skip late-night snacks.", "Costumo evitar lanches tarde da noite."),
        make(512, .comida, "Do you want to order takeout tonight?", "Quer pedir comida hoje à noite?"),
        make(513, .comida, "I need something high in protein.", "Preciso de algo rico em proteína."),
        make(514, .comida, "I'm just grabbing a quick bite.", "Vou só fazer um lanche rápido."),
        make(515, .comida, "This tastes even better than I expected.", "Isso está ainda mais gostoso do que eu esperava."),

        // 6. Treino e corpo (15 frases)
        make(601, .treino, "I'm heading to the gym after work.", "Vou para a academia depois do trabalho."),
        make(602, .treino, "Today is leg day.", "Hoje é dia de perna."),
        make(603, .treino, "My shoulders are really sore today.", "Meus ombros estão bem doloridos hoje."),
        make(604, .treino, "I need to stretch before I start.", "Preciso alongar antes de começar."),
        make(605, .treino, "How many sets do you have left?", "Quantas séries faltam para você?"),
        make(606, .treino, "Can we work in together?", "Podemos revezar o aparelho?"),
        make(607, .treino, "I'm trying to stay consistent this year.", "Estou tentando manter a constância este ano."),
        make(608, .treino, "I skipped my workout yesterday, so I'm going today.", "Faltei no treino ontem, então vou hoje."),
        make(609, .treino, "Let's go for a quick run outside.", "Vamos dar uma corrida rápida lá fora."),
        make(610, .treino, "I feel so much better after working out.", "Me sinto muito melhor depois de treinar."),
        make(611, .treino, "My lower back feels a bit tight.", "Minha lombar está um pouco travada."),
        make(612, .treino, "I'm focusing on form, not heavy weight.", "Estou focando na execução, não em carga pesada."),
        make(613, .treino, "Let me catch my breath for a second.", "Deixa eu recuperar o fôlego por um segundo."),
        make(614, .treino, "I need to get back on track with my sleep.", "Preciso colocar meu sono nos trilhos de novo."),
        make(615, .treino, "One more rep, you've got this.", "Mais uma repetição, você consegue."),

        // 7. Conversa do dia a dia (15 frases)
        make(701, .conversa, "I can't wait", "Mal posso esperar"),
        make(702, .conversa, "How's your week going so far?", "Como está sendo sua semana até agora?"),
        make(703, .conversa, "It's been a pretty busy week for me.", "Tem sido uma semana bem corrida para mim."),
        make(704, .conversa, "Sounds like a plan.", "Combinado, parece um ótimo plano."),
        make(705, .conversa, "That makes a lot of sense.", "Isso faz muito sentido."),
        make(706, .conversa, "I totally get what you mean.", "Entendo totalmente o que você quer dizer."),
        make(707, .conversa, "Let me get back to you on that.", "Te dou um retorno sobre isso."),
        make(708, .conversa, "No worries at all.", "Sem problema nenhum."),
        make(709, .conversa, "Let's catch up sometime this weekend.", "Vamos colocar o papo em dia neste fim de semana."),
        make(710, .conversa, "I didn't mean to bother you.", "Não quis incomodar você."),
        make(711, .conversa, "By the way, did you see that message?", "A propósito, você viu aquela mensagem?"),
        make(712, .conversa, "I'm really proud of how far I've come.", "Estou muito orgulhoso de quanto já evoluí."),
        make(713, .conversa, "Take your time, there's no rush.", "Sem pressa, leve o tempo que precisar."),
        make(714, .conversa, "I'll text you when I get there.", "Te mando mensagem quando eu chegar lá."),
        make(715, .conversa, "It was really nice talking to you.", "Foi muito bom conversar com você."),

        // 8. Compras e dinheiro (15 frases)
        make(801, .compras, "How much is this altogether?", "Quanto fica tudo isso?"),
        make(802, .compras, "Do you take contactless payment?", "Vocês aceitam pagamento por aproximação?"),
        make(803, .compras, "I'm just looking around, thank you.", "Estou só dando uma olhada, obrigado."),
        make(804, .compras, "Is there a discount if I pay upfront?", "Tem desconto se eu pagar à vista?"),
        make(805, .compras, "Can I pay by credit card?", "Posso pagar no cartão de crédito?"),
        make(806, .compras, "Could I get a receipt, please?", "Pode me dar a nota/comprovante, por favor?"),
        make(807, .compras, "Do you have this in a larger size?", "Você tem isso em um tamanho maior?"),
        make(808, .compras, "That's a bit over my budget.", "Isso passa um pouco do meu orçamento."),
        make(809, .compras, "I need to save up for a trip.", "Preciso juntar dinheiro para uma viagem."),
        make(810, .compras, "Is this on sale today?", "Isso está em promoção hoje?"),
        make(811, .compras, "Can I try this on?", "Posso experimentar isso?"),
        make(812, .compras, "I'd like to return this item.", "Gostaria de devolver este item."),
        make(813, .compras, "Let's split the bill evenly.", "Vamos dividir a conta igualmente."),
        make(814, .compras, "My card got declined for some reason.", "Meu cartão foi recusado por algum motivo."),
        make(815, .compras, "I'm trying to spend less this month.", "Estou tentando gastar menos este mês."),

        // 9. Viagem (15 frases)
        make(901, .viagem, "Where is the boarding gate?", "Onde fica o portão de embarque?"),
        make(902, .viagem, "My flight has been delayed.", "Meu voo foi atrasado."),
        make(903, .viagem, "I have a reservation under my name.", "Tenho uma reserva no meu nome."),
        make(904, .viagem, "What time is checkout?", "A que horas é o check-out?"),
        make(905, .viagem, "Could you recommend a good place to eat?", "Pode recomendar um bom lugar para comer?"),
        make(906, .viagem, "Where can I pick up my luggage?", "Onde posso retirar minha bagagem?"),
        make(907, .viagem, "Do you have the Wi-Fi password?", "Você tem a senha do Wi-Fi?"),
        make(908, .viagem, "How far is the hotel from the airport?", "Qual é a distância do hotel até o aeroporto?"),
        make(909, .viagem, "I'm traveling for vacation.", "Estou viajando a passeio."),
        make(910, .viagem, "Is breakfast included?", "O café da manhã está incluído?"),
        make(911, .viagem, "Could I get a window seat?", "Pode me dar um assento na janela?"),
        make(912, .viagem, "I lost my way. Can you help me?", "Me perdi. Você pode me ajudar?"),
        make(913, .viagem, "Can we take a picture here?", "Podemos tirar uma foto aqui?"),
        make(914, .viagem, "I'm here for five days.", "Estou aqui por cinco dias."),
        make(915, .viagem, "What's the best way to get downtown?", "Qual é o melhor jeito de ir para o centro?"),

        // 10. Frases de resgate / Modo trava (15 frases)
        make(1001, .resgate, "Sorry, let me think.", "Desculpa, deixa eu pensar."),
        make(1002, .resgate, "How do you say that in English?", "Como se diz isso em inglês?"),
        make(1003, .resgate, "Can you say that again, slowly?", "Pode repetir isso mais devagar?"),
        make(1004, .resgate, "Give me one second, I know this word.", "Me dá um segundo, eu sei essa palavra."),
        make(1005, .resgate, "Wait, let me rephrase that.", "Espera, deixa eu dizer de outro jeito."),
        make(1006, .resgate, "I understand, I just need a moment to answer.", "Eu entendi, só preciso de um instante para responder."),
        make(1007, .resgate, "What does that word mean?", "O que essa palavra significa?"),
        make(1008, .resgate, "I'm still practicing my English, thanks for your patience.", "Ainda estou praticando meu inglês, obrigado pela paciência."),
        make(1009, .resgate, "Did I say that right?", "Eu falei isso certo?"),
        make(1010, .resgate, "I lost my train of thought.", "Perdi o fio da meada."),
        make(1011, .resgate, "Let me check how to say it.", "Deixa eu conferir como se fala isso."),
        make(1012, .resgate, "You can speak normally, just a bit slower.", "Pode falar normalmente, só um pouco mais devagar."),
        make(1013, .resgate, "It's on the tip of my tongue.", "Está na ponta da língua."),
        make(1014, .resgate, "I mean something like this...", "Quero dizer algo tipo assim..."),
        make(1015, .resgate, "Could you give me an example?", "Pode me dar um exemplo?")
    ]
}
