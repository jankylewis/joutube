import Foundation

/// The network block list WebKit enforces before a request leaves the app (a content rule list).
/// Only clear ad and ad-tracking addresses: a wrong rule here breaks YouTube silently.
public enum Blocking {
    /// Bump when `blockedURLs` changes, so WebKit compiles the new list instead of its cached one.
    public static let version = 1

    /// WebKit's url-filter regex: no alternation (`|`); `[^/]*` stands in for "any subdomain".
    public static let blockedURLs = [
        #"^https?://[^/]*doubleclick\.net/"#,
        #"^https?://[^/]*googlesyndication\.com/"#,
        #"^https?://[^/]*googleadservices\.com/"#,
        #"^https?://[^/]*youtube\.com/api/stats/ads"#,
        #"^https?://[^/]*youtube\.com/pagead/"#,
        #"^https?://[^/]*youtube\.com/ptracking"#,
        #"^https?://[^/]*youtube\.com/get_midroll_"#,
        #"^https?://[^/]*youtube-nocookie\.com/pagead/"#,
    ]

    public static var rulesJSON: String {
        let rules: [[String: Any]] = blockedURLs.map {
            ["trigger": ["url-filter": $0], "action": ["type": "block"]]
        }
        let data = try! JSONSerialization.data(withJSONObject: rules, options: [.sortedKeys])
        return String(decoding: data, as: UTF8.self)
    }
}
