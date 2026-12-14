"""Prepare RepDB free in-app assets only. https://repdb.co"""
import json
from pathlib import Path
from tempfile import TemporaryDirectory
from urllib.request import urlretrieve
from zipfile import ZipFile
import sys

revision = '240f80216db18050f19d9cd8402ca126476d2b96'
folder = Path(__file__).resolve().parents[1] / 'assets' / 'repdb'
folder.mkdir(parents=True, exist_ok=True)
groups = dict(full_body='Cuerpo completo', chest='Pecho', core='Abdomen',
              lower_legs='Pantorrillas', upper_arms='Brazos', upper_legs='Piernas',
              shoulders='Hombros', lower_arms='Antebrazos', back='Espalda')
featured = ['bodyweight-squat', 'bicep-curl', 'push-up', 'pull-up', 'dips', 'squat']
with TemporaryDirectory() as temp:
    archive = Path(temp) / 'source.zip'
    if len(sys.argv)>1:
        archive = Path(sys.argv[1])
    else:
        urlretrieve(f'https://codeload.github.com/RepDB/exercise-dataset/zip/{revision}', archive)
    with ZipFile(archive) as source:
        root = f'exercise-dataset-{revision}/'
        entries = json.loads(source.read(root+'exercises.json'))['exercises']
        rows = []
        for item in entries:
            images = []
            for path in item['images']['flat'].values():
                name = Path(path).name
                (folder/name).write_bytes(source.read(root+path))
                images.append(name)
            equipment = item.get('equipment')
            cal = (item['is_bodyweight'] and item['category'] != 'stretching') or equipment in ('pull_up_bar','rings','dip_station')
            rows.append(dict(id=item['id'], name=item['name_es'], group=groups[item['body_part']],
                             steps=item['instructions_es'], images=images, cal=cal, gym=bool(equipment)))
        rows.sort(key=lambda r: (featured.index(r['id']) if r['id'] in featured else len(featured),r['name'].lower()))
        (folder/'index.json').write_text(json.dumps(rows,ensure_ascii=False), encoding='utf8')
        print(len(rows), 'ejercicios',sum(r['cal'] for r in rows),'calistenia',sum(r['gym'] for r in rows),'con equipo')
