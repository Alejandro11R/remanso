#!/usr/bin/env python3
"""El puente de los menús (menu-remanso.py) contra un Quickshell y un rofi de mentira, y los datos del lanzador
(lanzador-datos.py). Nada toca la sesión real."""
import json
import os
import signal
import subprocess
import sys
import tempfile
import time
import unittest
from pathlib import Path

US = Path(__file__).resolve().parent.parent / "config/hypr/UserScripts"
PUENTE = US / "menu-remanso.py"

# Un qs que se conecta al socket, guarda lo que le llega y contesta lo que diga $HOME/responde
QS = """#!/usr/bin/env python3
import json, os, socket, sys, time
h = os.environ["HOME"]
with open(h + "/qs-veces", "a") as f: f.write(" ".join(sys.argv[1:]) + "\\n")
modo = open(h + "/modo").read().strip() if os.path.exists(h + "/modo") else ""
if modo == "no-abre": sys.exit(1)
if "ipc" in sys.argv:
    if modo == "ipc-falla": sys.exit(1)
    ruta = sys.argv[sys.argv.index("menu") + 1]
else: ruta = os.environ["ALEJO_MENU"]
m = os.umask(0); os.umask(m); open(h + "/mascara", "w").write(oct(m))
open(h + "/permisos", "w").write(oct(os.stat(ruta).st_mode & 0o777))
if "ipc" in sys.argv and os.fork(): os._exit(0)   # la llamada vuelve enseguida; el menú sigue en su proceso
s = socket.socket(socket.AF_UNIX); s.connect(ruta)
d = s.makefile("rb").readline(); open(h + "/datos", "wb").write(d)
if modo == "muere": sys.exit(0)
if modo == "espera":
    s.recv(1); open(h + "/cerrado", "w").close(); sys.exit(0)
s.sendall(open(h + "/responde", "rb").read() + b"\\n"); time.sleep(0.1)
"""
ROFI = '#!/bin/sh\nprintf "%s\\n" "$@" > "$HOME/rofi-args"; cat > "$HOME/rofi-in"; echo de-rofi; exit 10\n'


class Puente(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        h = self.h = Path(self.tmp.name)
        for d in ("bin", "run", "cfg/quickshell/alejo"):
            (h / d).mkdir(parents=True)
        self.pon("bin/qs", QS)
        self.pon("bin/rofi", ROFI)
        self.pon("bin/pkill", '#!/bin/sh\nexit 1\n')
        self.pon("bin/hyprctl", "#!/bin/sh\necho '[{\"name\":\"DP-1\",\"focused\":true}]'\n")
        self.env = {"HOME": str(h), "XDG_CONFIG_HOME": str(h / "cfg"), "XDG_RUNTIME_DIR": str(h / "run"),
                    "PATH": f"{h}/bin:/usr/bin:/bin", "LANG": "C.UTF-8", "REMANSO_MENU_ESPERA": "1.5", "PROC": str(h / "proc")}

    def tearDown(self):
        self.tmp.cleanup()

    def pon(self, ruta, texto):
        (self.h / ruta).write_text(texto)
        (self.h / ruta).chmod(0o755)

    def abre(self, *args, entrada=b"uno\ndos\ntres\n", responde=None, modo=""):
        (self.h / "modo").write_text(modo)
        (self.h / "responde").write_text(json.dumps(responde or {"codigo": 1, "fila": -1, "texto": ""}))
        p = subprocess.Popen([sys.executable, PUENTE, "-i", "-dmenu", *args], env=self.env, stdin=subprocess.PIPE,
                             stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        p.stdin.write(entrada)
        p.stdin.close()
        p.stdin = None
        return p

    def corre(self, *args, **k):
        p = self.abre(*args, **k)
        fuera, self.err = p.communicate(timeout=10)
        return p.returncode, fuera

    def hasta(self, ruta):
        for _ in range(100):
            if (self.h / ruta).exists():
                return True
            time.sleep(0.05)
        return False

    def vivo(self):
        """Un /proc de mentira donde el agua ya corre"""
        (self.h / "proc/42").mkdir(parents=True)
        (self.h / "proc/42/cmdline").write_bytes(f"qs\0-p\0{self.h}/cfg/quickshell/alejo/agua.qml\0".encode())

    def datos(self):
        return json.loads((self.h / "datos").read_bytes())

    def test_lo_que_recibe_el_menu(self):
        self.corre("-p", "emojis", "-config", "x.rasi", "-theme-str", 'entry { placeholder: "Buscar «a»…"; }', "-no-custom",
                   "-mesg", "a &amp; b &lt;c>", "-selected-row", "2", "-kb-custom-1", "Control-Delete", "-kb-custom-2", "Alt-Delete",
                   entrada="🌊\0meta\x1fmar ola\nDós ñu\0icon\x1f/x/a.png\x1fmeta\x1fm\n".encode())
        d = self.datos()
        self.assertEqual((d["nombre"], d["pregunta"], d["mensaje"]), ("emojis", "Buscar «a»…", "a & b <c>"))
        self.assertEqual((d["libre"], d["sel"], d["mono"]), (False, 2, False))
        self.assertEqual(d["teclas"], {"Control-Delete": 10, "Alt-Delete": 11})
        self.assertEqual(d["filas"], [{"t": "🌊", "icono": "", "clave": "🌊 mar ola"}, {"t": "Dós ñu", "icono": "/x/a.png", "clave": "dos nu m"}])

    def test_elegir_devuelve_el_texto_tal_cual(self):
        raros = ['a "b" \'c\' & <d> \\n $HOME', "  espacios  ", "🎨 niña\tcon tab", ""]
        for i, r in enumerate(raros):
            cod, fuera = self.corre("-p", "x", entrada=("\n".join(raros) + "\n").encode(), responde={"codigo": 0, "fila": i, "texto": "zz"})
            self.assertEqual((cod, fuera.decode()), (0, r + "\n"))

    def test_bytes_que_no_son_texto(self):
        cod, fuera = self.corre("-p", "x", entrada=b"ma\xfflo\nb\n", responde={"codigo": 0, "fila": 0, "texto": ""})
        self.assertEqual((cod, fuera), (0, b"ma\xfflo\n"))

    def test_indice_y_teclas_propias(self):
        self.assertEqual(self.corre("-p", "x", "-format", "i", responde={"codigo": 10, "fila": 1, "texto": ""}), (10, b"1\n"))
        self.assertEqual(self.corre("-p", "x", "-format", "i", responde={"codigo": 11, "fila": -1, "texto": ""}), (11, b"-1\n"))

    def test_texto_libre(self):
        r = {"codigo": 0, "fila": -1, "texto": "2+2"}
        self.assertEqual(self.corre("-p", "x", entrada=b"", responde=r), (0, b"2+2\n"))
        self.assertTrue(self.datos()["libre"])
        self.assertEqual(self.corre("-p", "x", "-no-custom", responde=r), (1, b""))

    def test_cancelar_no_escribe_nada(self):
        self.assertEqual(self.corre("-p", "x"), (1, b""))

    def test_socket_privado_y_sin_restos(self):
        self.corre("-p", "x")
        self.assertEqual((self.h / "permisos").read_text(), "0o600")
        self.assertEqual(list((self.h / "run").glob("*.sock")), [])
        m = os.umask(0)
        os.umask(m)
        self.assertEqual((self.h / "mascara").read_text(), oct(m))

    def test_si_quickshell_se_cae_es_cancelar(self):
        self.assertEqual(self.corre("-p", "x", modo="muere"), (1, b""))

    def test_matar_el_guion_cierra_el_menu(self):
        p = self.abre("-p", "x", modo="espera")
        self.assertTrue(self.hasta("datos"))
        p.send_signal(signal.SIGTERM)
        p.communicate(timeout=5)
        self.assertEqual(p.returncode, 1)
        self.assertTrue(self.hasta("cerrado"))

    def test_repetir_el_atajo_lo_cierra(self):
        a = self.abre("-p", "emojis", modo="espera")
        self.assertTrue(self.hasta("datos"))
        b = self.abre("-p", "emojis", modo="espera")
        for p in (a, b):
            p.communicate(timeout=5)
            self.assertEqual(p.returncode, 1)
        self.assertEqual(len((self.h / "qs-veces").read_text().splitlines()), 1)

    def test_otro_menu_reemplaza_al_abierto(self):
        a = self.abre("-p", "emojis", modo="espera")
        self.assertTrue(self.hasta("datos"))
        r = self.corre("-p", "ajustes", responde={"codigo": 0, "fila": 0, "texto": ""})
        a.communicate(timeout=5)
        self.assertEqual((a.returncode, r), (1, (0, b"uno\n")))

    def test_usa_el_proceso_abierto(self):
        self.vivo()
        self.corre("-p", "x")
        veces = (self.h / "qs-veces").read_text().splitlines()
        self.assertEqual(len(veces), 1)
        self.assertRegex(veces[0], r"ipc call alejo menu \S+\.sock DP-1$")

    def test_si_el_proceso_se_estaba_cerrando_abre_otro(self):
        self.vivo()
        r = self.corre("-p", "x", modo="ipc-falla", responde={"codigo": 0, "fila": 2, "texto": ""})
        self.assertEqual(r, (0, b"tres\n"))

    def test_sin_quickshell_abre_rofi_con_lo_mismo(self):
        cod, fuera = self.corre("-p", "x", "-no-custom", modo="no-abre")
        self.assertEqual((cod, fuera), (10, b"de-rofi\n"))
        self.assertEqual((self.h / "rofi-in").read_bytes(), b"uno\ndos\ntres\n")
        self.assertEqual((self.h / "rofi-args").read_text().split(), ["-i", "-dmenu", "-p", "x", "-no-custom"])

    def test_opcion_desconocida(self):
        self.assertEqual(self.corre("-p", "x", "-inventada")[0], 2)
        self.assertIn(b"-inventada", self.err)


class Lanzador(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        h = self.h = Path(self.tmp.name)
        for d in ("bin", "cfg/alejodots", "mio/applications", "sis/applications/kde"):
            (h / d).mkdir(parents=True)
        (h / "bin/hyprctl").write_text('#!/bin/sh\necho \'[{"address":"0x1","mapped":true,"title":"Notas","class":"kitty","workspace":{"id":2,"name":"2"}},'
                                       '{"address":"0x2","mapped":true,"title":"","class":"x"},{"address":"0x3","mapped":true,"title":"T","workspace":{"id":-9,"name":"special:scratchpad"}}]\'\n')
        (h / "bin/hyprctl").chmod(0o755)
        self.idioma("es")
        self.env = {"HOME": str(h), "XDG_CONFIG_HOME": str(h / "cfg"), "XDG_CACHE_HOME": str(h / "cache"), "XDG_DATA_HOME": str(h / "mio"),
                    "XDG_DATA_DIRS": str(h / "sis"), "XDG_CURRENT_DESKTOP": "Hyprland", "PATH": f"{h}/bin:/usr/bin:/bin", "LANG": "C.UTF-8"}

    def tearDown(self):
        self.tmp.cleanup()

    def idioma(self, i):
        (self.h / "cfg/alejodots/language").write_text(i + "\n")

    def app(self, ruta, **k):
        k = {"Type": "Application", "Name": "App", "Exec": "app %U", **k}
        (self.h / ruta).write_text("[Desktop Entry]\n" + "".join(f"{a.replace('_es', '[es]')}={b}\n" for a, b in k.items()) + "[Desktop Action x]\nName=Otra\n")

    def corre(self, *args):
        r = subprocess.run([sys.executable, US / "lanzador-datos.py", *args], env=self.env, capture_output=True, text=True, timeout=10)
        self.assertEqual((r.returncode, r.stderr), (0, ""))
        return r.stdout

    def nombres(self):
        return [a["nombre"] for a in json.loads(self.corre())["apps"]]

    def test_nombres_en_tu_idioma(self):
        self.app("sis/applications/a.desktop", Name="About", Name_es="Acerca de", Comment="Info", Comment_es="Información")
        a = json.loads(self.corre())["apps"][0]
        self.assertEqual((a["nombre"], a["desc"], a["exec"], a["id"]), ("Acerca de", "Información", "app", "a.desktop"))
        self.assertIn("About", a["busca"])
        self.app("sis/applications/a.desktop", Name="About", **{"Name[es_ES]": "De España"})
        self.assertEqual(self.nombres(), ["De España"])
        self.idioma("en")
        self.assertEqual(self.nombres(), ["About"])

    def test_las_que_no_van(self):
        self.app("sis/applications/a.desktop", Name="Oculta por ti")
        self.app("mio/applications/a.desktop", Name="Oculta por ti", NoDisplay="true")
        self.app("sis/applications/b.desktop", Name="Falta", TryExec="no-existe-esto")
        self.app("sis/applications/c.desktop", Name="Solo KDE", OnlyShowIn="KDE;")
        self.app("sis/applications/d.desktop", Name="Aquí no", NotShowIn="Hyprland;")
        self.app("sis/applications/e.desktop", Name="Sí", TryExec="sh")
        self.app("sis/applications/kde/f.desktop", Name="Carpeta")
        (self.h / "sis/applications/g.desktop").write_bytes(b"\xff\xfe basura")
        apps = json.loads(self.corre())["apps"]
        self.assertEqual([(a["nombre"], a["id"]) for a in apps], [("Carpeta", "kde-f.desktop"), ("Sí", "e.desktop")])

    def test_las_que_mas_abres_primero(self):
        for n in ("Ábaco", "Borrador", "Cine"):
            self.app(f"sis/applications/{n}.desktop", Name=n)
        self.assertEqual(self.nombres(), ["Ábaco", "Borrador", "Cine"])
        for n in ("Cine", "Cine", "Borrador"):
            self.corre("uso", n + ".desktop")
        self.assertEqual(self.nombres(), ["Cine", "Borrador", "Ábaco"])
        for roto in ("{no es json", "[1]", '{"Cine.desktop": "x"}'):
            (self.h / "cache/alejodots/lanzador-usos.json").write_text(roto)
            self.assertEqual(self.nombres(), ["Ábaco", "Borrador", "Cine"])
            self.corre("uso", "Borrador.desktop")
            self.assertEqual(self.nombres()[0], "Borrador")

    def test_sigue_la_cuenta_de_rofi(self):
        for n in ("Ábaco", "Borrador", "Cine"):
            self.app(f"sis/applications/{n}.desktop", Name=n)
        (self.h / "cache").mkdir(exist_ok=True)
        (self.h / "cache/rofi3.druncache").write_text("5 Cine.desktop\n4 Borrador.desktop\nbasura\nx y.desktop\n\n")
        self.assertEqual(self.nombres(), ["Cine", "Borrador", "Ábaco"])
        self.corre("uso", "Borrador.desktop")
        self.corre("uso", "Borrador.desktop")
        self.assertEqual(self.nombres(), ["Borrador", "Cine", "Ábaco"])   # 6 contra 5: se conservó lo de rofi
        (self.h / "cache/rofi3.druncache").write_text("99 Ábaco.desktop\n")
        self.assertEqual(self.nombres(), ["Borrador", "Cine", "Ábaco"])   # y ya no vuelve a mirar a rofi

    def test_ventanas(self):
        v = json.loads(self.corre())["ventanas"]
        self.assertEqual([(x["titulo"], x["ws"]) for x in v], [("Notas", "2"), ("T", "scratchpad")])


if __name__ == "__main__":
    unittest.main()
