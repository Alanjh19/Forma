"""Bundle MarvinNazari/exercise-images (CC0) for offline use."""
import json
import sys
from pathlib import Path
from tempfile import TemporaryDirectory
from urllib.request import urlretrieve
from zipfile import ZipFile

revision = '2786aefa4b36a08faeca8114e0d1eb0af3ef6732'
tool = Path(__file__).resolve().parent
folder = tool.parent / 'assets' / 'exercises'
folder.mkdir(parents=True, exist_ok=True)
names = json.loads((tool / 'names_es.json').read_text(encoding='utf8'))
muscles = dict(glutes='Glúteos', quads='Cuádriceps', core='Abdomen',
               triceps='Tríceps', shoulders='Hombros', chest='Pecho', lats='Dorsales',
               back='Espalda', hamstrings='Isquiotibiales', biceps='Bíceps',
               obliques='Oblicuos', traps='Trapecios', calves='Pantorrillas',
               forearms='Antebrazos', lower_back='Lumbares', neck='Cuello', tibialis='Tibial')
featured = ['bodyweight-squat', 'biceps-curl', 'push-up', 'pull-up', 'dips', 'squat']
with TemporaryDirectory() as temp:
    archive = Path(temp) / 'source.zip'
    if len(sys.argv)>1:
        archive = Path(sys.argv[1])
    else:
        urlretrieve(f'https://codeload.github.com/MarvinNazari/exercise-images/zip/{revision}', archive)
    with ZipFile(archive) as source:
        root = f'exercise-images-{revision}/'
        entries = json.loads(source.read(root+'exercises.json'))['exercises']
        rows = []
        for item in entries:
            key = item['id']
            images = []
            for frame in item['frames']:
                name = f'{key}-{frame}.webp'
                (folder/name).write_bytes(source.read(root+item['images'][frame]))
                images.append(name)
            group = ' · '.join(muscles[m] for m in item['muscles']['primary'])
            cal = 'bodyweight' in item['suitableFor'] or bool(set(item['equipment']) & {'pull-up-bar','parallel-bars','parallettes'})
            rows.append(dict(id=key, name=names[key], group=group, images=images,
                             cal=cal, gym='gym' in item['suitableFor']))
        rows.sort(key=lambda r: (featured.index(r['id']) if r['id'] in featured else len(featured),r['name'].lower()))
        (folder/'index.json').write_text(json.dumps(rows,ensure_ascii=False), encoding='utf8')
