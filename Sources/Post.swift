import SwiftUI
import AppKit

struct PostRec: Codable { var made: [String] = []; var shared: [String] = [] }
struct Tier: Identifiable { let id: String; let icon: String; let title: String; let hint: String }

// Best first. Any step down still counts.
let tiers: [Tier] = [
  Tier(id: "ig", icon: "📸", title: "Instagram Reel", hint: "Main goal · 9:16 video"),
  Tier(id: "yt", icon: "▶️", title: "YouTube Shorts", hint: "Second · 9:16 video"),
  Tier(id: "xv", icon: "🐦", title: "X / Twitter video", hint: "Third · video post"),
  Tier(id: "local", icon: "💾", title: "Local video", hint: "Saved on this Mac. OK to delete later; the check stays"),
  Tier(id: "xp", icon: "🖼", title: "X photo", hint: "PNG image + caption"),
  Tier(id: "xt", icon: "✍️", title: "X text only", hint: "Just the caption"),
  Tier(id: "sub", icon: "📰", title: "Substack post", hint: "Short written post"),
  Tier(id: "blog", icon: "📝", title: "Local blog", hint: "Static page on this Mac"),
  Tier(id: "vercel", icon: "▲", title: "Vercel blog", hint: "Deploy the local blog"),
  Tier(id: "rest", icon: "🤍", title: "Rest day", hint: "No post today. That is okay"),
]

enum BlogMaker {
  static var dir: URL { FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("workspace/AllahDhikr-blog") }
  static func esc(_ s: String) -> String {
    s.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;").replacingOccurrences(of: ">", with: "&gt;")
  }
  static func page(_ title: String, _ body: String) -> String {
    let css = "body{font:18px/1.6 system-ui;max-width:640px;margin:40px auto;padding:0 16px;background:#fff;color:#111}a{color:#0a4da6}@media(prefers-color-scheme:dark){body{background:#0b1d45;color:#fff}a{color:#ffdb73}}"
    return "<!doctype html><html><head><meta charset=\"utf-8\"><meta name=\"viewport\" content=\"width=device-width,initial-scale=1\"><title>\(esc(title))</title><style>\(css)</style></head><body>\(body)</body></html>"
  }
  @discardableResult
  static func write(day: Int, date: String, text: String) -> URL {
    let fm = FileManager.default
    try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
    var paras = ""
    for line in text.components(separatedBy: "\n") where !line.isEmpty { paras += "<p>\(esc(line))</p>" }
    let body = "<h1>Day \(day) 🌙</h1><p><small>\(esc(date))</small></p>\(paras)<p><a href=\"index.html\">← All days</a></p>"
    try? page("Day \(day)", body).write(to: dir.appendingPathComponent("day-\(day).html"), atomically: true, encoding: .utf8)
    var nums: [Int] = []
    for f in (try? fm.contentsOfDirectory(atPath: dir.path)) ?? [] {
      if f.hasPrefix("day-") && f.hasSuffix(".html"), let n = Int(String(f.dropFirst(4).dropLast(5))) { nums.append(n) }
    }
    nums.sort(by: >)
    var items = ""
    for n in nums { items += "<li><a href=\"day-\(n).html\">Day \(n)</a></li>" }
    let index = dir.appendingPathComponent("index.html")
    try? page("Allah Dhikr", "<h1>الله · Allah Dhikr 🌙</h1><ul>\(items)</ul>").write(to: index, atomically: true, encoding: .utf8)
    return index
  }
}

extension Model {
  func dateText(_ d: Date) -> String { let f = DateFormatter(); f.dateFormat = "EEE, d MMM yyyy"; return f.string(from: d) }
  func captionText() -> String {
    var t = caption
    t = t.replacingOccurrences(of: "{n}", with: String(dayNumber))
    t = t.replacingOccurrences(of: "{count}", with: String(today))
    t = t.replacingOccurrences(of: "{streak}", with: String(streak))
    t = t.replacingOccurrences(of: "{date}", with: dateText(Date()))
    return t
  }
  func copyText(_ s: String) { NSPasteboard.general.clearContents(); NSPasteboard.general.setString(s, forType: .string) }
  func rec(_ k: String) -> PostRec { posts[k] ?? PostRec() }
  func isMade(_ id: String) -> Bool { rec(key()).made.contains(id) }
  func isShared(_ id: String) -> Bool { rec(key()).shared.contains(id) }
  func toggleMade(_ id: String) {
    var r = rec(key())
    if let i = r.made.firstIndex(of: id) { r.made.remove(at: i) } else { r.made.append(id) }
    posts[key()] = r
  }
  func toggleShared(_ id: String) {
    var r = rec(key())
    if let i = r.shared.firstIndex(of: id) { r.shared.remove(at: i) } else { r.shared.append(id) }
    posts[key()] = r
  }
  func markMade(_ id: String) {
    var r = rec(key())
    if !r.made.contains(id) { r.made.append(id); posts[key()] = r }
  }
  func bestShared(_ k: String) -> Tier? {
    let r = rec(k)
    for t in tiers where r.shared.contains(t.id) { return t }
    return nil
  }
  var videoURL: URL { FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Movies/AllahDhikr/Day-\(dayNumber).mp4") }
  var photoURL: URL { FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Desktop/AllahDay\(dayNumber).png") }

  func openURL(_ s: String) { if let u = URL(string: s) { NSWorkspace.shared.open(u) } }
  func reveal(_ u: URL, _ what: String) {
    if FileManager.default.fileExists(atPath: u.path) { NSWorkspace.shared.activateFileViewerSelecting([u]) }
    else { status = "No \(what) yet. Make it in the Studio tab first." }
  }

  func act(_ tier: Tier) {
    let text = captionText()
    status = ""
    switch tier.id {
    case "ig":
      copyText(text); reveal(videoURL, "video"); openURL("https://www.instagram.com/")
      if status.isEmpty { status = "Caption copied. Upload the video from Finder." }
    case "yt":
      copyText(text); reveal(videoURL, "video"); openURL("https://studio.youtube.com/")
      if status.isEmpty { status = "Caption copied. Upload the video as a Short." }
    case "xv":
      copyText(text); reveal(videoURL, "video"); openURL("https://x.com/compose/post")
      if status.isEmpty { status = "Caption copied. Attach the video." }
    case "local":
      if FileManager.default.fileExists(atPath: videoURL.path) { markMade("local") }
      reveal(videoURL, "video")
    case "xp":
      copyText(text); reveal(photoURL, "PNG (use Save PNG in Studio)"); openURL("https://x.com/compose/post")
    case "xt":
      var cs = CharacterSet.urlQueryAllowed; cs.remove(charactersIn: "&+=?#")
      openURL("https://x.com/intent/post?text=" + (text.addingPercentEncoding(withAllowedCharacters: cs) ?? ""))
    case "sub":
      copyText(text); openURL("https://substack.com/"); status = "Caption copied. Paste it into a new Substack post."
    case "blog":
      let u = BlogMaker.write(day: dayNumber, date: dateText(Date()), text: text)
      markMade("blog"); NSWorkspace.shared.open(u); status = "Blog page saved in ~/workspace/AllahDhikr-blog"
    case "vercel":
      BlogMaker.write(day: dayNumber, date: dateText(Date()), text: text)
      copyText("cd ~/workspace/AllahDhikr-blog && npx vercel --prod")
      markMade("vercel"); openURL("https://vercel.com/dashboard")
      status = "Deploy command copied. Paste it in Terminal."
    default:
      toggleShared("rest")
    }
  }
}

struct PostView: View {
  @EnvironmentObject var m: Model

  var header: some View {
    VStack(alignment: .leading, spacing: 4) {
      Text("Day \(m.dayNumber) · \(m.dateText(Date()))").font(.title2).bold()
      if let b = m.bestShared(key()) {
        Text("Today shared: \(b.icon) \(b.title) ✓").font(.callout)
      } else {
        Text("Aim for the top. If energy is low, step down the ladder. Any one check counts.").font(.callout).opacity(0.85)
      }
      if !m.status.isEmpty { Text(m.status).font(.caption).foregroundColor(m.theme.accent) }
    }
  }

  var captionBox: some View {
    VStack(alignment: .leading, spacing: 6) {
      Text("Caption  ({n} day · {count} · {streak} · {date})").font(.caption).opacity(0.8)
      TextField("Caption", text: $m.caption, axis: .vertical).lineLimit(2...5).textFieldStyle(.roundedBorder)
      Text(m.captionText()).font(.callout).padding(8).frame(maxWidth: .infinity, alignment: .leading)
        .background(m.theme.fg.opacity(0.08)).cornerRadius(8)
      Button("Copy caption") { m.copyText(m.captionText()) }
    }
  }

  func row(_ tier: Tier, _ n: Int) -> some View {
    let madeBinding = Binding<Bool>(get: { m.isMade(tier.id) }, set: { _ in m.toggleMade(tier.id) })
    let sharedBinding = Binding<Bool>(get: { m.isShared(tier.id) }, set: { _ in m.toggleShared(tier.id) })
    return HStack(spacing: 8) {
      Text(String(n)).font(.caption).frame(width: 16)
      Text(tier.icon).font(.title2)
      VStack(alignment: .leading, spacing: 2) {
        Text(tier.title).bold()
        Text(tier.hint).font(.caption).opacity(0.8)
      }
      Spacer()
      Button { m.act(tier) } label: { Text("Open ↗").bold().foregroundColor(m.theme.accent) }.buttonStyle(.plain)
      if tier.id != "rest" { Chip(title: m.isMade(tier.id) ? "✓ Made" : "Made", isOn: madeBinding).frame(width: 84) }
      Chip(title: m.isShared(tier.id) ? "✓ Shared" : (tier.id == "rest" ? "Rest" : "Shared"), isOn: sharedBinding).frame(width: 92)
    }
    .padding(8).background(m.theme.fg.opacity(0.08)).cornerRadius(10)
  }

  var ladder: some View {
    VStack(alignment: .leading, spacing: 8) {
      Text("Posting ladder — best first").font(.headline)
      ForEach(Array(tiers.enumerated()), id: \.element.id) { i, tier in row(tier, i + 1) }
    }
  }

  func timelineRow(_ n: Int) -> some View {
    let cal = Calendar.current
    let date: Date = cal.date(byAdding: .day, value: n - 1, to: cal.startOfDay(for: m.startDate)) ?? Date()
    let k = key(date)
    let count: Int = m.days[k] ?? 0
    let tier = m.bestShared(k)
    let sharedText: String = tier == nil ? "—" : "📤 \(tier!.icon) \(tier!.title)"
    return HStack {
      Text("Day \(n)").frame(width: 60, alignment: .leading)
      Text(k).frame(width: 100, alignment: .leading)
      Text(String(count)).frame(width: 60, alignment: .trailing)
      Text(count >= m.goal ? "✅ done" : "—").frame(width: 70, alignment: .leading)
      Text(sharedText).frame(maxWidth: .infinity, alignment: .leading)
    }.font(.callout.monospacedDigit())
  }

  var timeline: some View {
    VStack(alignment: .leading, spacing: 6) {
      Text("Timeline").font(.headline)
      HStack {
        Text("Day").frame(width: 60, alignment: .leading)
        Text("Date").frame(width: 100, alignment: .leading)
        Text("Count").frame(width: 60, alignment: .trailing)
        Text("Done").frame(width: 70, alignment: .leading)
        Text("Shared").frame(maxWidth: .infinity, alignment: .leading)
      }.font(.caption.bold()).opacity(0.8)
      ForEach(Array((0..<min(m.dayNumber, 365)).map { m.dayNumber - $0 }), id: \.self) { n in timelineRow(n) }
    }
  }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 16) {
        header
        captionBox
        ladder
        timeline
      }.padding()
    }
  }
}
