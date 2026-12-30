"""serve.py <directory> <port file> -- hands out the files of a directory on
127.0.0.1, for the checks of the installers (checks.sh, checks-windows.sh).
The port is a free one, written into the port file when the server listens. A
file <name>.500 makes a request for <name> a failure of the server. A name
without an ending (latest, SHA256SUMS-<version>) is text, as on scaly.io:
Windows PowerShell hands over the bytes of anything else as numbers."""
import functools, http.server, os, sys


class Handler(http.server.SimpleHTTPRequestHandler):
    extensions_map = dict(http.server.SimpleHTTPRequestHandler.extensions_map,
                          **{'': 'text/plain; charset=utf-8'})

    def do_GET(self):
        if os.path.exists(self.translate_path(self.path) + '.500'):
            self.send_error(500)
        else:
            super().do_GET()

    def log_message(self, *args):
        pass


server = http.server.ThreadingHTTPServer(
    ('127.0.0.1', 0), functools.partial(Handler, directory=sys.argv[1]))
with open(sys.argv[2] + '.new', 'w') as f:
    f.write(str(server.server_address[1]))
os.replace(sys.argv[2] + '.new', sys.argv[2])
server.serve_forever()
