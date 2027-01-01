/* orbylis-pairing-files: orbylis-pairingd runs this as the account a pairing is for, to change the SSH files in its
 * home. One request as JSON on standard input: {"op", "home", "link", …}. "make-key" prints the public key. */
using Pairing;
using OrbylisLink;

int main () {
    try {
        var text = new StringBuilder ();
        string? line;
        while ((line = stdin.read_line ()) != null) {
            text.append (line).append_c ('\n');
        }
        var request = parse_object (text.str);
        var home = str (request, "home");
        var link = str (request, "link");
        if (!Path.is_absolute (home)) {
            throw new LinkError.INVALID ("No home folder");
        }
        // Never as root: that is the whole point
        if (Posix.geteuid () == 0) {
            throw new LinkError.REFUSED ("Not to be run as root");
        }
        switch (str (request, "op")) {
            case "make-key":
                print ("%s\n", SshFiles.make_key (home, link));
                break;
            case "install":
                try {
                    SshFiles.allow (home, link, str (request, "peer-key"));
                    SshFiles.trust_host (home, link, str (request, "alias"), strings (request, "host-keys"));
                    SshFiles.name_host (home, link, str (request, "alias"), str (request, "host-name"),
                                        str (request, "peer-account"));
                } catch (GLib.Error e) {
                    SshFiles.remove (home, link);
                    throw e;
                }
                break;
            case "remove":
                SshFiles.remove (home, link);
                break;
            default:
                throw new LinkError.INVALID ("Unknown request");
        }
        return 0;
    } catch (GLib.Error e) {
        printerr ("%s\n", e.message);
        return 1;
    }
}
