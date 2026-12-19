from pathlib import Path
from base64 import b64encode
p=Path(__file__).parent
s=(p/'template.html').read_text()
for name in ['mint','jk','work','maid']:
 s=s.replace('@'+name,'data:image/jpeg;base64,'+b64encode((p/(name+'.jpg')).read_bytes()).decode())
(p.parent/"public-xiaoyuan").mkdir(exist_ok=True)
(p.parent/'public-xiaoyuan/index.html').write_text(s)
