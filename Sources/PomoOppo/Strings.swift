import Foundation

/// The app's languages. AUTO (the default) follows the system's language.
enum Lang: String, CaseIterable {
    case en, es, pt

    /// The system's language, or English when it isn't one of ours.
    static var system: Lang {
        let code = Locale.preferredLanguages.first.map { String($0.prefix(2)).lowercased() } ?? "en"
        return Lang(rawValue: code) ?? .en
    }

    /// What dates are written with.
    var locale: Locale { Locale(identifier: ["en": "en_US", "es": "es_ES", "pt": "pt_BR"][rawValue]!) }
}

/// Every text the apps show, in English, Spanish and Portuguese. `{name}`-style placeholders are filled in by `tr`.
/// This is the only copy: `--app-data` exports it to the Windows and Android apps (data.js).
enum L10n {
    static var lang: Lang = .en

    /// key: [English, Español, Português]
    static let table: [String: [String]] = [
        // Phases
        "phase.focus": ["FOCUS", "ENFOQUE", "FOCO"],
        "phase.shortBreak": ["SHORT BREAK", "DESCANSO CORTO", "PAUSA CURTA"],
        "phase.longBreak": ["LONG BREAK", "DESCANSO LARGO", "PAUSA LONGA"],

        // Tabs
        "tab.timer": ["TIMER", "RELOJ", "TIMER"],
        "tab.stats": ["STATS", "DATOS", "DADOS"],
        "tab.pals": ["PALS", "AMIGOS", "AMIGOS"],
        "tab.setup": ["SETUP", "AJUSTES", "AJUSTES"],

        // Timer
        "timer.start": ["START", "EMPEZAR", "INICIAR"],
        "timer.pause": ["PAUSE", "PAUSA", "PAUSAR"],
        "timer.resume": ["RESUME", "CONTINUAR", "CONTINUAR"],
        "timer.reset": ["RESET", "REINICIAR", "REINICIAR"],
        "timer.skip": ["SKIP", "SALTAR", "PULAR"],
        "timer.today": ["TODAY", "HOY", "HOJE"],
        "timer.streak": ["STREAK {n}", "RACHA {n}", "SEQUÊNCIA {n}"],
        "timer.goalMet": ["GOAL MET", "META CUMPLIDA", "META CUMPRIDA"],
        "timer.check": ["CHECK {time}", "LÍMITE {time}", "PRAZO {time}"],
        "timer.phew": ["PHEW. OKAY!", "¡UF! ¡MENOS MAL!", "UFA! QUE ALÍVIO!"],
        "timer.remaining": ["{time} remaining", "Quedan {time}", "Faltam {time}"],
        "art": ["Pixel art of {name}", "{name} en pixel art", "{name} em pixel art"],

        // Captions under the scene
        "cap.goalDone": ["Goal done. {name} is proud of you!", "¡Meta cumplida! {name} te aplaude.", "Meta cumprida! {name} está te aplaudindo."],
        "cap.ready": ["{name} is ready when you are.", "{name} te espera para empezar.", "{name} está esperando você para começar."],
        "cap.paused": ["Paused. {name} will wait.", "En pausa. {name} te espera.", "Em pausa. {name} espera você."],
        "cap.breakIdle": ["Break time. Start when ready.", "Hora del descanso. Empezá cuando quieras.", "Hora da pausa. Comece quando quiser."],
        "cap.focus": ["Shh... {name} is hard at work.", "Shh... {name} está trabajando duro.", "Psiu... {name} está trabalhando duro."],
        "cap.rest": ["{name} is napping.", "{name} está durmiendo la siesta.", "{name} está tirando uma soneca."],
        "cap.party": ["Daily goal reached!", "¡Meta del día cumplida!", "Meta do dia cumprida!"],

        // The drama
        "drama.tragedy": ["You missed today's goal... {name} couldn't handle it.",
                          "No cumpliste la meta de hoy... {name} no lo soportó.",
                          "Você não cumpriu a meta de hoje... {name} não aguentou."],
        "drama.revealOppo": ["...psst. Opossums play dead when stressed. Oppo is fine! Tomorrow is a new day.",
                             "...psst. Las zarigüeyas se hacen las muertas cuando se estresan. ¡Oppo está bien! Mañana es otro día.",
                             "...psiu. Gambás se fingem de mortos quando ficam estressados. O Oppo está bem! Amanhã é outro dia."],
        "drama.revealPal": ["...psst. {name} learned to play dead from Oppo. All fine! Tomorrow is a new day.",
                            "...psst. {name} aprendió de Oppo a hacerse el muerto. ¡Todo bien! Mañana es otro día.",
                            "...psiu. {name} aprendeu com o Oppo a se fingir de morto. Tudo bem! Amanhã é outro dia."],

        // Pals
        "species.opossum": ["OPOSSUM", "ZARIGÜEYA", "GAMBÁ"],
        "species.raccoon": ["RACCOON", "MAPACHE", "GUAXINIM"],
        "species.fox": ["FOX", "ZORRO", "RAPOSA"],
        "species.mouse": ["MOUSE", "RATÓN", "RATINHO"],
        "species.capybara": ["CAPYBARA", "CARPINCHO", "CAPIVARA"],
        "species.bunny": ["BUNNY", "CONEJO", "COELHO"],
        "species.dachshund": ["DACHSHUND", "PERRO SALCHICHA", "SALSICHA"],
        "species.cat": ["CAT", "GATO", "GATO"],
        "unlock.free": ["YOUR FIRST PAL", "TU PRIMER AMIGO", "SEU PRIMEIRO AMIGO"],
        "unlock.pomodoros": ["FINISH {n} POMODOROS", "COMPLETÁ {n} POMODOROS", "COMPLETE {n} POMODOROS"],
        "unlock.goalDays": ["HIT YOUR GOAL ON {n} DAYS", "CUMPLÍ TU META {n} DÍAS", "CUMPRA SUA META EM {n} DIAS"],
        "unlock.streak": ["REACH A {n} DAY STREAK", "LOGRÁ UNA RACHA DE {n} DÍAS", "FAÇA UMA SEQUÊNCIA DE {n} DIAS"],
        "unlock.studyDays": ["STUDY ON {n} DAYS", "ESTUDIÁ {n} DÍAS", "ESTUDE EM {n} DIAS"],
        "pal.label": ["{name} the {species}", "{name}, {species}", "{name}, {species}"],
        "pal.locked": ["Locked. {rule}", "Bloqueado. {rule}", "Bloqueado. {rule}"],

        // Premium (Android, Google Play)
        "prem.tag": ["PREMIUM", "PREMIUM", "PREMIUM"],
        "prem.locked": ["Premium. Tap to unlock.", "Premium. Tocá para desbloquear.", "Premium. Toque para desbloquear."],
        "prem.what": ["PREMIUM: 4 NEW PALS TO EARN BY STUDYING, AND EVERY PALETTE. ONE PAYMENT.",
                      "PREMIUM: 4 AMIGOS NUEVOS PARA GANAR ESTUDIANDO, Y TODAS LAS PALETAS. UN SOLO PAGO.",
                      "PREMIUM: 4 AMIGOS NOVOS PARA GANHAR ESTUDANDO, E TODAS AS PALETAS. UM SÓ PAGAMENTO."],
        "prem.get": ["GET PREMIUM", "OBTENER PREMIUM", "OBTER PREMIUM"],
        "prem.notYet": ["NOT AVAILABLE YET. TRY AGAIN IN A WHILE.",
                        "TODAVÍA NO ESTÁ DISPONIBLE. PROBÁ EN UN RATO.",
                        "AINDA NÃO ESTÁ DISPONÍVEL. TENTE DAQUI A POUCO."],
        "prem.pending": ["PAYMENT PENDING...", "PAGO PENDIENTE...", "PAGAMENTO PENDENTE..."],
        "prem.unavailable": ["GOOGLE PLAY ISN'T AVAILABLE ON THIS PHONE",
                             "GOOGLE PLAY NO ESTÁ DISPONIBLE EN ESTE CELULAR",
                             "O GOOGLE PLAY NÃO ESTÁ DISPONÍVEL NESTE CELULAR"],
        "prem.owned": ["PREMIUM ♥ THANK YOU!", "PREMIUM ♥ ¡GRACIAS!", "PREMIUM ♥ OBRIGADO!"],
        "prem.founder": ["FOUNDER ♥ EVERYTHING IS YOURS", "FUNDADOR ♥ TODO ES TUYO", "FUNDADOR ♥ TUDO É SEU"],

        // Stats
        "stats.week": ["WEEK", "SEMANA", "SEMANA"],
        "stats.month": ["MONTH", "MES", "MÊS"],
        "stats.thisWeek": ["THIS WEEK", "ESTA SEMANA", "ESTA SEMANA"],
        "stats.total": ["TOTAL", "TOTAL", "TOTAL"],
        "stats.avg": ["DAILY AVG", "PROMEDIO DIARIO", "MÉDIA DIÁRIA"],
        "stats.goals": ["GOALS MET", "METAS CUMPLIDAS", "METAS CUMPRIDAS"],
        "stats.pomodoros": ["POMODOROS", "POMODOROS", "POMODOROS"],
        "stats.allTime": ["ALL TIME", "DESDE SIEMPRE", "DESDE SEMPRE"],
        "stats.best": ["BEST STREAK", "MEJOR RACHA", "MELHOR SEQUÊNCIA"],
        "stats.days": ["MTWTFSS", "LMMJVSD", "STQQSSD"],
        "stats.legend": ["A square fills in when you finish a pomodoro that day",
                         "El cuadro se llena al completar un pomodoro en el día",
                         "O quadrado enche ao completar um pomodoro no dia"],
        "stats.daysDone": ["DAYS WITH A POMODORO", "DÍAS CON POMODORO", "DIAS COM POMODORO"],
        "stats.quote": ["\u{201C}Success is the sum of small efforts, repeated day in and day out.\u{201D}",
                        "\u{201C}El éxito es la suma de pequeños esfuerzos repetidos día tras día.\u{201D}",
                        "\u{201C}O sucesso é a soma de pequenos esforços repetidos dia após dia.\u{201D}"],
        "stats.quoteBy": ["- ROBERT COLLIER", "- ROBERT COLLIER", "- ROBERT COLLIER"],
        "stats.prevWeek": ["Previous week", "Semana anterior", "Semana anterior"],
        "stats.nextWeek": ["Next week", "Semana siguiente", "Próxima semana"],
        "stats.prevMonth": ["Previous month", "Mes anterior", "Mês anterior"],
        "stats.nextMonth": ["Next month", "Mes siguiente", "Próximo mês"],
        "stats.chart": ["Focus time per day", "Tiempo de enfoque por día", "Tempo de foco por dia"],
        "stats.calendar": ["{n} days with a pomodoro this month", "{n} días con un pomodoro este mes", "{n} dias com um pomodoro neste mês"],

        // Setup
        "set.focus": ["FOCUS", "ENFOQUE", "FOCO"],
        "set.short": ["SHORT BREAK", "DESCANSO CORTO", "PAUSA CURTA"],
        "set.long": ["LONG BREAK", "DESCANSO LARGO", "PAUSA LONGA"],
        "set.every": ["LONG EVERY", "LARGO CADA", "LONGA A CADA"],
        "set.goal": ["DAILY GOAL", "META DIARIA", "META DIÁRIA"],
        "set.check": ["CHECK AT", "REVISAR A LAS", "VERIFICAR ÀS"],
        "set.palette": ["PALETTE", "PALETA", "PALETA"],
        "set.language": ["LANGUAGE", "IDIOMA", "IDIOMA"],
        "set.auto": ["AUTO", "AUTO", "AUTO"],
        "set.autoStart": ["AUTO-START NEXT", "ENCADENAR SESIONES", "ENCADEAR SESSÕES"],
        "set.sounds": ["8-BIT SOUNDS", "SONIDOS 8-BIT", "SONS 8-BIT"],
        "set.popup": ["POP-UP WHEN DONE", "AVISO AL TERMINAR", "AVISO AO TERMINAR"],
        "set.apply": ["APPLY", "APLICAR", "APLICAR"],
        "set.login": ["LAUNCH AT LOGIN", "ABRIR AL INICIAR SESIÓN", "ABRIR AO INICIAR SESSÃO"],
        "set.dev": ["DEVELOPER MODE", "MODO DESARROLLADOR", "MODO DESENVOLVEDOR"],
        "set.devHint": ["ALL PALS UNLOCKED FOR PREVIEW. USE THE DEV BAR ON TIMER.",
                        "TODOS LOS AMIGOS DESBLOQUEADOS PARA PROBAR. USÁ LA BARRA DEV EN RELOJ.",
                        "TODOS OS AMIGOS DESBLOQUEADOS PARA TESTE. USE A BARRA DEV NO TIMER."],
        "set.support": ["SUPPORT OPPO ♥", "APOYÁ A OPPO ♥", "APOIE O OPPO ♥"],
        "set.share": ["SHARE POMO OPPO", "COMPARTIR POMO OPPO", "COMPARTILHAR POMO OPPO"],
        "set.copied": ["LINK COPIED!", "¡ENLACE COPIADO!", "LINK COPIADO!"],
        "set.shareHelp": ["Copies the link to Pomo Oppo's website, to send to a friend.",
                          "Copia el enlace a la página de Pomo Oppo, para mandárselo a alguien.",
                          "Copia o link do site do Pomo Oppo, para mandar para alguém."],
        "set.supportHelp": ["Oppo is free. If it helps you study, you can buy its maker a coffee.",
                            "Oppo es gratis. Si te ayuda a estudiar, podés invitarle un cafecito a su creador.",
                            "O Oppo é grátis. Se ele te ajuda a estudar, você pode pagar um café para o criador."],
        "set.quit": ["QUIT", "SALIR", "SAIR"],
        "set.report": ["REPORT A BUG", "REPORTAR UN ERROR", "REPORTAR UM ERRO"],
        "set.reportHelp": ["Writes an email to Pomo Oppo's maker.", "Escribe un email al creador de Pomo Oppo.",
                           "Escreve um email para o criador do Pomo Oppo."],
        "report.subject": ["Pomo Oppo: bug report", "Pomo Oppo: reporte de error", "Pomo Oppo: relato de erro"],
        "report.body": ["What happened? What were you doing when it happened?",
                        "¿Qué pasó? ¿Qué estabas haciendo cuando pasó?",
                        "O que aconteceu? O que você estava fazendo quando aconteceu?"],
        "set.decrease": ["Decrease {label}", "Bajar {label}", "Diminuir {label}"],
        "set.increase": ["Increase {label}", "Subir {label}", "Aumentar {label}"],
        "set.prev": ["Previous {label}", "{label} anterior", "{label} anterior"],
        "set.next": ["Next {label}", "{label} siguiente", "Próximo {label}"],
        "sig.line": ["POMO OPPO {version} - BY {author}", "POMO OPPO {version} - POR {author}", "POMO OPPO {version} - POR {author}"],
        "sig.write": ["Write to {author}", "Escribile a {author}", "Escreva para {author}"],

        // First run
        "wel.hi": ["HI! I'M OPPO.", "¡HOLA! SOY OPPO.", "OI! EU SOU O OPPO."],
        "wel.1": ["SET A DAILY GOAL AND A CHECK TIME IN SETUP.",
                  "ELEGÍ UNA META DIARIA Y UNA HORA LÍMITE EN AJUSTES.",
                  "DEFINA UMA META DIÁRIA E UM HORÁRIO LIMITE EM AJUSTES."],
        "wel.2": ["PRESS START. I'LL WORK RIGHT NEXT TO YOU.",
                  "TOCÁ EMPEZAR. VOY A TRABAJAR A TU LADO.",
                  "TOQUE EM INICIAR. VOU TRABALHAR DO SEU LADO."],
        "wel.3": ["MISS YOUR GOAL BY CHECK TIME AND... SOMETHING DRAMATIC HAPPENS TO ME.",
                  "SI NO LLEGÁS A LA META A ESA HORA... ME PASA ALGO DRAMÁTICO.",
                  "SE NÃO CUMPRIR A META ATÉ ESSE HORÁRIO... ALGO DRAMÁTICO ACONTECE COMIGO."],
        "wel.4": ["KEEP IT UP TO UNLOCK NEW PALS!", "¡SEGUÍ ASÍ Y DESBLOQUEÁ NUEVOS AMIGOS!", "CONTINUE ASSIM PARA DESBLOQUEAR NOVOS AMIGOS!"],
        "wel.phone": ["LEAVE THE APP ANYTIME: I'LL KEEP COUNTING AND PING YOU WHEN IT'S TIME.",
                      "SALÍ DE LA APP CUANDO QUIERAS: SIGO CONTANDO Y TE AVISO CUANDO SEA HORA.",
                      "PODE SAIR DO APP: EU CONTINUO CONTANDO E TE AVISO NA HORA."],
        "wel.tray": ["I LIVE NEXT TO THE CLOCK, IN THE TASKBAR. NOT THERE? OPEN THE HIDDEN ICONS ARROW.",
                     "VIVO JUNTO AL RELOJ, EN LA BARRA DE TAREAS. ¿NO ME VES? ABRÍ LA FLECHITA DE ÍCONOS OCULTOS.",
                     "MORO AO LADO DO RELÓGIO, NA BARRA DE TAREFAS. NÃO ME VÊ? ABRA A SETINHA DE ÍCONES OCULTOS."],
        "wel.go": ["LET'S GO!", "¡VAMOS!", "VAMOS LÁ!"],

        // "Session done" pop-up
        "end.cycle": ["CYCLE COMPLETE!", "¡CICLO COMPLETO!", "CICLO COMPLETO!"],
        "end.pomodoro": ["POMODORO DONE!", "¡POMODORO TERMINADO!", "POMODORO CONCLUÍDO!"],
        "end.breakOver": ["BREAK'S OVER!", "¡FIN DEL DESCANSO!", "FIM DA PAUSA!"],
        "end.focusSub": ["NICE WORK. TIME FOR A {len} {break}.", "¡BIEN HECHO! AHORA: {break} DE {len}.", "BOM TRABALHO! AGORA: {break} DE {len}."],
        "end.breakSub": ["{name} IS BACK AT THE DESK. READY?", "{name} VOLVIÓ AL ESCRITORIO. ¿SEGUIMOS?", "{name} VOLTOU PARA A MESA. VAMOS?"],
        "end.later": ["LATER", "DESPUÉS", "DEPOIS"],
        "end.ok": ["OK", "OK", "OK"],
        "end.startBreak": ["START BREAK", "DESCANSAR", "DESCANSAR"],
        "end.startFocus": ["START FOCUS", "A TRABAJAR", "FOCAR"],

        // Notifications
        "n.pomodoro": ["Pomodoro done!", "¡Pomodoro terminado!", "Pomodoro concluído!"],
        "n.cycle": ["Cycle complete!", "¡Ciclo completo!", "Ciclo completo!"],
        "n.pomodoroBody": ["Nice work. Time for a {break}. {name} needs a nap.",
                           "¡Bien hecho! Ahora toca {break}. {name} necesita una siesta.",
                           "Bom trabalho! Agora é hora da {break}. {name} precisa de uma soneca."],
        "n.breakOver": ["Break's over", "Terminó el descanso", "Fim da pausa"],
        "n.breakOverBody": ["{name} is back at the desk. Ready for another round?",
                            "{name} volvió al escritorio. ¿Otra ronda?",
                            "{name} voltou para a mesa. Mais uma rodada?"],
        "n.goal": ["Daily goal reached!", "¡Meta del día cumplida!", "Meta do dia cumprida!"],
        "n.goalBody": ["{name} is throwing a party. Keep going or call it a day.",
                       "{name} está de fiesta. Seguí o dalo por terminado.",
                       "{name} está dando uma festa. Continue ou encerre o dia."],
        "n.pal": ["New pal unlocked!", "¡Nuevo amigo desbloqueado!", "Novo amigo desbloqueado!"],
        "n.palBody": ["{name} the {species} wants to study with you. Pick them in PALS.",
                      "{name} ({species}) quiere estudiar con vos. Elegilo en AMIGOS.",
                      "{name} ({species}) quer estudar com você. Escolha em AMIGOS."],
        "n.drama": ["Oh no... {name}!", "¡Oh no... {name}!", "Ah não... {name}!"],
        "n.dramaBody": ["You missed today's goal... Tap to check on {name}.",
                        "No cumpliste la meta de hoy... Tocá para ver cómo está {name}.",
                        "Você não cumpriu a meta de hoje... Toque para ver como {name} está."],
        "n.ongoingFocus": ["Focus · {name} is hard at work", "Enfoque · {name} está trabajando", "Foco · {name} está trabalhando"],
        "n.ongoingBreak": ["{break} · {name} is napping", "{break} · {name} duerme la siesta", "{break} · {name} está cochilando"],

        // The Android home-screen widget
        "w.done": ["DONE!", "¡LISTO!", "PRONTO!"],
        "w.paused": ["PAUSED", "EN PAUSA", "EM PAUSA"],
        "w.break": ["BREAK", "DESCANSO", "PAUSA"],

        // The Windows tray menu
        "tray.open": ["Open Pomo Oppo", "Abrir Pomo Oppo", "Abrir Pomo Oppo"],
        "tray.start": ["Start", "Empezar", "Iniciar"],
        "tray.pause": ["Pause", "Pausar", "Pausar"],
        "tray.resume": ["Resume", "Continuar", "Continuar"],
        "tray.quit": ["Quit", "Salir", "Sair"],
    ]

    /// The language names, written the way their speakers write them.
    static let names: [Lang: String] = [.en: "ENGLISH", .es: "ESPAÑOL", .pt: "PORTUGUÊS"]
}

/// A text in the current language, with its `{placeholders}` filled in.
func tr(_ key: String, _ vars: [String: Any] = [:], lang: Lang = L10n.lang) -> String {
    guard let row = L10n.table[key] else { return key }
    var s = row[Lang.allCases.firstIndex(of: lang)!]
    for (k, v) in vars { s = s.replacingOccurrences(of: "{\(k)}", with: "\(v)") }
    return s
}
