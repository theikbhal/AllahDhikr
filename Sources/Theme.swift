import SwiftUI
import AppKit

struct Theme { let bg: [Color]; let fg: Color; let accent: Color; let scheme: ColorScheme?; let flat: Bool }
let themeNames = ["Blue", "Dark", "Light", "Pink", "Pink Dark", "Green", "Yellow", "Minimal"]
let patternNames = ["Star", "Lattice", "None"]
func rgb(_ r: Double, _ g: Double, _ b: Double) -> Color { Color(.sRGB, red: r, green: g, blue: b, opacity: 1) }

// Every theme pairs a background with a text colour (fg) and accent chosen for strong contrast.
func themeFor(_ n: String) -> Theme {
  switch n {
  case "Dark":
    return Theme(bg: [rgb(0.11, 0.11, 0.13), rgb(0, 0, 0)], fg: .white, accent: rgb(0.98, 0.84, 0.45), scheme: .dark, flat: false)
  case "Light":
    return Theme(bg: [.white, rgb(0.92, 0.95, 0.99)], fg: rgb(0.07, 0.09, 0.14), accent: rgb(0.04, 0.30, 0.65), scheme: .light, flat: false)
  case "Pink":
    return Theme(bg: [rgb(1.0, 0.90, 0.94), rgb(0.97, 0.74, 0.85)], fg: rgb(0.25, 0.04, 0.16), accent: rgb(0.65, 0.05, 0.33), scheme: .light, flat: false)
  case "Pink Dark":
    return Theme(bg: [rgb(0.45, 0.07, 0.28), rgb(0.18, 0.02, 0.12)], fg: .white, accent: rgb(1.0, 0.78, 0.88), scheme: .dark, flat: false)
  case "Green":
    return Theme(bg: [rgb(0.03, 0.30, 0.22), rgb(0.01, 0.12, 0.10)], fg: .white, accent: rgb(0.98, 0.84, 0.45), scheme: .dark, flat: false)
  case "Yellow":
    return Theme(bg: [rgb(1.0, 0.97, 0.72), rgb(0.99, 0.86, 0.40)], fg: rgb(0.18, 0.11, 0.0), accent: rgb(0.50, 0.27, 0.0), scheme: .light, flat: false)
  case "Minimal":
    let w = Color(nsColor: .windowBackgroundColor), l = Color(nsColor: .labelColor)
    return Theme(bg: [w, w], fg: l, accent: l, scheme: nil, flat: true)
  default: // Blue (default)
    return Theme(bg: [rgb(0.07, 0.25, 0.55), rgb(0.02, 0.09, 0.27)], fg: .white, accent: rgb(1.0, 0.86, 0.45), scheme: .dark, flat: false)
  }
}

// Islamic geometric pattern drawn in code (no image files needed).
struct IslamicPattern: View {
  let color: Color; let style: String; let cell: CGFloat

  func square(_ c: CGPoint, _ r: CGFloat, _ rot: CGFloat) -> Path {
    var p = Path()
    for k in 0..<4 {
      let a = rot + CGFloat(k) * .pi / 2
      let pt = CGPoint(x: c.x + r * cos(a), y: c.y + r * sin(a))
      if k == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
    }
    p.closeSubpath()
    return p
  }

  var body: some View {
    Canvas { ctx, size in
      let cols = Int(size.width / cell) + 2, rows = Int(size.height / cell) + 2
      for row in 0..<rows {
        for col in 0..<cols {
          let c = CGPoint(x: CGFloat(col) * cell, y: CGFloat(row) * cell)
          var path = Path()
          if style == "Lattice" {
            path.addEllipse(in: CGRect(x: c.x - cell / 2, y: c.y - cell / 2, width: cell, height: cell))
          } else {
            path.addPath(square(c, cell * 0.5, .pi / 4))          // 8-point star = two squares
            path.addPath(square(c, cell * 0.5, 0))
            let mid = CGPoint(x: c.x + cell / 2, y: c.y + cell / 2)
            path.addPath(square(mid, cell * 0.22, 0))
          }
          ctx.stroke(path, with: .color(color), lineWidth: 1)
        }
      }
    }
  }
}

// Own tab/segment/chip controls: colours come from the theme, so labels are readable
// in every theme regardless of the Mac's light/dark setting.
struct Seg: View {
  @EnvironmentObject var m: Model
  let items: [(String, String)]          // (tag, label)
  @Binding var selection: String
  var body: some View {
    let t = m.theme
    HStack(spacing: 6) {
      ForEach(items, id: \.0) { item in
        let on: Bool = item.0 == selection
        Button { selection = item.0 } label: {
          Text(item.1)
            .font(.system(size: 13, weight: .semibold))
            .lineLimit(1)
            .padding(.vertical, 7).padding(.horizontal, 8)
            .frame(maxWidth: .infinity)
            .foregroundColor(on ? t.bg[0] : t.fg)
            .background(on ? t.accent : t.fg.opacity(0.14))
            .cornerRadius(9)
        }.buttonStyle(.plain)
      }
    }
  }
}

struct Chip: View {
  @EnvironmentObject var m: Model
  let title: String
  @Binding var isOn: Bool
  var body: some View {
    let t = m.theme
    Button { isOn.toggle() } label: {
      Text(title)
        .font(.system(size: 13, weight: .semibold))
        .lineLimit(1)
        .padding(.vertical, 7).padding(.horizontal, 8)
        .frame(maxWidth: .infinity)
        .foregroundColor(isOn ? t.bg[0] : t.fg)
        .background(isOn ? t.accent : t.fg.opacity(0.14))
        .cornerRadius(9)
    }.buttonStyle(.plain)
  }
}
