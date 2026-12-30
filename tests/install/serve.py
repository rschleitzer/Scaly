"""serve.py <directory> <port file> -- hands out the files of a directory on
127.0.0.1, for the checks of the installers (checks.sh, checks-windows.sh).
The port is a free one, written into the port file when the server listens. A
file <name>.500 makes a request for <name> a failure of the server. The type
of an answer is what scaly.io says: gzip or zip for an archive, text for all
else (latest, SHA256SUMS-<version>); with a file <name>.octets it is
application/octet-stream, of which Windows PowerShell hands over the bytes."""
import functools, http.server, os, sys


class Handler(http.server.SimpleHTTPRequestHandler):
    # not the base class's: it looks for the ending behind the last dot of a
    # path of Windows, and finds it in the name of a directory
    def guess_type(self, path):
        if os.path.exists(path + '.octets'):
            return 'application/octet-stream'
        ending = os.path.splitext(os.path.basename(path))[1]
        return {'.gz': 'application/gzip', '.zip': 'application/zip'}.get(ending, 'text/plain; charset=utf-8')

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
