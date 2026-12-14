// Background helper: when a PoE2 item is copied (Ctrl+C in game, also on Mac), runs price.py and shows the result.
// It watches the clipboard instead of sending the copy keys itself: the game ignores synthetic key presses.
import AppKit
import ServiceManagement

let repo = Bundle.main.bundleURL.deletingLastPathComponent()
let script = repo.appendingPathComponent("price.py").path

// unified log hides this app's NSLog lines, so keep our own
func log(_ line: String) {
    let url = repo.appendingPathComponent(".cache/app.log")
    let entry = "\(Date()) \(line)\n".data(using: .utf8)!
    if let h = try? FileHandle(forWritingTo: url) { h.seekToEndOfFile(); h.write(entry); h.closeFile() }
    else { try? entry.write(to: url) }
}

// Window and menu text. To add a language, copy the "en" block and add its name to `languages`.
// Missing keys fall back to English.
let languages: [(code: String, name: String)] = [
    ("en", "English"), ("pt", "Português"), ("es", "Español"), ("fr", "Français"),
    ("de", "Deutsch"), ("ru", "Русский"), ("ko", "한국어"), ("zh", "简体中文"),
]
let strings: [String: [String: String]] = [
    "en": [
        "close": "Close",
        "searching": "Looking up prices…", "median": "median of the %ld cheapest listings",
        "none": "No listings for sale.", "partial": "No exact match: items with %ld of %ld mods",
        "footer": "%ld listings · %@", "title": "PoE2 Mac Price Check: Ctrl+C on an item",
        "pause": "Pause", "resume": "Resume", "login": "Open at login", "quit": "Quit",
        "language": "Language", "auto": "Automatic (system)",
        "run_failed": "Couldn't run price.py: %@",
        "rate_limit": "Trade API rate limit: wait %@ s.", "api_error": "Trade API error (%@).",
        "network": "Can't reach pathofexile.com. Check your internet connection.",
        "not_an_item": "The clipboard has no PoE2 item. Hover an item and press Ctrl+C.",
    ],
    "pt": [
        "close": "Fechar",
        "searching": "A procurar preços…", "median": "mediana dos %ld anúncios mais baratos",
        "none": "Sem anúncios à venda.", "partial": "Ninguém vende um igual: itens com %ld de %ld mods",
        "footer": "%ld anúncios · %@", "title": "PoE2 Mac Price Check: Ctrl+C num item",
        "pause": "Pausar", "resume": "Retomar", "login": "Abrir ao iniciar sessão", "quit": "Sair",
        "language": "Idioma", "auto": "Automático (sistema)",
        "run_failed": "Não foi possível correr o price.py: %@",
        "rate_limit": "Limite de pedidos da API de trade: espera %@ s.", "api_error": "Erro da API de trade (%@).",
        "network": "Sem ligação ao pathofexile.com. Verifica a ligação à internet.",
        "not_an_item": "O clipboard não tem um item do PoE2. Passa o rato por cima do item e carrega Ctrl+C.",
    ],
    "es": [
        "close": "Cerrar",
        "searching": "Buscando precios…", "median": "mediana de los %ld anuncios más baratos",
        "none": "No hay anuncios a la venta.", "partial": "Nadie vende uno igual: objetos con %ld de %ld mods",
        "footer": "%ld anuncios · %@", "title": "PoE2 Mac Price Check: Ctrl+C sobre un objeto",
        "pause": "Pausar", "resume": "Reanudar", "login": "Abrir al iniciar sesión", "quit": "Salir",
        "language": "Idioma", "auto": "Automático (sistema)",
        "run_failed": "No se pudo ejecutar price.py: %@",
        "rate_limit": "Límite de peticiones de la API de comercio: espera %@ s.",
        "api_error": "Error de la API de comercio (%@).",
        "network": "No se puede conectar con pathofexile.com. Revisa tu conexión a internet.",
        "not_an_item": "El portapapeles no contiene un objeto de PoE2. Pasa el ratón sobre un objeto y pulsa Ctrl+C.",
    ],
    "fr": [
        "close": "Fermer",
        "searching": "Recherche des prix…", "median": "médiane des %ld annonces les moins chères",
        "none": "Aucune annonce en vente.", "partial": "Aucun objet identique : objets avec %ld mods sur %ld",
        "footer": "%ld annonces · %@", "title": "PoE2 Mac Price Check : Ctrl+C sur un objet",
        "pause": "Pause", "resume": "Reprendre", "login": "Ouvrir à la connexion", "quit": "Quitter",
        "language": "Langue", "auto": "Automatique (système)",
        "run_failed": "Impossible de lancer price.py : %@",
        "rate_limit": "Limite de requêtes de l'API d'échange : attendez %@ s.",
        "api_error": "Erreur de l'API d'échange (%@).",
        "network": "Impossible de joindre pathofexile.com. Vérifiez votre connexion internet.",
        "not_an_item": "Le presse-papiers ne contient pas d'objet PoE2. Survolez un objet et appuyez sur Ctrl+C.",
    ],
    "de": [
        "close": "Schließen",
        "searching": "Suche Preise…", "median": "Median der %ld günstigsten Angebote",
        "none": "Keine Angebote.", "partial": "Kein identisches Angebot: Gegenstände mit %ld von %ld Mods",
        "footer": "%ld Angebote · %@", "title": "PoE2 Mac Price Check: Ctrl+C auf einem Gegenstand",
        "pause": "Pausieren", "resume": "Fortsetzen", "login": "Beim Anmelden öffnen", "quit": "Beenden",
        "language": "Sprache", "auto": "Automatisch (System)",
        "run_failed": "price.py konnte nicht gestartet werden: %@",
        "rate_limit": "Anfragelimit der Handels-API: warte %@ s.", "api_error": "Fehler der Handels-API (%@).",
        "network": "pathofexile.com nicht erreichbar. Prüfe deine Internetverbindung.",
        "not_an_item": "Die Zwischenablage enthält keinen PoE2-Gegenstand. Fahre über einen Gegenstand und drücke Ctrl+C.",
    ],
    "ru": [
        "close": "Закрыть",
        "searching": "Поиск цен…", "median": "медиана %ld самых дешёвых лотов",
        "none": "Нет лотов на продажу.", "partial": "Точных совпадений нет: предметы с %ld из %ld модов",
        "footer": "Лотов: %ld · %@", "title": "PoE2 Mac Price Check: Ctrl+C на предмете",
        "pause": "Пауза", "resume": "Продолжить", "login": "Открывать при входе в систему", "quit": "Выйти",
        "language": "Язык", "auto": "Автоматически (системный)",
        "run_failed": "Не удалось запустить price.py: %@",
        "rate_limit": "Лимит запросов к API торговли: подождите %@ с.", "api_error": "Ошибка API торговли (%@).",
        "network": "Нет связи с pathofexile.com. Проверьте подключение к интернету.",
        "not_an_item": "В буфере обмена нет предмета PoE2. Наведите курсор на предмет и нажмите Ctrl+C.",
    ],
    "ko": [
        "close": "닫기",
        "searching": "가격 검색 중…", "median": "가장 싼 매물 %ld개의 중앙값",
        "none": "판매 중인 매물이 없습니다.", "partial": "똑같은 매물 없음: 모드 %2$ld개 중 %1$ld개 일치",
        "footer": "매물 %ld개 · %@", "title": "PoE2 Mac Price Check: 아이템 위에서 Ctrl+C",
        "pause": "일시정지", "resume": "재개", "login": "로그인 시 열기", "quit": "종료",
        "language": "언어", "auto": "자동 (시스템)",
        "run_failed": "price.py를 실행할 수 없습니다: %@",
        "rate_limit": "거래 API 요청 한도 초과: %@초 기다리세요.", "api_error": "거래 API 오류 (%@).",
        "network": "pathofexile.com에 연결할 수 없습니다. 인터넷 연결을 확인하세요.",
        "not_an_item": "클립보드에 PoE2 아이템이 없습니다. 아이템 위에 마우스를 올리고 Ctrl+C를 누르세요.",
    ],
    "zh": [
        "close": "关闭",
        "searching": "正在查询价格…", "median": "最便宜的 %ld 个挂单的中位数",
        "none": "没有在售挂单。", "partial": "没有完全相同的：匹配 %2$ld 个词缀中的 %1$ld 个",
        "footer": "%ld 个挂单 · %@", "title": "PoE2 Mac Price Check：在物品上按 Ctrl+C",
        "pause": "暂停", "resume": "继续", "login": "登录时打开", "quit": "退出",
        "language": "语言", "auto": "自动（系统）",
        "run_failed": "无法运行 price.py：%@",
        "rate_limit": "交易 API 请求过多：请等待 %@ 秒。", "api_error": "交易 API 错误（%@）。",
        "network": "无法连接 pathofexile.com。请检查网络连接。",
        "not_an_item": "剪贴板中没有 PoE2 物品。将鼠标悬停在物品上并按 Ctrl+C。",
    ],
]

// "" = follow the Mac's language; otherwise the code picked in the menu
var chosenLanguage: String {
    get { UserDefaults.standard.string(forKey: "language") ?? "" }
    set { UserDefaults.standard.set(newValue, forKey: "language") }
}
var language: String {
    if !chosenLanguage.isEmpty { return chosenLanguage }
    let system = Locale.preferredLanguages.first ?? "en"
    return languages.first { system.hasPrefix($0.code) }?.code ?? "en"
}
func t(_ key: String, _ args: CVarArg...) -> String {
    String(format: strings[language]?[key] ?? strings["en"]![key]!, arguments: args)
}

// price.py --json output on error
struct Failure: Decodable { let error: String; let message: String; let wait: String?; let code: String? }

// price.py --json output
struct Result: Decodable {
    struct Item: Decodable { let name: String?; let type: String; let rarity: String? }
    struct Mod: Decodable { let text: String; let min: Double? }
    struct Price: Decodable, Equatable { let amount: Double; let currency: String }
    struct Currency: Decodable { let name: String; let icon: String? }
    let item: Item, league: String, mods: [Mod], matched: Int, total: Int
    let prices: [Price], median: Price?, currencies: [String: Currency]
}

func rgb(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat(hex >> 16 & 0xff) / 255, green: CGFloat(hex >> 8 & 0xff) / 255,
            blue: CGFloat(hex & 0xff) / 255, alpha: alpha)
}
let rarityColor: [String: NSColor] = ["Normal": rgb(0xc8c8c8), "Magic": rgb(0x8888ff), "Rare": rgb(0xffff77),
                                      "Unique": rgb(0xaf6025), "Currency": rgb(0xaa9e82), "Gem": rgb(0x1ba29b)]
let dim = rgb(0x8a8174), body = rgb(0xd8d0c0), width: CGFloat = 340

func label(_ s: String, _ size: CGFloat, _ color: NSColor, bold: Bool = false) -> NSTextField {
    let l = NSTextField(wrappingLabelWithString: s)
    l.font = .systemFont(ofSize: size, weight: bold ? .semibold : .regular)
    l.textColor = color
    l.preferredMaxLayoutWidth = width
    l.isSelectable = false  // a selectable label keeps the click, so click-to-close missed it
    return l
}

// takes the click even though the game, not this app, is in front
final class CloseButton: NSButton {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

func amount(_ x: Double) -> String { String(format: "%g", x) }

func priceRow(_ text: String, icon: String?, size: CGFloat, font: CGFloat, color: NSColor = body) -> NSStackView {
    var views: [NSView] = []
    if let icon = icon, let image = NSImage(contentsOfFile: icon) {
        let v = NSImageView(image: image)
        v.imageScaling = .scaleProportionallyUpOrDown
        v.widthAnchor.constraint(equalToConstant: size).isActive = true
        v.heightAnchor.constraint(equalToConstant: size).isActive = true
        views.append(v)
    }
    views.append(label(text, font, color, bold: font > 13))
    let row = NSStackView(views: views)
    row.spacing = 6
    return row
}

func resultView(_ r: Result) -> NSView {
    var rows: [NSView] = []
    let title = label(r.item.name ?? r.item.type, 15, rarityColor[r.item.rarity ?? ""] ?? body, bold: true)
    title.preferredMaxLayoutWidth = width - 24  // room for the close button
    rows.append(title)
    if r.item.name != nil { rows.append(label(r.item.type, 12, dim)) }
    rows.append(separator())

    if let m = r.median, let cur = r.currencies[m.currency] {
        rows.append(priceRow("\(amount(m.amount)) \(cur.name)", icon: cur.icon, size: 34, font: 20, color: rgb(0xf2e6c9)))
        rows.append(label(t("median", r.prices.count), 11, dim))
        // equal prices side by side read as noise: show "1 ×8" once
        var groups: [(Result.Price, Int)] = []
        for p in r.prices {
            if let last = groups.last, last.0 == p { groups[groups.count - 1].1 += 1 } else { groups.append((p, 1)) }
        }
        let chips = groups.map { p, n in
            priceRow(amount(p.amount) + (n > 1 ? " ×\(n)" : ""), icon: r.currencies[p.currency]?.icon, size: 18, font: 12)
        }
        for start in stride(from: 0, to: chips.count, by: 4) {
            let line = NSStackView(views: Array(chips[start..<min(start + 4, chips.count)]))
            line.spacing = 14
            rows.append(line)
        }
    } else {
        rows.append(label(t("none"), 14, body, bold: true))
    }

    if !r.mods.isEmpty {
        rows.append(separator())
        if r.matched < r.mods.count {
            rows.append(label(t("partial", r.matched, r.mods.count), 11, rgb(0xd9a441)))
        }
        for m in r.mods {
            rows.append(label((m.min.map { "≥ \(amount($0))  " } ?? "") + m.text, 11, dim))
        }
    }
    rows.append(label(t("footer", r.total, r.league), 10, rgb(0x6b6357)))
    let stack = NSStackView(views: rows)
    stack.orientation = .vertical
    stack.alignment = .leading
    stack.spacing = 6
    return stack
}

// price.py's error in the chosen language; anything else (a crash trace) as printed
func message(for output: String) -> String {
    guard let f = try? JSONDecoder().decode(Failure.self, from: Data(output.utf8)) else { return output }
    switch f.error {
    case "rate_limit": return t("rate_limit", f.wait ?? "?")
    case "api_error": return t("api_error", f.code ?? "?") + "\n" + f.message
    case "network", "not_an_item": return t(f.error)
    default: return f.message
    }
}

func separator() -> NSView {
    let line = NSBox()
    line.boxType = .custom
    line.fillColor = rgb(0x3d3224)
    line.borderWidth = 0
    line.heightAnchor.constraint(equalToConstant: 1).isActive = true
    line.widthAnchor.constraint(equalToConstant: width).isActive = true
    return line
}

final class App: NSObject, NSApplicationDelegate {
    let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: width + 28, height: 100),
                        styleMask: [.nonactivatingPanel, .borderless], backing: .buffered, defer: false)
    let box = NSView()
    var hideTimer: Timer?
    var lastChange = NSPasteboard.general.changeCount

    func applicationDidFinishLaunching(_ note: Notification) {
        panel.level = .screenSaver  // above a full-screen game
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        box.wantsLayer = true
        box.layer!.backgroundColor = rgb(0x0f0e0c, 0.96).cgColor
        box.layer!.cornerRadius = 10
        box.layer!.borderWidth = 1
        box.layer!.borderColor = rgb(0x5a4a30).cgColor
        box.addGestureRecognizer(NSClickGestureRecognizer(target: self, action: #selector(hide)))
        panel.contentView = box
        // macOS has no clipboard-changed event, so poll the change counter (cheap)
        Timer.scheduledTimer(withTimeInterval: 0.3, repeats: true) { [weak self] _ in self?.poll() }
        setUpMenuBar()
        log("start: watching clipboard")
    }

    // menu bar icon: pause, start at login, quit
    let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    let titleItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    let pauseItem = NSMenuItem(title: "", action: #selector(togglePause), keyEquivalent: "")
    let loginItem = NSMenuItem(title: "", action: #selector(toggleLogin), keyEquivalent: "")
    let languageItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    let quitItem = NSMenuItem(title: "", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    var paused = false

    func setUpMenuBar() {
        let menu = NSMenu()
        titleItem.isEnabled = false
        pauseItem.target = self
        loginItem.target = self
        quitItem.target = NSApp
        let languageMenu = NSMenu()
        for (code, name) in [("", "")] + languages {  // "" is the "Automatic" entry, titled in refreshMenu
            let item = NSMenuItem(title: name, action: #selector(pickLanguage(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = code
            languageMenu.addItem(item)
        }
        languageItem.submenu = languageMenu
        for item in [titleItem, .separator(), pauseItem, loginItem, languageItem, .separator(), quitItem] {
            menu.addItem(item)
        }
        statusItem.menu = menu
        refreshMenu()
    }

    func refreshMenu() {
        let symbol = paused ? "pause.circle" : "dollarsign.circle"
        statusItem.button?.image = NSImage(systemSymbolName: symbol, accessibilityDescription: "PoE2 Mac Price Check")
        titleItem.title = t("title")
        pauseItem.title = paused ? t("resume") : t("pause")
        loginItem.title = t("login")
        loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
        languageItem.title = t("language")
        quitItem.title = t("quit")
        for item in languageItem.submenu!.items {
            let code = item.representedObject as! String
            if code.isEmpty { item.title = t("auto") }
            item.state = code == chosenLanguage ? .on : .off
        }
    }

    @objc func pickLanguage(_ sender: NSMenuItem) {
        chosenLanguage = sender.representedObject as! String
        refreshMenu()
    }

    @objc func togglePause() {
        paused.toggle()
        if paused { hide() }
        refreshMenu()
    }

    @objc func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled { try SMAppService.mainApp.unregister() }
            else { try SMAppService.mainApp.register() }
        } catch {
            log("login item: \(error)")
        }
        refreshMenu()
    }

    @objc func hide() { panel.orderOut(nil) }

    func poll() {
        let pasteboard = NSPasteboard.general
        guard pasteboard.changeCount != lastChange else { return }
        lastChange = pasteboard.changeCount
        guard !paused else { return }
        guard let text = pasteboard.string(forType: .string), text.hasPrefix("Item Class:") else { return }
        log("check: item copied, front=\(NSWorkspace.shared.frontmostApplication?.localizedName ?? "?")")
        show(label(t("searching"), 13, body))
        DispatchQueue.global().async {
            let output = self.runScript(text)
            DispatchQueue.main.async {
                if let r = try? JSONDecoder().decode(Result.self, from: Data(output.utf8)) {
                    self.show(resultView(r))
                } else {
                    self.show(label(message(for: output), 12, rgb(0xd9a441)))
                }
            }
        }
    }

    func runScript(_ text: String) -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/python3")
        process.arguments = [script, "-", "--json"]
        let input = Pipe(), output = Pipe()
        process.standardInput = input
        process.standardOutput = output
        process.standardError = output
        do { try process.run() } catch { return t("run_failed", "\(error)") }
        input.fileHandleForWriting.write(text.data(using: .utf8)!)
        input.fileHandleForWriting.closeFile()
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func show(_ content: NSView) {
        box.subviews.forEach { $0.removeFromSuperview() }
        content.translatesAutoresizingMaskIntoConstraints = false
        box.addSubview(content)
        NSLayoutConstraint.activate([
            content.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 14),
            content.topAnchor.constraint(equalTo: box.topAnchor, constant: 12),
            content.widthAnchor.constraint(equalToConstant: width),
        ])
        let close = CloseButton(image: NSImage(systemSymbolName: "xmark.circle.fill", accessibilityDescription: t("close"))!,
                                target: self, action: #selector(hide))
        close.isBordered = false
        close.contentTintColor = dim
        close.toolTip = t("close")
        close.translatesAutoresizingMaskIntoConstraints = false
        box.addSubview(close)
        NSLayoutConstraint.activate([
            close.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -8),
            close.topAnchor.constraint(equalTo: box.topAnchor, constant: 8),
            close.widthAnchor.constraint(equalToConstant: 18),
            close.heightAnchor.constraint(equalToConstant: 18),
        ])
        let size = NSSize(width: width + 28, height: content.fittingSize.height + 24)
        panel.setContentSize(size)
        panel.setFrameOrigin(origin(for: size))
        panel.orderFrontRegardless()
        hideTimer?.invalidate()
        hideTimer = Timer.scheduledTimer(withTimeInterval: 20, repeats: false) { [weak self] _ in self?.hide() }
    }

    // beside the cursor, flipped to the other side when it would leave the screen
    func origin(for size: NSSize) -> NSPoint {
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main!
        let area = screen.visibleFrame
        var x = mouse.x + 20
        if x + size.width > area.maxX { x = mouse.x - 20 - size.width }
        var y = mouse.y - 20 - size.height
        if y < area.minY { y = mouse.y + 20 }
        x = min(max(x, area.minX), area.maxX - size.width)
        y = min(max(y, area.minY), area.maxY - size.height)
        return NSPoint(x: x, y: y)
    }
}

let app = NSApplication.shared
let delegate = App()
app.delegate = delegate
app.setActivationPolicy(.accessory)  // no Dock icon
app.run()
