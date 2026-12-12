import Foundation

/// Every decision about a URL: what stays inside the app, which video a link means, and the
/// clean (embedded) player address for it. Pure functions, checked in `src/Checks`.
public enum Links {
    public static let home = URL(string: "https://www.youtube.com/")!

    /// YouTube's embedded player refuses to play with no referring page (Error 153, LIMIT_01).
    /// The app names its own public repository as the referrer.
    public static let embedReferrer = "https://github.com/jankylewis/joutube"

    /// Hosts the app opens itself; anything else goes to the default browser.
    static let insideHosts = [
        "youtube.com", "youtube-nocookie.com", "youtu.be", "googlevideo.com", "ytimg.com",
        "ggpht.com", "gstatic.com", "googleusercontent.com",
        "accounts.google.com", "consent.google.com", "myaccount.google.com",
    ]

    public static func opensInside(_ url: URL) -> Bool {
        guard let scheme = url.scheme?.lowercased() else { return false }
        if ["about", "blob", "data"].contains(scheme) { return true }
        guard scheme == "https" || scheme == "http", let host = url.host?.lowercased() else { return false }
        return insideHosts.contains { host == $0 || host.hasSuffix("." + $0) }
    }

    static func isYouTube(_ host: String) -> Bool {
        ["youtube.com", "youtube-nocookie.com"].contains { host == $0 || host.hasSuffix("." + $0) }
    }

    /// A video id is 11 letters, digits, `-` or `_`.
    public static func isVideoID(_ text: String) -> Bool {
        text.count == 11 && text.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == "_") }
    }

    /// The video a link plays: `watch?v=`, `youtu.be/`, `/shorts/`, `/embed/`, `/live/`.
    public static func videoID(_ url: URL) -> String? {
        guard let host = url.host?.lowercased() else { return nil }
        let parts = url.pathComponents.filter { $0 != "/" }
        var id: String?
        if host == "youtu.be" || host.hasSuffix(".youtu.be") {
            id = parts.first
        } else if isYouTube(host) {
            if parts.first == "watch" {
                id = query(url, "v")
            } else if parts.count >= 2, ["shorts", "embed", "live"].contains(parts[0]) {
                id = parts[1]
            }
        }
        guard let id, isVideoID(id) else { return nil }
        return id
    }

    public static func isEmbed(_ url: URL) -> Bool {
        guard let host = url.host?.lowercased(), isYouTube(host) else { return false }
        return url.pathComponents.dropFirst().first == "embed"
    }

    /// `t=90`, `t=90s`, `t=1m30s`, `start=90` -> 90.
    public static func startSeconds(_ url: URL) -> Int? {
        guard let raw = query(url, "t") ?? query(url, "start"), !raw.isEmpty else { return nil }
        if let plain = Int(raw.hasSuffix("s") ? String(raw.dropLast()) : raw) { return plain > 0 ? plain : nil }
        var total = 0, number = 0, seen = false
        for ch in raw {
            if let digit = ch.wholeNumberValue {
                number = number * 10 + digit
                seen = true
            } else if let unit = ["h": 3600, "m": 60, "s": 1][String(ch)], seen {
                total += number * unit
                number = 0
                seen = false
            } else {
                return nil
            }
        }
        return total > 0 ? total : nil
    }

    /// The playlist a link plays through (`list=`), e.g. a Mix; the clean player keeps it.
    public static func playlistID(_ url: URL) -> String? {
        guard let list = query(url, "list"), !list.isEmpty,
              list.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == "_") }) else { return nil }
        return list
    }

    public static func embedURL(id: String, start: Int? = nil, list: String? = nil) -> URL {
        var c = URLComponents(string: "https://www.youtube-nocookie.com/embed/\(id)")!
        c.queryItems = [
            URLQueryItem(name: "autoplay", value: "1"),
            URLQueryItem(name: "rel", value: "0"),
            URLQueryItem(name: "playsinline", value: "1"),
        ] + (start.map { [URLQueryItem(name: "start", value: String($0))] } ?? [])
            + (list.map { [URLQueryItem(name: "list", value: $0)] } ?? [])
        return c.url!
    }

    public static func watchURL(id: String, start: Int? = nil) -> URL {
        var c = URLComponents(string: "https://www.youtube.com/watch")!
        c.queryItems = [URLQueryItem(name: "v", value: id)] + (start.map { [URLQueryItem(name: "t", value: "\($0)s")] } ?? [])
        return c.url!
    }

    /// What the search box opens: a pasted video link as itself, anything else as a search.
    public static func searchTarget(_ text: String) -> URL? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if trimmed.contains("youtu"), let url = URL(string: trimmed.hasPrefix("http") ? trimmed : "https://" + trimmed),
           videoID(url) != nil {
            return url
        }
        var c = URLComponents(string: "https://www.youtube.com/results")!
        c.queryItems = [URLQueryItem(name: "search_query", value: trimmed)]
        return c.url
    }

    static func query(_ url: URL, _ name: String) -> String? {
        URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == name }?.value
    }
}
