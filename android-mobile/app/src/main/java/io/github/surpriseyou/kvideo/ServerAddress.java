package io.github.surpriseyou.kvideo;

import java.net.URI;
import java.net.URISyntaxException;

final class ServerAddress {
    private ServerAddress() {}

    static String normalize(String input) {
        if (input == null) return null;
        URI uri = parseHttps(input.trim());
        return uri == null || uri.getRawQuery() != null || uri.getRawFragment() != null
                ? null : uri.toASCIIString();
    }

    static boolean sameOrigin(String server, String candidate) {
        URI a = parseHttps(server);
        URI b = parseHttps(candidate);
        return a != null && b != null && a.getHost().equalsIgnoreCase(b.getHost())
                && port(a) == port(b);
    }

    private static int port(URI uri) {
        return uri.getPort() == -1 ? 443 : uri.getPort();
    }

    private static URI parseHttps(String input) {
        if (input == null) return null;
        try {
            URI uri = new URI(input);
            if (!"https".equalsIgnoreCase(uri.getScheme()) || uri.getHost() == null
                    || uri.getRawUserInfo() != null || port(uri) < 1 || port(uri) > 65535) return null;
            return uri;
        } catch (URISyntaxException e) {
            return null;
        }
    }
}
