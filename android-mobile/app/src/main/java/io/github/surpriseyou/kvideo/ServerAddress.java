package io.github.surpriseyou.kvideo;

import java.net.URI;
import java.net.URISyntaxException;

final class ServerAddress {
    private ServerAddress() {}

    static String normalize(String input) {
        if (input == null) return null;
        URI uri = parseServer(input.trim());
        return uri == null || uri.getRawQuery() != null || uri.getRawFragment() != null
                ? null : uri.toASCIIString();
    }

    static boolean sameOrigin(String server, String candidate) {
        URI a = parseServer(server);
        URI b = parseServer(candidate);
        return a != null && b != null && a.getScheme().equalsIgnoreCase(b.getScheme())
                && a.getHost().equalsIgnoreCase(b.getHost()) && port(a) == port(b);
    }

    private static int port(URI uri) {
        if (uri.getPort() != -1) return uri.getPort();
        return "http".equalsIgnoreCase(uri.getScheme()) ? 80 : 443;
    }

    private static URI parseServer(String input) {
        if (input == null) return null;
        try {
            URI uri = new URI(input);
            if (uri.getHost() == null || uri.getRawUserInfo() != null
                    || port(uri) < 1 || port(uri) > 65535) return null;
            if ("https".equalsIgnoreCase(uri.getScheme())) return uri;
            // No DNS lookups or alternate IPv4 spellings for cleartext addresses.
            return "http".equalsIgnoreCase(uri.getScheme()) && isPrivateIpv4(uri.getHost()) ? uri : null;
        } catch (URISyntaxException e) {
            return null;
        }
    }

    private static boolean isPrivateIpv4(String host) {
        String[] parts = host.split("\\.", -1);
        if (parts.length != 4) return false;
        int[] octets = new int[4];
        for (int i = 0; i < parts.length; i++) {
            String part = parts[i];
            if (part.isEmpty() || part.length() > 3 || (part.length() > 1 && part.charAt(0) == '0')) {
                return false;
            }
            for (int j = 0; j < part.length(); j++) {
                char c = part.charAt(j);
                if (c < '0' || c > '9') return false;
                octets[i] = octets[i] * 10 + (c - '0');
            }
            if (octets[i] > 255) return false;
        }
        return octets[0] == 10 || (octets[0] == 192 && octets[1] == 168)
                || (octets[0] == 172 && octets[1] >= 16 && octets[1] <= 31);
    }
}
