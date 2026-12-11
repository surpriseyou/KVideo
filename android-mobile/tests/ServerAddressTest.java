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
