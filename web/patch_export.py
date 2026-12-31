"""Small touch-friendly enhancement to the engine's own single-threaded shell."""
from pathlib import Path
p=Path("build/web/index.html")
s=p.read_text()
style="""<style>
html, body { margin:0; height:100%; width:100%; background:#0b171a; overflow:hidden; overscroll-behavior:none; }
#canvas { touch-action:none; -webkit-user-select:none; user-select:none; -webkit-touch-callout:none; }
#rotate-tip { display:none; position:fixed; z-index:100; inset:0; background:#0e1c20; color:#e7dfcd; font:18px system-ui; align-items:center; justify-content:center; text-align:center; padding:28px; pointer-events:none; }
@media (orientation:portrait) and (pointer:coarse) {#rotate-tip {display:flex;}}
</style>"""
s=s.replace("</head>",style+"</head>",1)
s=s.replace("</body>","<div id='rotate-tip'>Rotate your device to landscape to play Echoes of Oblivion.</div></body>",1)
p.write_text(s)
Path("build/web/.nojekyll").touch()
