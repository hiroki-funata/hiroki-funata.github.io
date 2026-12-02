"""Offline checks for all six pages, data parity, links, metadata and contact privacy."""
from pathlib import Path
from html.parser import HTMLParser
from urllib.parse import urlsplit,unquote
import json, re, xml.etree.ElementTree as ET
from generate_publications import ROOT,validate,generate
OUT=ROOT/'_site'
class Page(HTMLParser):
    def __init__(self,text):
        super().__init__();self.ids=set();self.links=[];self.images=[];self.meta={};self.canonical=[];self.alternates={};self.scripts=[];self.h1=0;self.lang=None;self.feed(text)
    def handle_starttag(self,tag,attrs):
        a=dict(attrs)
        if 'id' in a:
            assert a['id'] not in self.ids, 'Duplicate ID: '+a['id']
            self.ids.add(a['id'])
        if tag=='html':self.lang=a.get('lang')
        if tag=='h1':self.h1+=1
        if tag=='a' and 'href' in a:self.links.append(a['href'])
        if tag=='img':self.images.append(a);self.links.append(a['src'])
        if tag=='script' and 'src' in a:self.links.append(a['src']);self.scripts.append(a['src'])
        if tag=='meta':self.meta[a.get('name',a.get('property'))]=a.get('content')
        if tag=='link':
            if a.get('rel')=='stylesheet':self.links.append(a['href'])
            if a.get('rel')=='canonical':self.canonical.append(a['href'])
            if a.get('rel')=='alternate':self.alternates[a['hreflang']]=a['href']

def main():
    d=json.loads((ROOT/'data/publications.json').read_text());validate(d)
    expected={e['id'] for e in d['entries'] if e['public']}
    files=['index.html','research.html','publications.html','en/index.html','en/research.html','en/publications.html']
    pages={p:Page((OUT/p).read_text()) for p in files}
    for path,p in pages.items():
        text=(OUT/path).read_text()
        assert p.h1==1,(path,'h1')
        assert p.lang==('en' if path.startswith('en/') else 'ja')
        assert len(p.canonical)==1
        assert set(p.alternates)=={'ja','en','x-default'}
        assert p.meta.get('description') and p.meta.get('og:image')
        assert p.meta.get('google-site-verification')=='J5LaBwnTCi2o_IO7_iMhR7xUYM0ygCJbGZ9vwRK4yK8'
        assert 'application/ld+json' in text
        assert 'funatahiroki'+'@'+'gmail.com' not in text
        assert len([s for s in p.scripts if 'contact.js?v=' in s])==1
        for image in p.images: assert 'alt' in image and image['alt'].strip(),(path,image)
        for href in p.links:
            u=urlsplit(href)
            if u.scheme or u.netloc:continue
            target=(OUT/path).parent/unquote(u.path) if u.path else OUT/path
            if target.is_dir():target=target/'index.html'
            target=target.resolve()
            assert target.is_relative_to(OUT.resolve())
            assert target.exists(),(path,href,'missing file')
            if u.fragment:
                dest=Page(target.read_text())
                assert unquote(u.fragment) in dest.ids,(path,href,'missing anchor')
        if path.endswith('publications.html'):
            assert expected<=p.ids
            assert 'Shinha' not in text and '柳澤' not in text
            assert text.index('sccj-2026')<text.index('molsci-2025')
        if path.endswith('index.html'):
            assert '0009-0005-1863-5869' in text
            assert 'data-contact-email' in text and '(at)' in text
    sitemap=ET.parse(OUT/'sitemap.xml')
    assert len(sitemap.getroot())==6
    assert 'sitemap.xml' in (OUT/'robots.txt').read_text()
    # Check the generator does not publish hidden records or awards, and escapes titles.
    import copy
    test=copy.deepcopy(d)
    for e in test['entries']:e['public']=False
    assert 'record-title' not in generate(test,'ja')
    test=copy.deepcopy(d);test['entries'][0]['title']['ja']='<script>alert(1)</script>'
    assert '&lt;script&gt;' in generate(test,'ja')
    print('PASS: 6 pages; internal files/anchors, language parity, image alt, metadata, sitemap, contact fallback/privacy, hidden-record filtering and escaping.')
if __name__=='__main__':main()
