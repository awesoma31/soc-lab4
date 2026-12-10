import os
import re
import subprocess

ip_dir = os.path.join(os.path.dirname(os.path.abspath(__file__)), "matmul", "solution4_axi", "impl", "ip")
script = os.path.join(ip_dir, "run_ippack.tcl")

text = open(script, encoding="utf-8").read()
text = re.sub(r'set Revision\s+"\d+"', 'set Revision    "2112310000"', text)
open(script, "w", encoding="utf-8").write(text)

env = dict(os.environ)
env.pop("NoDefaultCurrentDirectoryInExePath", None)
vivado = r"C:\Xilinx\Vivado\2019.1\bin\vivado.bat"
subprocess.run([vivado, "-mode", "batch", "-notrace", "-source", "run_ippack.tcl"],
               cwd=ip_dir, env=env, check=True, shell=True)

zips = [f for f in os.listdir(ip_dir) if f.endswith(".zip")]
print("IP archive:", zips if zips else "not created")
