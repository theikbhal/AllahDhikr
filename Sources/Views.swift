import SwiftUI
import AppKit
import Charts

let tabItems: [(String, String)] = ["Home", "Studio", "Post", "Reports", "Badges", "Notes", "About", "Help"].map { ($0, $0) }

struct RootView: View {
  @EnvironmentObject var m: Model
  @State var tab = "Home"
  var hideBar: Bool { m.clean && tab == "Studio" }

  var body: some View {
    let t = m.theme
    ZStack {
      LinearGradient(colors: t.bg, startPoint: .top, endPoint: .bottom).ignoresSafeArea()
      if m.showPattern {
        IslamicPattern(color: t.fg.opacity(0.07), style: m.pattern, cell: 90).ignoresSafeArea().allowsHitTesting(false)
      }
      VStack(spacing: 10) {
        if !hideBar {
          HStack {
            Seg(items: tabItems, selection: $tab)
            Menu {
              Picker("Theme", selection: $m.themeName) { ForEach(themeNames, id: \.self) { Text($0).tag($0) } }
              Picker("Pattern", selection: $m.pattern) { ForEach(patternNames, id: \.self) { Text($0).tag($0) } }
            } label: { Label("Theme", systemImage: "paintpalette") }.fixedSize()
          }.padding(.horizontal)
        }
        switch tab {
        case "Studio": StudioView()
        case "Post": PostView()
        case "Reports": ReportsView()
        case "Badges": BadgesView()
        case "Notes":
          TextEditor(text: $m.notes).font(.body).padding(8).scrollContentBackground(.hidden)
            .background(t.fg.opacity(0.08)).cornerRadius(12).padding()
        case "About": AboutView()
        case "Help": HelpView()
        default: HomeView()
        }
      }
      .padding(.top, hideBar ? 0 : 12)
      .foregroundColor(t.fg)
      if let b = m.newBadge {
        VStack { Text("New badge! \(b)").padding().background(Color.yellow).foregroundColor(.black).cornerRadius(12); Spacer() }.padding(.top, 50)
      }
    }
    .preferredColorScheme(t.scheme)
    .animation(.spring(), value: m.newBadge)
  }
}

struct HomeView: View {
  @EnvironmentObject var m: Model
  var hint: String {
    if m.reverse && m.revLeft == 0 { return "🎉 Round \(m.revRounds) complete! Next count starts a new 1000" }
    if m.auto { return "Counting automatically — \(m.autoRate)/sec" }
    if m.mode == "Lazy" { return "Just move your mouse — it counts." }
    return "Click الله or press Space."
  }
  var body: some View {
    let t = m.theme
    VStack(spacing: 14) {
      HStack {
        Text(m.avatar).font(.system(size: 44))
        VStack(alignment: .leading) {
          Text("Day \(m.dayNumber) · Level \(m.level) \(m.levelName)").bold()
          Text("\(m.total) / \(m.nextLevelAt) to next level").font(.caption).opacity(0.75)
        }
        Spacer()
        Text("🔥 \(m.streak)").font(.title3)
      }.padding(.horizontal)
      ZStack {
        Circle().stroke(t.fg.opacity(0.12), lineWidth: 16)
        Circle().trim(from: 0, to: m.progress)
          .stroke(t.accent, style: StrokeStyle(lineWidth: 16, lineCap: .round))
          .rotationEffect(.degrees(-90)).animation(.easeOut, value: m.today)
        VStack(spacing: 0) {
          Button { m.add() } label: { Text("الله").font(.system(size: 90, weight: .bold)).foregroundColor(t.accent) }
            .buttonStyle(.plain).keyboardShortcut(.space, modifiers: []).scaleEffect(m.pulse ? 1.12 : 1)
          Text("Allah").font(.title3).opacity(0.85)
          Text("\(m.shown)").font(.system(size: 54, weight: .heavy, design: .rounded))
          Text(m.reverse ? "left of 1000 · total today \(m.today)" : "of 1000 today").font(.caption).opacity(0.75)
        }
        ForEach(m.bursts) { BurstView(b: $0) }
      }.frame(width: 340, height: 340)
      Seg(items: [("Click", "🖱 Click"), ("Lazy", "🌀 Lazy (just move)")], selection: $m.mode).padding(.horizontal)
      HStack(spacing: 6) {
        Chip(title: "🤖 Auto", isOn: $m.auto)
        Chip(title: "⏬ Reverse", isOn: $m.reverse)
        Chip(title: "⚡ ×10", isOn: $m.power)
      }.padding(.horizontal)
      if m.auto { Stepper("Auto speed: \(m.autoRate) per second", value: $m.autoRate, in: 1...20).padding(.horizontal) }
      Text(hint).font(.caption).opacity(0.8)
      HStack(spacing: 12) {
        ShareLink(item: "I remembered Allah \(m.today) times today 🌙 (Day \(m.dayNumber), \(m.streak)-day streak) — Allah Dhikr app") { Label("Share", systemImage: "square.and.arrow.up") }
        if m.reverse { Button("↺ Restart 1000") { m.revLeft = m.goal } }
      }
      Spacer()
    }
  }
}

struct ReportsView: View {
  @EnvironmentObject var m: Model
  var data: [(String, Int)] { (0..<14).reversed().map { i in let d = Calendar.current.date(byAdding: .day, value: -i, to: Date())!; return (String(key(d).suffix(5)), m.days[key(d)] ?? 0) } }
  var body: some View {
    ScrollView { VStack(alignment: .leading, spacing: 12) {
      Chart(data, id: \.0) { BarMark(x: .value("Day", $0.0), y: .value("Count", $0.1)).foregroundStyle(m.theme.accent) }.frame(height: 200)
      Group {
        Text("Today: \(m.today)   ·   Time today: \(hm(m.secs[key()] ?? 0))")
        Text("Last 7 days: \(m.week)   ·   This month: \(m.month)   ·   This year: \(m.year)")
        Text("Lifetime: \(m.total)   ·   Time spent total: \(hm(m.secs.values.reduce(0, +)))")
        Text("Day \(m.dayNumber)   ·   Streak: \(m.streak) days   ·   Level \(m.level) \(m.levelName)")
      }.font(.headline)
      Button("Reset all data", role: .destructive) { m.reset() }
    }.padding() }
  }
}

struct BadgesView: View {
  @EnvironmentObject var m: Model
  var body: some View {
    LazyVGrid(columns: [GridItem(.adaptive(minimum: 140))], spacing: 14) {
      ForEach(m.checks, id: \.1) { c in
        VStack { Text(c.0).font(.system(size: 44)); Text(c.1).font(.caption) }
          .frame(maxWidth: .infinity).padding().background(m.theme.fg.opacity(0.10)).cornerRadius(14)
          .opacity(m.earned.contains(c.1) ? 1 : 0.35)
      }
    }.padding()
  }
}

struct HelpView: View {
  var body: some View {
    ScrollView { Text("""
    HOW TO USE
    • Goal: say "Allah" 1000 times daily.
    • Click: click الله or press Space.  Lazy: just move the mouse (even outside the window).
    • Auto: counts by itself (set speed per second).
    • Reverse: its own countdown 1000 → 0, and every count is also added to your total. Works with Click, Lazy, Auto and ×10. After 0, the next count starts a new round. Use ↺ Restart to reset it.
    • ×10: each count = 10.
    • Reports: charts, week/month/year totals, time spent.
    • Badges: includes 12,000 in a week / month / year.
    • Notes: auto-saved reflections.

    THEMES (🎨 Theme menu, top right)
    Blue (default), Dark, Light, Pink, Pink Dark, Green, Yellow, Minimal.
    Patterns: Star, Lattice or None. Minimal = flat background, no pattern, follows your Mac's light/dark setting.
    Text colours are chosen per theme for strong contrast.

    SOCIAL VIDEO (Instagram Reels, YouTube Shorts, X)
    1. Studio tab → pick a format.
    2. Edit the Day text ({n} = day number, {count}, {streak}), font, size, position, emoji and effect.
    3. "Clean mode + fit window" (Esc to exit).
    4. ⌘⇧5 → Record Selected Portion → drag over the canvas → Record.
    "Make video" renders the canvas to an MP4 in ~/Movies/AllahDhikr. "Save PNG" exports a picture to your Desktop.

    POST TAB (public mode)
    Posting ladder, best first: Instagram Reel → YouTube Shorts → X video → Local video → X photo → X text → Substack → Local blog → Vercel blog → Rest day.
    "Open" copies your caption, shows the file in Finder and opens the site. Tick Made and Shared yourself.
    Any single check counts, even if you delete the video later. The timeline lists every day: number, count, done, shared.
    """).padding() }
  }
}
