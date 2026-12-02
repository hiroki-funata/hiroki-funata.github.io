"""Generate bilingual, static publication includes from one JSON file (stdlib only)."""
import json
import re
from pathlib import Path
from html import escape as esc
from urllib.parse import urlsplit

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / 'data/publications.json'
CATEGORY = {'presentation': ('学会発表・研究報告','Conference Presentations'), 'article': ('査読付き論文','Peer-Reviewed Articles'), 'preprint': ('プレプリント','Preprints'), 'grant': ('研究助成','Research Funding')}
TYPES = {'poster': ('ポスター発表','Poster presentation'), 'oral': ('口頭発表','Oral presentation'), 'invited': ('招待講演','Invited talk')}

def validate(d):
    assert d['schema_version'] == 1
    seen = set()
    for a in d['authors'].values():
        assert a['ja'] and a['en']
    for e in d['entries']:
        assert e['id'] not in seen, 'Duplicate entry id'
        seen.add(e['id'])
        assert re.fullmatch(r'[a-z0-9-]+', e['id'])
        assert e['category'] in CATEGORY
        assert isinstance(e['public'], bool)
        assert re.fullmatch(r'\d{4}-(0[1-9]|1[0-2])', e['date']), 'Use YYYY-MM'
        assert e['title']['ja'] and e['title']['en']
        assert all(a in d['authors'] for a in e['authors'])
        if e['category'] == 'presentation':
            assert e['presentation_type'] in TYPES
            assert e['presenter'] in d['authors']
        if e.get('doi'):
            assert re.fullmatch(r'10\.\d{4,9}/\S+',e['doi']), 'DOI must start with 10.'
        for u in e.get('urls',[]):
            assert urlsplit(u['url']).scheme == 'https'
    award_ids = {a['id'] for a in d['awards']}
    assert len(award_ids) == len(d['awards'])
    for a in d['awards']:
        assert a['presentation_id'] in seen
    for e in d['entries']:
        assert not e.get('award_id') or e['award_id'] in award_ids

def date_text(date,lang):
    y,m = date.split('-')
    return f'{y}年{int(m)}月' if lang=='ja' else f'{["January","February","March","April","May","June","July","August","September","October","November","December"][int(m)-1]} {y}'

def links(items,lang):
    return '<p class="record-links">' + ' · '.join(f'<a href="{esc(i["url"],quote=True)}">{esc(i["label"][lang])}</a>' for i in items) + '</p>' if items else ''

def generate(d,lang):
    ix = 0 if lang=='ja' else 1
    entries = sorted((e for e in d['entries'] if e['public']), key=lambda e:(e['date'],e['id']), reverse=True)
    awards = {a['id']:a for a in d['awards']}
    def author(a):
        name=esc(d['authors'][a][lang])
        return f'<strong>{name}</strong>' if a==d['self_author'] else name
    out=[]
    for cat in ['article','preprint','presentation','grant']:
        records=[e for e in entries if e['category']==cat]
        if not records: continue
        label=CATEGORY[cat][ix]
        out.append(f'<section aria-labelledby="{cat}-heading"><h2 id="{cat}-heading">{label} <span class="record-count">({len(records)})</span></h2>')
        year=None
        for e in records:
            y=e['date'][:4]
            if y!=year:
                if year: out.append('</ol>')
                out.append(f'<h3 class="record-year">{y}{"年" if lang=="ja" else ""}</h3><ol class="record-list">')
                year=y
            out.append(f'<li><article class="record" id="{e["id"]}" aria-labelledby="title-{e["id"]}"><h4 class="record-title" id="title-{e["id"]}">{esc(e["title"][lang])}</h4>')
            who=('、' if lang=='ja' else ', ').join(author(a) for a in e['authors']) if e['authors_complete'] else ('発表者：' if lang=='ja' else 'Presenter: ')+author(e['presenter'])
            out.append(f'<p class="record-authors">{who}</p>')
            out.append(f'<p class="record-venue">{esc(e.get("event",{}).get(lang, e.get("venue",{}).get(lang,"")))}</p>')
            meta=f'<time datetime="{e["date"]}">{date_text(e["date"],lang)}</time>'
            if cat=='presentation': meta+=f' <span aria-hidden="true">·</span> <span class="record-type">{TYPES[e["presentation_type"]][ix]}</span>'
            if e.get('number'): meta+=' · '+esc(e['number'])
            out.append(f'<p class="record-meta">{meta}</p>')
            if e.get('award_id'):
                out.append(f'<p class="record-award">{esc(awards[e["award_id"]]["title"][lang])}</p>')
            urls=e.get('urls',[])[:]
            if e.get('doi'): urls.append({'url':'https://doi.org/'+e['doi'],'label':{'ja':'DOI','en':'DOI'}})
            out.append(links(urls,lang))
            out.append('</article></li>')
        out.append('</ol></section>')
    visible_ids={e['id'] for e in entries}
    visible_awards=[a for a in d['awards'] if a['presentation_id'] in visible_ids]
    if visible_awards:
        out.append(f'<section aria-labelledby="awards-heading"><h2 id="awards-heading">{["受賞","Honors and Awards"][ix]} <span class="record-count">({len(visible_awards)})</span></h2><ol class="record-list">')
        for a in sorted(visible_awards,key=lambda x:x['date'],reverse=True):
            e=next(e for e in entries if e['id']==a['presentation_id'])
            out.append(f'<li><article class="record"><h3 class="record-title">{esc(a["title"][lang])}</h3><p><time datetime="{a["date"]}">{date_text(a["date"],lang)}</time></p><p>{["受賞題目：","Awarded for: "][ix]}<a href="#{e["id"]}">{esc(e["title"][lang])}</a></p>{links(a["urls"],lang)}</article></li>')
        out.append('</ol></section>')
    return '```{=html}\n'+'\n'.join(out)+'\n```\n'

if __name__=='__main__':
    data=json.loads(DATA.read_text())
    validate(data)
    (ROOT/'_includes').mkdir(exist_ok=True)
    for language in ('ja','en'):
        (ROOT/f'_includes/publications-{language}.qmd').write_text(generate(data,language))
    print('Generated Japanese and English publications from shared data.')
