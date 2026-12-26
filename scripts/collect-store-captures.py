"""Collect a complete native XCTest session for each storefront language."""
import json
import shutil
from pathlib import Path

out = Path('artifacts/global-captures')
out.mkdir(exist_ok=True)
locales = json.loads(Path('marketing/store-localizations.json').read_bytes())
languages = {'nb' if k == 'no' else k if k.startswith('zh') else k.split('-')[0] for k in locales}
sessions = {}
for path in Path('artifacts').glob('native-run*/native-*/screenshots/manifest.json'):
    for test in json.loads(path.read_bytes()):
        grouped = {}
        for item in test['attachments']:
            name = item['suggestedHumanReadableName']
            if not name.startswith('TapLead-locale-') or item.get('isAssociatedWithFailure'):
                continue
            language, screen = name.split('_')[0][15:].rsplit('-', 1)
            grouped.setdefault(language, {})[screen] = item
        for language, images in grouped.items():
            if set(images) != {'today', 'contacts', 'card', 'editor'}:
                continue
            date = max(image['timestamp'] for image in images.values())
            if date > sessions.get(language, (0,))[0]:
                sessions[language] = date, path.parent, images

missing = languages - sessions.keys()
if missing:
    raise SystemExit(f'Missing complete native captures for {sorted(missing)}')
attachments = []
for language in sorted(languages):
    _, folder, images = sessions[language]
    for item in images.values():
        file = item['exportedFileName']
        assert Path(file).name == file and file.endswith('.png')
        shutil.copyfile(folder / file, out / file)
        attachments.append(item)
(out / 'manifest.json').write_text(json.dumps([{'attachments': attachments}]), encoding='utf8')
print(f'Collected {len(attachments)} screenshots in {len(languages)} languages')
