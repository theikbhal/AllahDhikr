import SwiftUI
import AppKit
import Charts

let dayFmt: DateFormatter = { let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; return f }()
func key(_ d: Date = Date()) -> String { dayFmt.string(from: d) }
func hm(_ s: Int) -> String { "\(s / 3600)h \(String(format: "%02d", s % 3600 / 60))m" }

struct Burst: Identifiable { let id = UUID(); let x: CGFloat; let s: String }

struct Style: Codable {
  var text = "Day {n} 🌙"
  var size = 64.0
  var font = "Helvetica Neue"
  var bold = true
  var r = 0.95, g = 0.80, b = 0.35, a = 1.0
  var x = 0.5, y = 0.12
  var effect = "Glow"
  var autoColor = true
  var preset = "Instagram Reel · 9:16"
  var showArabic = true, showCount = true, showRing = true, showAvatar = true
}

final class Model: ObservableObject {
  @Published var days: [String: Int] = [:]
  @Published var secs: [String: Int] = [:]
  @Published var earned: Set<String> = []
  @Published var notes = "" { didSet { UserDefaults.standard.set(notes, forKey: "notes") } }
  @Published var mode = "Click"          // Click or Lazy
  @Published var auto = false            // counts by itself
  @Published var reverse = false         // shows 1000 -> 0
  @Published var autoRate = 1            // auto counts per second
  @Published var revLeft = 1000 { didSet { UserDefaults.standard.set(revLeft, forKey: "revLeft") } }
  @Published var revRounds = 0 { didSet { UserDefaults.standard.set(revRounds, forKey: "revRounds") } }
  var revDay = ""
  @Published var posts: [String: PostRec] = [:] {
    didSet { if let d = try? JSONEncoder().encode(posts) { UserDefaults.standard.set(d, forKey: "posts") } }
  }
  @Published var caption = "Day {n} 🌙 Allah ×{count} today · {streak}-day streak\n#Allah #dhikr" {
    didSet { UserDefaults.standard.set(caption, forKey: "caption") }
  }
  @Published var status = ""
  @Published var power = false           // x10 per count
  @Published var themeName = "Blue" { didSet { UserDefaults.standard.set(themeName, forKey: "theme") } }
  @Published var pattern = "Star" { didSet { UserDefaults.standard.set(pattern, forKey: "pattern") } }
  @Published var bursts: [Burst] = []
  @Published var pulse = false
  @Published var newBadge: String? = nil
  @Published var clean = false
  @Published var style = Style() {
    didSet { if let d = try? JSONEncoder().encode(style) { UserDefaults.standard.set(d, forKey: "style") } }
  }
  @Published var startDate = Date() {
    didSet { UserDefaults.standard.set(startDate.timeIntervalSince1970, forKey: "start") }
  }
  let goal = 1000
  var last = NSEvent.mouseLocation, acc: CGFloat = 0, ticks = 0

  init() {
    let d = UserDefaults.standard
    days = d.object(forKey: "days") as? [String: Int] ?? [:]
    secs = d.object(forKey: "secs") as? [String: Int] ?? [:]
    notes = d.string(forKey: "notes") ?? ""
    earned = Set(d.stringArray(forKey: "earned") ?? [])
    themeName = d.string(forKey: "theme") ?? "Blue"
    pattern = d.string(forKey: "pattern") ?? "Star"
    revLeft = d.object(forKey: "revLeft") as? Int ?? 1000
    revRounds = d.integer(forKey: "revRounds")
    revDay = d.string(forKey: "revDay") ?? key()
    rollRev()
    if let pd = d.data(forKey: "posts"), let pr = try? JSONDecoder().decode([String: PostRec].self, from: pd) { posts = pr }
    if let c = d.string(forKey: "caption") { caption = c }
    if let data = d.data(forKey: "style"), let s = try? JSONDecoder().decode(Style.self, from: data) { style = s }
    let t = d.double(forKey: "start")
    if t > 0 { startDate = Date(timeIntervalSince1970: t) } else { d.set(startDate.timeIntervalSince1970, forKey: "start") }
    Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.tick() }
    NSEvent.addLocalMonitorForEvents(matching: .mouseMoved) { [weak self] e in self?.moved(); return e }
    NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved) { [weak self] _ in self?.moved() }
  }

  var dayNumber: Int {
    let c = Calendar.current
    let n = c.dateComponents([.day], from: c.startOfDay(for: startDate), to: c.startOfDay(for: Date())).day ?? 0
    return max(n, 0) + 1
  }
  var theme: Theme { themeFor(themeName) }
  var showPattern: Bool { !theme.flat && pattern != "None" }
  var customColor: Color { Color(.sRGB, red: style.r, green: style.g, blue: style.b, opacity: style.a) }
  var color: Color { style.autoColor ? theme.accent : customColor }
  var ratio: CGFloat { presets.first { $0.0 == style.preset }?.1 ?? 9.0 / 16 }

  var today: Int { days[key()] ?? 0 }
  var remaining: Int { max(goal - today, 0) }
  var shown: Int { reverse ? revLeft : today }
  var progress: Double { reverse ? Double(goal - revLeft) / Double(goal) : min(Double(today) / Double(goal), 1.0) }
  var total: Int { days.values.reduce(0, +) }
  var level: Int { Int(sqrt(Double(total) / 300)) + 1 }
  var idx: Int { min(level - 1, 7) }
  let names = ["Seeker", "Rememberer", "Devoted", "Steadfast", "Illuminated", "Beloved", "Radiant", "Sage"]
  let avatars = ["🌙", "⭐", "📿", "🕌", "🕋", "🌹", "✨", "👑"]
  var avatar: String { avatars[idx] }
  var levelName: String { names[idx] }
  var nextLevelAt: Int { Int(pow(Double(level), 2) * 300) }

  func sum(_ pre: String) -> Int { days.filter { $0.key.hasPrefix(pre) }.values.reduce(0, +) }
  var week: Int { (0..<7).map { days[key(Calendar.current.date(byAdding: .day, value: -$0, to: Date())!)] ?? 0 }.reduce(0, +) }
  var month: Int { sum(String(key().prefix(7))) }
  var year: Int { sum(String(key().prefix(4))) }
  var streak: Int {
    var n = 0; var d = Date()
    if today < goal { d = Calendar.current.date(byAdding: .day, value: -1, to: d)! }
    while (days[key(d)] ?? 0) >= goal { n += 1; d = Calendar.current.date(byAdding: .day, value: -1, to: d)! }
    return n
  }
  func best(_ f: (Date) -> String) -> Int {
    var g = [String: Int]()
    for (k, v) in days { if let d = dayFmt.date(from: k) { g[f(d), default: 0] += v } }
    return g.values.max() ?? 0
  }
  var checks: [(String, String, Bool)] {
    let wk: (Date) -> String = { let c = Calendar.current.dateComponents([.yearForWeekOfYear, .weekOfYear], from: $0); return "\(c.yearForWeekOfYear ?? 0)-\(c.weekOfYear ?? 0)" }
    let mo: (Date) -> String = { String(key($0).prefix(7)) }
    let yr: (Date) -> String = { String(key($0).prefix(4)) }
    return [
      ("🌱", "First Allah", total > 0),
      ("🎯", "Daily 1000", days.values.contains { $0 >= 1000 }),
      ("🔥", "7-Day Streak", streak >= 7),
      ("🌕", "30-Day Streak", streak >= 30),
      ("📿", "10K Lifetime", total >= 10_000),
      ("🕋", "100K Lifetime", total >= 100_000),
      ("🏅", "12K in a Week", best(wk) >= 12_000),
      ("🏆", "12K in a Month", best(mo) >= 12_000),
      ("👑", "12K in a Year", best(yr) >= 12_000),
    ]
  }

  // New day -> fresh 1000 countdown
  func rollRev() {
    let k = key()
    if revDay != k { revDay = k; revLeft = goal; revRounds = 0; UserDefaults.standard.set(k, forKey: "revDay") }
  }
  // Reverse = its own 1000 -> 0 countdown. It works with Click, Lazy, Auto and x10,
  // and every count is ALSO added to today's total (so reaching 1000 earlier does not matter).
  func countDown(_ n: Int) {
    rollRev()
    if revLeft == 0 { revLeft = goal }          // next count after finishing starts a new round
    revLeft = max(revLeft - n, 0)
    if revLeft == 0 { revRounds += 1 }
  }

  func add() {
    let n = power ? 10 : 1
    days[key(), default: 0] += n
    if reverse { countDown(n) }
    withAnimation(.spring(response: 0.2, dampingFraction: 0.4)) { pulse = true }
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { withAnimation { self.pulse = false } }
    if bursts.count < 20 {
      let b = Burst(x: .random(in: -120...120), s: ["✨", "🌙", "⭐", "💚", "📿"].randomElement()!)
      bursts.append(b)
      DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) { self.bursts.removeAll { $0.id == b.id } }
    }
    for c in checks where c.2 && !earned.contains(c.1) {
      earned.insert(c.1); newBadge = "\(c.0) \(c.1)"
      DispatchQueue.main.asyncAfter(deadline: .now() + 3) { self.newBadge = nil }
    }
    save()
  }
  func moved() {
    guard mode == "Lazy" else { return }
    let p = NSEvent.mouseLocation
    acc += min(hypot(p.x - last.x, p.y - last.y), 200); last = p
    if acc > 60 { acc = 0; DispatchQueue.main.async { self.add() } }
  }
  func tick() {
    ticks += 1
    if NSApp.isActive { secs[key(), default: 0] += 1 }
    if auto { for _ in 0..<autoRate { add() } }
    if ticks % 10 == 0 { save() }
  }
  func save() {
    let d = UserDefaults.standard
    d.set(days, forKey: "days"); d.set(secs, forKey: "secs"); d.set(Array(earned), forKey: "earned")
  }
  func reset() { days = [:]; secs = [:]; earned = []; revLeft = goal; revRounds = 0; save() }
}

@main struct AllahApp: App {
  @StateObject var m = Model()
  var body: some Scene {
    WindowGroup {
      RootView().environmentObject(m).frame(minWidth: 480, minHeight: 560)
        .onAppear { NSApp.windows.forEach { $0.acceptsMouseMovedEvents = true } }
    }.defaultSize(width: 980, height: 800)
  }
}

struct BurstView: View {
  let b: Burst; @State var go = false
  var body: some View {
    Text(b.s).font(.system(size: 28)).offset(x: b.x, y: go ? -200 : 0).opacity(go ? 0 : 1)
      .onAppear { withAnimation(.easeOut(duration: 1)) { go = true } }
  }
}

