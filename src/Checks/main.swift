import Foundation
import JoutubeCore

// Plain checks (no XCTest with Command Line Tools only). Exit 1 on the first failed group.
var failures = 0
func check(_ name: String, _ ok: Bool) {
    if !ok {
        failures += 1
        print("FAIL: \(name)")
    }
}
func u(_ s: String) -> URL { URL(string: s)! }

// Which video a link means.
let id = "aqz-KE-bpKQ"
check("watch link", Links.videoID(u("https://www.youtube.com/watch?v=\(id)&t=30s")) == id)
check("mobile watch link", Links.videoID(u("https://m.youtube.com/watch?v=\(id)")) == id)
check("short link", Links.videoID(u("https://youtu.be/\(id)?si=abc")) == id)
check("shorts", Links.videoID(u("https://www.youtube.com/shorts/\(id)")) == id)
check("embed", Links.videoID(u("https://www.youtube-nocookie.com/embed/\(id)?autoplay=1")) == id)
check("live", Links.videoID(u("https://www.youtube.com/live/\(id)")) == id)
check("feed is no video", Links.videoID(u("https://www.youtube.com/")) == nil)
check("channel is no video", Links.videoID(u("https://www.youtube.com/@blender")) == nil)
check("bad id refused", Links.videoID(u("https://www.youtube.com/watch?v=short")) == nil)
check("other site refused", Links.videoID(u("https://example.com/watch?v=\(id)")) == nil)
check("look-alike host refused", Links.videoID(u("https://notyoutube.com/watch?v=\(id)")) == nil)

// What stays inside the app.
check("youtube inside", Links.opensInside(u("https://www.youtube.com/feed/subscriptions")))
check("sign-in inside", Links.opensInside(u("https://accounts.google.com/ServiceLogin")))
check("google search outside", !Links.opensInside(u("https://www.google.com/search?q=x")))
check("other site outside", !Links.opensInside(u("https://example.com/")))
check("look-alike outside", !Links.opensInside(u("https://evilyoutube.com/")))
check("mailto outside", !Links.opensInside(u("mailto:someone@example.com")))
check("about:blank inside", Links.opensInside(u("about:blank")))

// Start times.
check("t=90", Links.startSeconds(u("https://youtu.be/\(id)?t=90")) == 90)
check("t=90s", Links.startSeconds(u("https://youtu.be/\(id)?t=90s")) == 90)
check("t=1m30s", Links.startSeconds(u("https://youtu.be/\(id)?t=1m30s")) == 90)
check("t=1h", Links.startSeconds(u("https://youtu.be/\(id)?t=1h")) == 3600)
check("t=0 is none", Links.startSeconds(u("https://youtu.be/\(id)?t=0")) == nil)
check("t=junk is none", Links.startSeconds(u("https://youtu.be/\(id)?t=abc")) == nil)

// Player and watch addresses.
let embed = Links.embedURL(id: id, start: 90).absoluteString
check("embed host", embed.hasPrefix("https://www.youtube-nocookie.com/embed/\(id)?"))
check("embed autoplay", embed.contains("autoplay=1") && embed.contains("start=90"))
check("embed is embed", Links.isEmbed(Links.embedURL(id: id)))
check("watch is not embed", !Links.isEmbed(Links.watchURL(id: id)))
check("playlist kept", Links.playlistID(u("https://www.youtube.com/watch?v=\(id)&list=RDabc_-1")) == "RDabc_-1")
check("no playlist", Links.playlistID(u("https://www.youtube.com/watch?v=\(id)")) == nil)
check("odd playlist refused", Links.playlistID(u("https://www.youtube.com/watch?v=\(id)&list=a%22b")) == nil)
check("embed carries playlist", Links.embedURL(id: id, list: "PLx").absoluteString.contains("list=PLx"))
check("watch round trip", Links.videoID(Links.watchURL(id: id, start: 5)) == id)

// Search box.
check("search words", Links.searchTarget("lofi hip hop")?.absoluteString
    == "https://www.youtube.com/results?search_query=lofi%20hip%20hop")
check("search pasted link", Links.searchTarget(" youtu.be/\(id) ").flatMap(Links.videoID) == id)
check("search 11 letters is a search", Links.searchTarget("programming")?.path == "/results")
check("search empty", Links.searchTarget("   ") == nil)

// Block list: valid JSON, one block rule per address.
let rules = try? JSONSerialization.jsonObject(with: Data(Blocking.rulesJSON.utf8)) as? [[String: Any]]
check("rules parse", rules?.count == Blocking.blockedURLs.count)
check("rules have no alternation", Blocking.blockedURLs.allSatisfy { !$0.contains("|") })

if failures > 0 {
    print("\(failures) check(s) failed")
    exit(1)
}
print("all checks passed")
