/* The real host against a home with links planted in it. Needs root and a throwaway system, so it skips anywhere else:
 * tests/real-host.sh runs it in a container with an account `alex`. */
using Pairing;
using OrbylisLink;

const string CANARY = "/root/canary";
const string SECRET = "SECRET-only-root-may-read\n";
const string LINK = "0123456789abcdef";
const string PEER_KEY = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPEERKEY";

void canary_untouched () {
    string text;
    Posix.Stat info;
    try {
        FileUtils.get_contents (CANARY, out text);
    } catch (FileError e) {
        error ("%s", e.message);
    }
    assert_cmpstr (text, CompareOperator.EQ, SECRET);
    assert_cmpint (Posix.stat (CANARY, out info), CompareOperator.EQ, 0);
    assert_cmpint ((int) info.st_uid, CompareOperator.EQ, 0);
}

string shell (string command) {
    try {
        string output;
        int status;
        Process.spawn_sync (null, { "sh", "-c", command }, null, SpawnFlags.SEARCH_PATH, null, out output, null, out status);
        return output.strip ();
    } catch (SpawnError e) {
        error ("%s", e.message);
    }
}

async void attack (RealHost host) {
    string home = "/home/alex";
    var keys = new string[] { "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHOSTKEY" };

    // An ordinary home first: everything is the account's own
    try {
        var key = yield host.make_key ("alex", LINK);
        assert_true (key.has_prefix ("ssh-ed25519 "));
        yield host.install_ssh ("alex", LINK, PEER_KEY, "shed", keys, "shed.example.ts.net", "sam");
        assert_cmpstr (shell (@"find $home/.ssh ! -user alex | wc -l"), CompareOperator.EQ, "0");
        assert_cmpstr (shell (@"stat -c %a $home/.ssh/authorized_keys"), CompareOperator.EQ, "600");
        yield host.remove_ssh ("alex", LINK);
        assert_cmpstr (shell (@"grep -c PEERKEY $home/.ssh/authorized_keys || true"), CompareOperator.EQ, "0");
    } catch (GLib.Error e) {
        error ("%s", e.message);
    }

    // Files that are links to one only root may read
    foreach (var name in new string[] { "authorized_keys", "config", "config.d/orbylis-pair", "orbylis-pair/known_hosts",
                                        "orbylis-pair/" + LINK, "orbylis-pair/" + LINK + ".pub" }) {
        shell (@"rm -rf $home/.ssh; runuser -u alex -- mkdir -p $home/.ssh/config.d $home/.ssh/orbylis-pair; "
             + @"runuser -u alex -- ln -s $CANARY $home/.ssh/$name");
        try {
            yield host.make_key ("alex", LINK);
            yield host.install_ssh ("alex", LINK, PEER_KEY, "shed", keys, "shed.example.ts.net", "sam");
        } catch (GLib.Error e) {
            debug ("%s: %s", name, e.message);
        }
        canary_untouched ();
        assert_cmpstr (shell (@"grep -rs SECRET $home/.ssh | wc -l"), CompareOperator.EQ, "0");
        try {
            yield host.remove_ssh ("alex", LINK);
        } catch (GLib.Error e) {
            debug ("%s: %s", name, e.message);
        }
        canary_untouched ();
    }

    // Folders that are links into root's: nothing appears there
    foreach (var name in new string[] { ".ssh", ".ssh/orbylis-pair" }) {
        shell (@"rm -rf $home/.ssh /root/dir; mkdir -m 700 /root/dir; runuser -u alex -- mkdir -p $home/.ssh; "
             + @"rm -rf $home/$name; runuser -u alex -- ln -s /root/dir $home/$name");
        try {
            yield host.make_key ("alex", LINK);
            assert_not_reached ();
        } catch (GLib.Error e) {
            debug ("%s: %s", name, e.message);
        }
        assert_cmpstr (shell ("ls -A /root/dir | wc -l"), CompareOperator.EQ, "0");
    }

    try {
        yield host.install_ssh ("alex", LINK, PEER_KEY, "shed", keys, "shed.example.ts.net", "sam\n    ProxyCommand id");
        assert_not_reached ();
    } catch (GLib.Error e) {
        debug ("%s", e.message);
    }
}

int main (string[] args) {
    if (Posix.geteuid () != 0 || Posix.getpwnam ("alex") == null || !FileUtils.test ("/run/.containerenv", FileTest.EXISTS)) {
        print ("SKIP: needs root in a throwaway container with an account alex\n");
        return 77;
    }
    try {
        FileUtils.set_contents_full (CANARY, SECRET, -1, FileSetContentsFlags.NONE, 0600);
    } catch (FileError e) {
        error ("%s", e.message);
    }
    var host = new RealHost () { files_helper = args[1] };
    var loop = new MainLoop ();
    attack.begin (host, (o, r) => {
        attack.end (r);
        loop.quit ();
    });
    loop.run ();
    print ("PASS\n");
    return 0;
}
