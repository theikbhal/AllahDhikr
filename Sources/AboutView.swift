import SwiftUI

enum About {
  static let version = "v9"
  static let name = "Ikbhal Basha Shaik"
  static let short = "Iqbal"
  static let whatsapp = "+91 9901014560"
  static let waURL = "https://wa.me/919901014560"
  static let email = "theikbhal@gmail.com"
  static let github = "https://github.com/theikbhal/AllahDhikr"
  static let chat = "https://claude.ai/chat/691eb0f2-a64f-4c1b-ad30-34213a4ce54c"

  static let why = """
  I made this app for myself first.

  Some days I cannot do dhikr. I feel lazy, very low and anxious. I feel I have achieved very little, and I carry guilt about many things. On those days even a small goal feels too heavy.

  So I made something gentle: one word, "Allah". Lazy mode counts when you only move the mouse. Auto mode counts for you. Reverse mode counts down to zero. Power-up gives ×10.

  There is no pressure here. Even one "Allah" is something. If you missed a day, open the app and begin again. No guilt.
  """

  static let who = """
  Created by \(name) (short: \(short)).

  Idea, goals and testing: \(short).
  Code written with Claude, an AI assistant by Anthropic.
  """

  static let how = """
  Built in a conversation with Claude on claude.ai, step by step, from feedback.

  • Swift + SwiftUI, Swift Package Manager, no Xcode project needed
  • Started with a counter, then added modes, reports, badges, levels, a video Studio, themes and Islamic patterns
  • Everything is stored on your Mac. No account. No internet. No tracking.

  Full conversation: the link on the Contact page.
  """

  static let forWhom = """
  For anyone who wants to remember Allah but finds it hard some days:
  • low energy, lazy or tired
  • anxious or feeling behind
  • feeling guilty or low on achievement
  • busy people who want a tiny daily habit
  • beginners

  It is not a competition. There are no leaderboards, only your own days.

  If the heaviness stays for a long time, please also talk to someone you trust or a doctor. You deserve support.
  """
}

struct AboutView: View {
  @EnvironmentObject var m: Model
  @State var page = "Why"

  func para(_ s: String) -> some View { Text(s).font(.body).lineSpacing(4).textSelection(.enabled) }
  func link(_ title: String, _ url: String) -> some View {
    Link(title, destination: URL(string: url)!).tint(m.theme.accent)
  }

  @ViewBuilder var content: some View {
    switch page {
    case "Who": para(About.who)
    case "How": para(About.how); link("Open the Claude conversation", About.chat)
    case "For whom": para(About.forWhom)
    case "Contact":
      Text(About.name).font(.title2).bold()
      Text("Allah Dhikr \(About.version)").font(.caption).opacity(0.75)
      link("WhatsApp \(About.whatsapp) — replies about once a week", About.waURL)
      link("Email \(About.email) — very late replies, about once a month, not sure", "mailto:\(About.email)")
      link("GitHub (open source): theikbhal/AllahDhikr", About.github)
      link("How it was created (Claude chat)", About.chat)
      para("Open source: issues, ideas and pull requests are welcome.")
    default: para(About.why)
    }
  }

  var body: some View {
    VStack(spacing: 12) {
      Seg(items: ["Why", "Who", "How", "For whom", "Contact"].map { ($0, $0) }, selection: $page).padding(.horizontal)
      ScrollView {
        VStack(alignment: .leading, spacing: 14) { content }
          .padding().frame(maxWidth: .infinity, alignment: .leading)
      }
    }
  }
}
