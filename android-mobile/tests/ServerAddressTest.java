package io.github.surpriseyou.kvideo;

public final class ServerAddressTest {
    private static int count;

    private static void check(boolean ok, String label) {
        if (!ok) throw new AssertionError(label);
        count++;
    }

    public static void main(String[] args) {
        String origin = "https://kvideo.example";
        check(origin.equals(ServerAddress.normalize("  " + origin + "  ")), "trim");
        check((origin + "/path").equals(ServerAddress.normalize(origin + "/path")), "entry path");
        for (String invalid : new String[]{"http://kvideo.example", "//kvideo.example",
                "https://kvideo.example:0", "https://kvideo.example:65536",
                "https://user:pass@kvideo.example", origin + "?token=1",
                origin + "#section", "https://", "file:///tmp/index.html"}) {
            check(ServerAddress.normalize(invalid) == null, invalid);
        }
        String lan = "http://192.168.1.23:3000";
        for (String privateUrl : new String[]{lan, "http://10.0.2.2:3000", "http://172.16.0.1",
                "http://172.31.255.254", "HTTP://192.168.0.1/path"}) {
            check(privateUrl.equals(ServerAddress.normalize(privateUrl)), privateUrl);
        }
        for (String invalid : new String[]{"http://8.8.8.8", "http://172.15.0.1", "http://172.32.0.1",
                "http://192.169.1.23", "http://192.168.1.256", "http://192.168.001.23",
                "http://3232235799", "http://0xc0a80117", "http://192.168.1", "http://kvideo.local",
                "http://127.0.0.1", "http://[::1]", "http://[::ffff:192.168.1.23]", "http://169.254.1.2",
                "http://192.168.1.23@kvideo.example", "http://u@192.168.1.23",
                lan + "?token=1", lan + "#section", "http://192.168.1.23:0"}) {
            check(ServerAddress.normalize(invalid) == null, invalid);
        }
        check(ServerAddress.sameOrigin(lan, lan + "/player?q=fixture"), "LAN path");
        check(ServerAddress.sameOrigin("http://192.168.1.23", "http://192.168.1.23:80"), "HTTP default port");
        check(!ServerAddress.sameOrigin(lan, "https://192.168.1.23:3000"), "different protocol");
        check(!ServerAddress.sameOrigin(lan, "http://192.168.1.24:3000"), "different LAN IP");
        check(!ServerAddress.sameOrigin(lan, "http://192.168.1.23:3001"), "different LAN port");
        check(ServerAddress.sameOrigin(origin, "https://KVIDEO.EXAMPLE:443/player?q=1"), "implicit HTTPS port");
        check(ServerAddress.sameOrigin("https://[::1]:8443", "https://[::1]:8443/player"), "IPv6");
        for (String outside : new String[]{null, "http://kvideo.example", origin + ":444",
                "https://kvideo.example.other.test", "https://kvideo.example@other.test/",
                "https://other.test@kvideo.example/", "javascript:alert(1)"}) {
            check(!ServerAddress.sameOrigin(origin, outside), String.valueOf(outside));
        }
        System.out.println(count + " server address cases passed");
    }
}
