"""Add paired-language metadata and content hashes to the six rendered pages."""
from pathlib import Path
import os, json, re, hashlib
from html import escape, unescape
from xml.etree.ElementTree import Element, SubElement, ElementTree, register_namespace
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/os.environ.get('QUARTO_PROJECT_OUTPUT_DIR','_site')
BASE='https://hiroki-funata.github.io/'
PAGES=['index.html','research.html','publications.html','en/index.html','en/research.html','en/publications.html']
def url(path):
    return BASE + (path[:-10] if path.endswith('index.html') else path)
def version(path):
    return hashlib.sha256((OUT/path).read_bytes()).hexdigest()[:12]
for path in PAGES:
    f=OUT/path
    if not f.exists(): continue
    text=f.read_text()
    lang='en' if path.startswith('en/') else 'ja'
    jp=path.removeprefix('en/')
    en='en/'+jp
    title=unescape(re.search(r'<title>(.*?)</title>',text,re.S).group(1))
    # Quarto appends the site title even when a full page title is supplied.
    title=re.sub(r' – Hiroki Funata$', '', title)
    text=re.sub(r'<title>.*?</title>',f'<title>{escape(title)}</title>',text,flags=re.S)
    description=unescape(re.search(r'<meta name="description" content="([^"]*)"',text).group(1))
    text=re.sub(r'\n?<!-- site-metadata:start -->.*?<!-- site-metadata:end -->','',text,flags=re.S)
    text=re.sub(r'<link[^>]+rel="canonical"[^>]*>','',text)
    person={'@context':'https://schema.org','@type':'Person','@id':BASE+'#person','name':'Hiroki Funata','alternateName':'船田宙軌','url':BASE,'image':BASE+'assets/profile.jpg','sameAs':['https://orcid.org/0009-0005-1863-5869'],'jobTitle':"Master's Student (M2)",'affiliation':{'@type':'CollegeOrUniversity','name':'Kindai University','url':'https://www.kindai.ac.jp/'},'knowsAbout':['Computational chemistry','DFT','DFTB','Metal–molecule interfaces']}
    tags=['<!-- site-metadata:start -->',f'<link rel="canonical" href="{url(path)}">']
    for language,page in [('ja',jp),('en',en),('x-default',jp)]:
        tags.append(f'<link rel="alternate" hreflang="{language}" href="{url(page)}">')
    for key,value in {'og:type':'website','og:title':title,'og:description':description,'og:url':url(path),'og:site_name':'Hiroki Funata','og:locale':'ja_JP' if lang=='ja' else 'en_US','og:locale:alternate':'en_US' if lang=='ja' else 'ja_JP','og:image':BASE+'assets/social-card.png','og:image:width':'1200','og:image:height':'630','og:image:alt':'Hiroki Funata — Computational Chemistry, DFT / DFTB'}.items():
        tags.append(f'<meta property="{key}" content="{escape(value,quote=True)}">')
    for key,value in {'twitter:card':'summary_large_image','twitter:title':title,'twitter:description':description,'twitter:image':BASE+'assets/social-card.png','twitter:image:alt':'Hiroki Funata — Computational Chemistry, DFT / DFTB'}.items():
        tags.append(f'<meta name="{key}" content="{escape(value,quote=True)}">')
    tags.append('<script type="application/ld+json">'+json.dumps(person,ensure_ascii=False).replace('<','\\u003c')+'</script>')
    prefix='../' if lang=='en' else ''
    tags.append(f'<script defer src="{prefix}assets/contact.js?v={version("assets/contact.js")}"></script>')
    tags.append('<!-- site-metadata:end -->')
    text=text.replace('</head>','\n'+'\n'.join(tags)+'\n</head>')
    text=re.sub(r'(href="(?:\.\./)?assets/styles-v2\.css)(?:\?[^\"]*)?(\")',lambda m:m[1]+'?v='+version('assets/styles-v2.css')+m[2],text)
    f.write_text(text)
NS='http://www.sitemaps.org/schemas/sitemap/0.9'; X='http://www.w3.org/1999/xhtml'
register_namespace('',NS); register_namespace('xhtml',X)
sitemap=Element('{'+NS+'}urlset')
for path in PAGES:
    item=SubElement(sitemap,'{'+NS+'}url'); SubElement(item,'{'+NS+'}loc').text=url(path)
    jp=path.removeprefix('en/')
    for language,p in [('ja',jp),('en','en/'+jp),('x-default',jp)]:
        SubElement(item,'{'+X+'}link',{'rel':'alternate','hreflang':language,'href':url(p)})
ElementTree(sitemap).write(OUT/'sitemap.xml',encoding='utf-8',xml_declaration=True)
print('Updated canonical, hreflang, Person, sharing metadata, sitemap and asset versions.')
