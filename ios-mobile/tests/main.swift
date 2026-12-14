import Foundation

var count = 0
func check(_ condition: @autoclosure () -> Bool, _ label: String) {
    precondition(condition(), label)
    count += 1
}

let lan = "http://192.168.1.23:3000"
let https = "https://kvideo.example"
for value in [lan, "http://10.0.2.2:3000", "http://172.16.0.1", "http://172.31.255.254",
              "http://192.168.1.23/entry", "HTTP://192.168.1.23:3000", https,
              "https://[2001:db8::1]:8443"] {
    check(ServerAddress.normalize(value) != nil, value)
}
for value in ["", "kvideo.example", "//kvideo.example", "file:///tmp/demo",
              "http://8.8.8.8", "http://kvideo.local", "http://127.0.0.1", "http://[::1]",
              "http://172.32.0.1", "http://172.15.0.1", "http://192.169.1.1",
              "http://192.168.001.23", "http://192%2e168.1.23", "http://3232235799",
              "http://0xc0a80117", "http://192.168.1", "http://192.168.1.256",
              "http://192.168.1.23:0", "http://192.168.1.23:65536",
              "http://u:p@192.168.1.23", "http://192.168.1.23@public.example",
              lan + "?foo=bar", lan + "#fragment", lan + "\\@other.example"] {
    check(ServerAddress.normalize(value) == nil, value)
}
let saved = ServerAddress.normalize(lan)!
check(ServerAddress.sameOrigin(saved, URL(string: lan + "/player?id=1")!), "LAN routes")
check(!ServerAddress.sameOrigin(saved, URL(string: "https://192.168.1.23:3000")!), "scheme")
check(!ServerAddress.sameOrigin(saved, URL(string: "http://192.168.1.24:3000")!), "host")
check(!ServerAddress.sameOrigin(saved, URL(string: "http://192.168.1.23:3001")!), "port")
check(ServerAddress.sameOrigin(URL(string: "http://192.168.1.23")!,
                               URL(string: "http://192.168.1.23:80/path")!), "HTTP implied port")
check(ServerAddress.sameOrigin(URL(string: https)!,
                               URL(string: "https://KVIDEO.EXAMPLE:443/path")!), "HTTPS implied port")
print("\(count) iOS server address cases passed")
