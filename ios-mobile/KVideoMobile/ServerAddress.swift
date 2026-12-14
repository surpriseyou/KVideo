import Foundation

enum ServerAddress {
    static func normalize(_ input: String) -> URL? {
        let value = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.contains("\\"),
              let parts = URLComponents(string: value),
              let scheme = parts.scheme?.lowercased(),
              value.lowercased().hasPrefix(scheme + "://"),
              parts.percentEncodedQuery == nil, parts.percentEncodedFragment == nil,
              let url = parts.url, origin(url) != nil else { return nil }
        if scheme == "http" {
            // Foundation may normalize escaped hostnames. Require literal dotted decimal in the input.
            let authority = value.dropFirst("http://".count).prefix { $0 != "/" }
            guard let host = parts.host,
                  String(authority) == host + (parts.port.map { ":\($0)" } ?? "") else { return nil }
        }
        return url
    }

    static func sameOrigin(_ a: URL, _ b: URL) -> Bool {
        guard let a = origin(a), let b = origin(b) else { return false }
        return a == b
    }

    private struct Origin: Equatable {
        let scheme: String
        let host: String
        let port: Int
    }

    private static func origin(_ url: URL) -> Origin? {
        guard let parts = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let scheme = parts.scheme?.lowercased(),
              let host = parts.host?.lowercased(), !host.isEmpty,
              parts.user == nil, parts.password == nil else { return nil }
        let port = parts.port ?? (scheme == "http" ? 80 : 443)
        guard (1...65535).contains(port) else { return nil }
        guard scheme == "https" || (scheme == "http" && isPrivateIPv4(host)) else { return nil }
        return Origin(scheme: scheme, host: host, port: port)
    }

    private static func isPrivateIPv4(_ host: String) -> Bool {
        let parts = host.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 4 else { return false }
        var bytes: [UInt8] = []
        for part in parts {
            guard (1...3).contains(part.utf8.count), part.utf8.allSatisfy({ (48...57).contains($0) }),
                  part.count == 1 || part.first != "0",
                  let byte = UInt8(part) else { return false }
            bytes.append(byte)
        }
        return bytes[0] == 10 || (bytes[0] == 172 && (16...31).contains(bytes[1]))
            || (bytes[0] == 192 && bytes[1] == 168)
    }
}
