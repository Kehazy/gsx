import UIKit

/// Cerveau local de GESALT S : comprend des commandes en français
/// et agit réellement sur l'app. Aucune IA en ligne, aucune donnée envoyée.
extension IslandController {
    func handleAssistantCommand(_ raw: String) -> String {
        let text = AssistantParsing.normalize(raw)
        func has(_ words: String...) -> Bool { words.contains { text.contains($0) } }

        if text.isEmpty { return "Je n'ai rien entendu." }

        // Minuteur
        if has("minuteur", "timer", "rebours") {
            if has("arrete", "annule", "stop", "supprime", "enleve") {
                guard timer.isActive else { return "Aucun minuteur en cours." }
                timer.cancel()
                return "Minuteur annulé."
            }
            if has("pause") {
                guard timer.isRunning else { return "Aucun minuteur en cours." }
                timer.pause()
                return "Minuteur en pause."
            }
            if has("reprend", "relance", "continue") {
                timer.resume()
                return "Minuteur relancé."
            }
            let duration = AssistantParsing.duration(in: text) ?? 300
            startTimer(seconds: duration)
            return "C'est parti pour \(AssistantParsing.spoken(duration))."
        }

        // Chronomètre
        if has("chrono") {
            if has("remet", "reinitialise", "zero", "reset", "efface") {
                stopwatch.reset()
                return "Chronomètre remis à zéro."
            }
            if has("arrete", "pause", "stop") {
                stopwatch.pause()
                return "Chronomètre arrêté à \(AssistantParsing.spoken(stopwatch.elapsed()))."
            }
            stopwatch.start()
            focus(.stopwatch)
            return "Chronomètre lancé."
        }

        // Lecteur de démonstration
        if has("musique", "morceau", "chanson", "lecteur") {
            if has("suivant", "suivante", "passe") {
                music.next()
                return "Morceau suivant : \(music.track.title)."
            }
            if has("arrete", "pause", "stop", "coupe") {
                music.pause()
                return "Musique en pause."
            }
            music.play()
            focus(.music)
            return "Je lance le lecteur de démonstration. Il ne joue pas de son."
        }

        // Île permanente
        if has("ile permanente", "reste affiche", "toujours affiche", "mode permanent", "reste dans l ile") {
            if has("desactive", "enleve", "arrete", "coupe", "masque", "cache") {
                setPresence(false)
                return "Île permanente désactivée."
            }
            setPresence(true)
            return "Île permanente activée. Je reste dans la Dynamic Island."
        }

        // Heure et date
        if has("quelle heure", "l heure", "heure est") {
            let parts = Calendar.current.dateComponents([.hour, .minute], from: Date())
            let minutes = parts.minute ?? 0
            return "Il est \(parts.hour ?? 0) h \(minutes < 10 ? "0" : "")\(minutes)."
        }
        if has("date", "quel jour", "on est le", "on est quel") {
            let date = Date().formatted(.dateTime.weekday(.wide).day().month(.wide).locale(Locale(identifier: "fr_FR")))
            return "Nous sommes le \(date)."
        }

        // Batterie (valeur réelle de l'iPhone)
        if has("batterie") {
            let device = UIDevice.current
            device.isBatteryMonitoringEnabled = true
            let level = device.batteryLevel
            guard level >= 0 else { return "Je ne peux pas lire la batterie sur cet appareil." }
            let charging = device.batteryState == .charging || device.batteryState == .full
            return "Ta batterie est à \(Int((level * 100).rounded())) %\(charging ? ", en charge" : "")."
        }

        // Conversation
        if has("bonjour", "salut", "hello", "coucou", "hey") {
            return "Salut ! Je suis GESALT S. Dis-moi par exemple : lance un minuteur de 5 minutes."
        }
        if has("qui es tu", "tu es qui", "t es qui", "ton nom", "tu t appelles") {
            return "Je suis GESALT S, l'assistant de ton iPhone."
        }
        if has("que sais tu", "tu sais faire", "aide", "tu peux faire") {
            return "Je gère les minuteurs, le chronomètre, la musique de démo, l'heure, la date, la batterie et l'île permanente."
        }
        if has("merci") {
            return "Avec plaisir."
        }

        return "Je ne sais pas encore répondre à ça. Essaie : minuteur, chrono, musique, heure, date ou batterie."
    }
}

enum AssistantParsing {
    /// Minuscules, sans accents ni ponctuation.
    static func normalize(_ text: String) -> String {
        let folded = text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "fr_FR"))
            .lowercased()
        let cleaned = folded.map { $0.isLetter || $0.isNumber ? $0 : " " }
        return String(cleaned).split(separator: " ").joined(separator: " ")
    }

    private static let numberWords: [String: Double] = [
        "un": 1, "une": 1, "deux": 2, "trois": 3, "quatre": 4, "cinq": 5, "six": 6,
        "sept": 7, "huit": 8, "neuf": 9, "dix": 10, "onze": 11, "douze": 12,
        "quinze": 15, "vingt": 20, "trente": 30, "quarante": 40, "cinquante": 50, "soixante": 60
    ]

    /// « 1 minute 30 », « cinq minutes », « 2 heures »… → secondes.
    static func duration(in text: String) -> TimeInterval? {
        var total: TimeInterval = 0
        var pending: Double?
        var pendingIsArticle = false
        for token in text.split(separator: " ").map(String.init) {
            if let value = Double(token) {
                pending = value
                pendingIsArticle = false
            } else if let value = numberWords[token] {
                pending = value
                pendingIsArticle = (token == "un" || token == "une")
            } else if token.hasPrefix("heure") {
                total += (pending ?? 1) * 3600
                pending = nil
            } else if (token.hasPrefix("minute") && !token.hasPrefix("minuteur")) || token == "min" || token == "mn" {
                total += (pending ?? 1) * 60
                pending = nil
            } else if token.hasPrefix("seconde") || token == "sec" {
                total += pending ?? 1
                pending = nil
            }
        }
        if total == 0, let value = pending, !pendingIsArticle {
            total = value * 60
        } else if let value = pending, total >= 60, value < 60 {
            // « 1 minute 30 » → 30 secondes en plus
            total += value
        }
        return total > 0 ? total : nil
    }

    /// 330 → « 5 minutes 30 secondes ».
    static func spoken(_ interval: TimeInterval) -> String {
        let seconds = Int(interval.rounded())
        let h = seconds / 3600
        let m = (seconds % 3600) / 60
        let s = seconds % 60
        var parts: [String] = []
        if h > 0 { parts.append("\(h) heure\(h > 1 ? "s" : "")") }
        if m > 0 { parts.append("\(m) minute\(m > 1 ? "s" : "")") }
        if s > 0 || parts.isEmpty { parts.append("\(s) seconde\(s > 1 ? "s" : "")") }
        return parts.joined(separator: " ")
    }
}
