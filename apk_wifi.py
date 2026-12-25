"""apk_wifi.py [codice] : link usa e getta per scaricare l'APK dal telefono, solo nella rete di casa.
Offre una copia temporanea di quel solo file a un indirizzo con un codice casuale; ogni altra richiesta riceve 404.
Finito il primo download completo elimina la copia e spegne il link; se nessuno scarica, lo fa dopo 3 ore.
L'originale in build/android non viene toccato."""
import glob, http.server, os, re, secrets, shutil, socket, sys, tempfile, threading, time

QUI = os.path.dirname(os.path.abspath(__file__))
APK = os.path.join(QUI, 'build', 'android', 'Nocthara-debug.apk')
VER = re.search(r'config/version="([^"]+)"', open(os.path.join(QUI, 'game', 'project.godot'), encoding='utf8').read()).group(1)
NOME = f'Nocthara-{VER}.apk'
PORTA = int(os.environ.get('PORTA', 8765))
CODICE = sys.argv[1] if len(sys.argv) > 1 else ''.join(secrets.choice('abcdefghkmnpqrstuvwxyz23456789') for _ in range(5))
IP = next((a for a in socket.gethostbyname_ex(socket.gethostname())[2] if a.startswith('192.168.')), None)

blocco = threading.Lock()
attivi = 0          # trasferimenti in corso
avuti = {}          # indirizzo -> tratti già consegnati
ultimo = [0.0, 0]   # quando è finito l'ultimo trasferimento, secondi da attendere prima di chiudere


def completo(tratti):
    fin = 0
    for a, b in sorted(tratti):
        if a > fin:
            return False
        fin = max(fin, b)
    return fin >= PESO


class Offerta(http.server.BaseHTTPRequestHandler):
    protocol_version = 'HTTP/1.1'

    def do_GET(self, corpo=True):
        global attivi
        self.close_connection = True
        if self.path.split('?')[0].strip('/') != CODICE:
            self.send_error(404)
            return
        a, b, stato = 0, PESO - 1, 200
        r = re.fullmatch(r'bytes=(\d+)-(\d*)', self.headers.get('Range', ''))  # ripresa o scaricamento a pezzi
        if r and int(r.group(1)) < PESO:
            a, stato = int(r.group(1)), 206
            b = min(int(r.group(2)), PESO - 1) if r.group(2) else PESO - 1
        with blocco:
            attivi += corpo
        p, pulito = a, False
        try:
            self.send_response(stato)
            self.send_header('Content-Type', 'application/vnd.android.package-archive')
            self.send_header('Content-Disposition', f'attachment; filename="{NOME}"')
            self.send_header('Content-Length', str(b - a + 1))
            self.send_header('Accept-Ranges', 'bytes')
            self.send_header('ETag', f'"{VER}-{PESO}"')
            self.send_header('Cache-Control', 'no-store')
            self.send_header('Connection', 'close')
            if stato == 206:
                self.send_header('Content-Range', f'bytes {a}-{b}/{PESO}')
            self.end_headers()
            if not corpo:
                return
            with open(COPIA, 'rb') as f:
                f.seek(a)
                while p <= b:
                    d = f.read(min(1 << 18, b - p + 1))
                    self.wfile.write(d)
                    p += len(d)
            self.connection.shutdown(socket.SHUT_WR)  # poi aspetta che il telefono chiuda: vuol dire che ha ricevuto tutto
            self.connection.settimeout(30)
            while self.connection.recv(4096):
                pass
            pulito = True
        except OSError:  # il telefono ha interrotto: potrà riprendere
            pass
        finally:
            if corpo:
                with blocco:
                    attivi -= 1
                    avuti.setdefault(self.client_address[0], []).append((a, p))
                    ultimo[:] = [time.time(), 3 if pulito else 60]
                print(time.strftime('%H:%M:%S'), self.client_address[0], f'{a / 1048576:.0f}-{p / 1048576:.0f} MB', 'finito' if pulito else 'interrotto', flush=True)

    def do_HEAD(self):
        self.do_GET(False)

    def log_message(self, *a):
        pass


if not IP:
    sys.exit('Nessuna rete di casa (192.168.x.x) trovata')
s = http.server.ThreadingHTTPServer((IP, PORTA), Offerta)
s.daemon_threads = True
for d in glob.glob(os.path.join(tempfile.gettempdir(), f'apk_wifi_{PORTA}_*')):  # copie rimaste da un arresto brusco
    shutil.rmtree(d, ignore_errors=True)
CARTELLA = tempfile.mkdtemp(prefix=f'apk_wifi_{PORTA}_')
COPIA = os.path.join(CARTELLA, NOME)
chi = None
try:
    shutil.copyfile(APK, COPIA)
    PESO = os.path.getsize(COPIA)
    threading.Thread(target=s.serve_forever, daemon=True).start()
    print(f'LINK http://{IP}:{PORTA}/{CODICE}  ({NOME}, {PESO / 1048576:.0f} MB)', flush=True)
    scade = time.time() + 3 * 3600
    while time.time() < scade and not chi:
        time.sleep(.5)
        with blocco:
            if not attivi and time.time() - ultimo[0] > ultimo[1]:
                chi = next((k for k, v in avuti.items() if completo(v)), None)
finally:
    s.shutdown()
    s.server_close()
    shutil.rmtree(CARTELLA, ignore_errors=True)
    print((f'SCARICATO da {chi}. ' if chi else 'Nessun download completo. ') + ('Copia eliminata' if not os.path.exists(COPIA) else 'COPIA ANCORA PRESENTE') + ', link spento.', flush=True)
