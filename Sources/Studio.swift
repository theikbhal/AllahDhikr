import SwiftUI
import AppKit

let presets: [(String, CGFloat)] = [
  ("Instagram Reel · 9:16", 9.0 / 16),
  ("YouTube Shorts · 9:16", 9.0 / 16),
  ("X / Twitter video · 16:9", 16.0 / 9),
  ("X / Instagram portrait · 4:5", 4.0 / 5),
  ("Square · 1:1", 1),
]
let effects = ["None", "Glow", "Shadow", "Pulse", "Rainbow"]
let emojis = ["🌙", "⭐", "📿", "🕌", "🕋", "🤲", "❤️", "✨", "🔥", "🌹"]
let fontFamilies: [String] = NSFontManager.shared.availableFontFamilies

struct DayText: View {
  @EnvironmentObject var m: Model
  let width: CGFloat
  let live: Bool
  var time: Double? = nil

  func label() -> String {
    var txt: String = m.style.text
    txt = txt.replacingOccurrences(of: "{n}", with: String(m.dayNumber))
    txt = txt.replacingOccurrences(of: "{count}", with: String(m.today))
    txt = txt.replacingOccurrences(of: "{streak}", with: String(m.streak))
    return txt
  }

  func textColor(_ t: Double) -> Color {
    if m.style.effect == "Rainbow" {
      let hue: Double = (t * 0.15).truncatingRemainder(dividingBy: 1)
      let bright: Double = m.theme.scheme == .light ? 0.65 : 1.0
      return Color(hue: hue, saturation: 0.85, brightness: bright)
    }
    return m.color
  }

  func makeFont(_ k: CGFloat) -> Font {
    let weight: Font.Weight = m.style.bold ? .bold : .regular
    let size: CGFloat = CGFloat(m.style.size) * k
    return Font.custom(m.style.font, size: size).weight(weight)
  }

  func content(_ t: Double) -> some View {
    let k: CGFloat = width / 540
    let col: Color = textColor(t)
    let effect: String = m.style.effect
    let glow: Color = effect == "Glow" ? col : Color.clear
    let drop: Color = effect == "Shadow" ? Color.black.opacity(0.6) : Color.clear
    let phase: Double = sin(t * 3)
    let pulse: CGFloat = effect == "Pulse" ? CGFloat(1.0 + 0.06 * phase) : 1.0
    let halo: Color = m.theme.bg[0].opacity(0.7)
    let r1: CGFloat = 2 * k, r2: CGFloat = 12 * k, r3: CGFloat = 4 * k
    let base = Text(label())
      .font(makeFont(k))
      .foregroundColor(col)
      .multilineTextAlignment(.center)
      .frame(maxWidth: width * 0.92)
    let shadowed = base
      .shadow(color: halo, radius: r1)          // contrast halo keeps text readable
      .shadow(color: glow, radius: r2)
      .shadow(color: drop, radius: r3, x: 0, y: r3)
    return shadowed.scaleEffect(pulse)
  }

  var body: some View {
    if live {
      TimelineView(.animation) { ctx in content(ctx.date.timeIntervalSinceReferenceDate) }
    } else {
      content(time ?? 0)
    }
  }
}

struct CanvasView: View {
  @EnvironmentObject var m: Model
  let size: CGSize
  var live: Bool = true
  var time: Double? = nil
  var shownOverride: Int? = nil
  var progressOverride: Double? = nil
  var bumpOverride: Bool = false
  var k: CGFloat { size.width / 540 }

  var ring: some View {
    let th = m.theme
    let progress: Double = progressOverride ?? m.progress
    let style = StrokeStyle(lineWidth: 14 * k, lineCap: .round)
    return ZStack {
      Circle().stroke(th.fg.opacity(0.12), lineWidth: 14 * k)
      Circle().trim(from: 0, to: progress).stroke(th.accent, style: style).rotationEffect(.degrees(-90))
    }
  }

  var center: some View {
    let th = m.theme
    let bump: CGFloat = (m.pulse || bumpOverride) ? 1.1 : 1.0
    return VStack(spacing: 0) {
      if m.style.showArabic {
        Text("الله").font(.system(size: 100 * k, weight: .bold)).foregroundColor(th.accent).scaleEffect(bump)
      }
      Text("Allah").font(.system(size: 22 * k)).foregroundColor(th.fg.opacity(0.9))
      if m.style.showCount {
        Text(String(shownOverride ?? m.shown)).font(.system(size: 60 * k, weight: .heavy, design: .rounded)).foregroundColor(th.fg)
      }
    }
  }

  var dial: some View {
    ZStack {
      if m.style.showRing { ring }
      center
      if live { ForEach(m.bursts) { b in BurstView(b: b).scaleEffect(k) } }
    }.frame(width: 300 * k, height: 300 * k)
  }

  var body: some View {
    let th = m.theme
    let px: CGFloat = size.width * CGFloat(m.style.x)
    let py: CGFloat = size.height * CGFloat(m.style.y)
    return ZStack {
      LinearGradient(colors: th.bg, startPoint: .top, endPoint: .bottom)
      if m.showPattern { IslamicPattern(color: th.fg.opacity(0.07), style: m.pattern, cell: 90 * k) }
      VStack(spacing: 6 * k) {
        if m.style.showAvatar { Text(m.avatar).font(.system(size: 56 * k)) }
        dial
      }
      DayText(width: size.width, live: live, time: time).position(x: px, y: py)
    }
    .frame(width: size.width, height: size.height)
    .clipped()
  }
}

struct StudioView: View {
  @EnvironmentObject var m: Model
  var body: some View {
    HStack(spacing: 0) {
      GeometryReader { g in
        let r: CGFloat = m.ratio
        let w: CGFloat = min(g.size.width, g.size.height * r)
        CanvasView(size: CGSize(width: w, height: w / r))
          .position(x: g.size.width / 2, y: g.size.height / 2)
          .onTapGesture { m.add() }
      }.background(m.clean ? Color.black : Color.clear)
      if !m.clean { ControlsView().frame(width: 300) }
    }
    .background { Button("") { m.clean = false }.keyboardShortcut(.escape, modifiers: []).opacity(0) }
  }
}

struct ControlsView: View {
  @EnvironmentObject var m: Model
  @State var seconds = 12
  @State var making: Double? = nil

  func makeVideo() {
    making = 0
    Task { @MainActor in
      do {
        let url = try await VideoMaker.make(model: m, seconds: seconds) { p in making = p }
        m.markMade("local")
        m.status = "Video saved: \(url.path)"
        NSWorkspace.shared.activateFileViewerSelecting([url])
      } catch {
        m.status = "Video failed: \(error.localizedDescription)"
      }
      making = nil
    }
  }

  func screenRecord() {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
    p.arguments = ["-U"]
    try? p.run()
  }

  var videoSection: some View {
    VStack(alignment: .leading, spacing: 10) {
      Text("Video (MP4)").bold()
      Stepper("Length: \(seconds) s", value: $seconds, in: 5...60)
      Button(making == nil ? "🎞 Make video (built-in)" : "Rendering \(Int((making ?? 0) * 100))%…") { makeVideo() }.disabled(making != nil)
      Button("🔴 Screen record (macOS recorder)") { screenRecord() }
      if !m.status.isEmpty { Text(m.status).font(.caption) }
      Text("Make video renders the canvas to MP4 in ~/Movies/AllahDhikr (no permission needed). Screen record opens macOS's recorder (needs Screen Recording permission; same as ⌘⇧5).").font(.caption).opacity(0.75)
    }
  }

  var colorBinding: Binding<Color> {
    Binding<Color>(
      get: { m.customColor },
      set: { new in
        if let c = NSColor(new).usingColorSpace(.sRGB) {
          m.style.r = Double(c.redComponent); m.style.g = Double(c.greenComponent)
          m.style.b = Double(c.blueComponent); m.style.a = Double(c.alphaComponent)
        }
      })
  }

  func fitWindow() {
    guard let w = NSApp.keyWindow ?? NSApp.windows.first, let scr = w.screen ?? NSScreen.main else { return }
    let r: CGFloat = m.ratio
    var ch: CGFloat = min(scr.visibleFrame.height - 60, 980)
    var cw: CGFloat = ch * r
    if r >= 1 { cw = min(scr.visibleFrame.width - 80, 1100); ch = cw / r }
    m.clean = true
    let target = NSSize(width: cw, height: ch)
    DispatchQueue.main.async { w.setContentSize(target) }
  }

  func exportPNG() {
    let r: CGFloat = m.ratio
    let size: CGSize = r < 1 ? CGSize(width: 1080, height: 1080 / r) : CGSize(width: 1080 * r, height: 1080)
    Task { @MainActor in
      let renderer = ImageRenderer(content: CanvasView(size: size, live: false).environmentObject(m))
      renderer.scale = 1
      if let cg = renderer.cgImage, let data = NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:]) {
        let url = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Desktop/AllahDay\(m.dayNumber).png")
        try? data.write(to: url)
        m.markMade("xp")
        NSWorkspace.shared.activateFileViewerSelecting([url])
      }
    }
  }

  var formatSection: some View {
    VStack(alignment: .leading, spacing: 10) {
      Text("Video format").bold()
      Picker("", selection: $m.style.preset) { ForEach(presets, id: \.0) { p in Text(p.0).tag(p.0) } }.labelsHidden()
      Picker("Theme", selection: $m.themeName) { ForEach(themeNames, id: \.self) { Text($0) } }
      Picker("Pattern", selection: $m.pattern) { ForEach(patternNames, id: \.self) { Text($0) } }
    }
  }

  var textSection: some View {
    VStack(alignment: .leading, spacing: 10) {
      Text("Daily text  ({n} day · {count} · {streak})").bold()
      TextField("Day {n}", text: $m.style.text, axis: .vertical).lineLimit(1...3).textFieldStyle(.roundedBorder)
      HStack(spacing: 4) {
        ForEach(emojis, id: \.self) { e in Button(e) { m.style.text += e }.buttonStyle(.plain).font(.title3) }
      }
      Button("More emoji…") { NSApp.orderFrontCharacterPalette(nil) }
      Picker("Font", selection: $m.style.font) { ForEach(fontFamilies, id: \.self) { Text($0) } }
      Toggle("Bold", isOn: $m.style.bold)
      HStack { Text("Size"); Slider(value: $m.style.size, in: 20...200) }
    }
  }

  var colorSection: some View {
    VStack(alignment: .leading, spacing: 10) {
      Toggle("Auto colour (best contrast for theme)", isOn: $m.style.autoColor)
      ColorPicker("Custom colour", selection: colorBinding).disabled(m.style.autoColor)
      Picker("Effect", selection: $m.style.effect) { ForEach(effects, id: \.self) { Text($0) } }
      HStack { Text("X"); Slider(value: $m.style.x, in: 0...1) }
      HStack { Text("Y"); Slider(value: $m.style.y, in: 0...1) }
      HStack {
        Button("Top") { m.style.y = 0.12 }
        Button("Middle") { m.style.y = 0.5 }
        Button("Bottom") { m.style.y = 0.88 }
      }
    }
  }

  var showSection: some View {
    VStack(alignment: .leading, spacing: 10) {
      Toggle("Show الله", isOn: $m.style.showArabic)
      Toggle("Show count", isOn: $m.style.showCount)
      Toggle("Show ring", isOn: $m.style.showRing)
      Toggle("Show avatar", isOn: $m.style.showAvatar)
    }
  }

  var daySection: some View {
    VStack(alignment: .leading, spacing: 10) {
      DatePicker("Day 1 started", selection: $m.startDate, displayedComponents: .date)
      Button("Restart at Day 1 (today)") { m.startDate = Date() }
      Text("Today is Day \(m.dayNumber)").font(.caption).opacity(0.75)
    }
  }

  var exportSection: some View {
    VStack(alignment: .leading, spacing: 10) {
      Button("🎬 Clean mode + fit window") { fitWindow() }
      Button("Clean mode only (Esc to exit)") { m.clean = true }
      Button("🖼 Save PNG to Desktop") { exportPNG() }
      Text("Record: ⌘⇧5 → Record Selected Portion. Click the canvas, move the mouse (Lazy) or use Auto to count while recording.")
        .font(.caption).opacity(0.75)
    }
  }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 12) {
        Group { formatSection; Divider(); textSection; Divider(); colorSection }
        Group { Divider(); showSection; Divider(); daySection; Divider(); exportSection; Divider(); videoSection }
      }.padding().foregroundColor(m.theme.fg)
    }.background(m.theme.fg.opacity(0.06))
  }
}
