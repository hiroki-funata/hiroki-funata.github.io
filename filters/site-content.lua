-- All page content is read during the usual `quarto render`.
-- No files are written and no pre/post-render commands are required.
local root=quarto.project.directory
local data={}
for _,name in ipairs({'profile','home','research','contact','site','profile_rows','publications'}) do
  local f,err=io.open(root..'/data/'..name..'.json','r')
  if not f then error('data/'..name..'.json: '..tostring(err),0) end
  local text=f:read('*a');f:close()
  local ok,value=pcall(quarto.json.decode,text)
  if not ok then error('data/'..name..'.json: JSONの括弧・カンマ・引用符を確認してください。\n'..tostring(value),0) end
  data[name]=value
end
local function esc(value)
  return (tostring(value or ''):gsub('&','&amp;'):gsub('<','&lt;'):gsub('>','&gt;'):gsub('"','&quot;'))
end
local function resolve(path,lang,depth)
  depth=depth or 0
  if depth>10 then error('循環参照を確認してください: '..path,0) end
  local v=data
  for part in path:gmatch('[^.]+') do
    if type(v)~='table' or v[tonumber(part) or part]==nil then error('データ項目がありません: '..path,0) end
    v=v[tonumber(part) or part]
  end
  if type(v)=='table' and (v.ja~=nil or v.en~=nil) then
    if v[lang]==nil then error(path..'.'..lang..' がありません',0) end
    v=v[lang]
  end
  if type(v)=='string' then
    return (v:gsub('%${([%w_.]+)}',function(ref)
      local value=resolve(ref,lang,depth+1)
      if type(value)~='string' then error('参照先は文字列で指定してください: '..ref,0) end
      return value
    end))
  end
  return v
end
local function str(path,lang)
  local v=resolve(path,lang)
  if type(v)~='string' then error(path..': 文字列が必要です',0) end
  return esc(v)
end
local function asset(path,prefix)
  if type(path)~='string' or not path:match('^assets/') or path:find('%.%.',1) then error('画像パスはassets/から指定してください',0) end
  local f=io.open(root..'/'..path,'rb');if not f then error('画像が見つかりません: '..path,0) end;f:close()
  return prefix..path
end
local function anchor(url,label,extra)
  if type(url)~='string' or url:match('^%s*$') then return label end
  local attributes=extra or ''
  if url:match('^https?://') then
    attributes=attributes..' target="_blank" rel="noopener noreferrer"'
  end
  return '<a href="'..esc(url)..'"'..attributes..'>'..label..'</a>'
end

function Pandoc(doc)
  local lang=pandoc.utils.stringify(doc.meta.lang or 'ja')
  local page=pandoc.utils.stringify(doc.meta['site-page'])
  if lang~='ja' and lang~='en' then error('lang must be ja or en',0) end
  if not data.site.pages[page] then error('site-page must be home, research or publications',0) end
  local prefix=lang=='en' and '../' or ''
  local filename=page=='home' and 'index.html' or page..'.html'
  local other=lang=='ja' and 'en' or 'ja'
  local alternate=(lang=='ja' and 'en/' or '../')..filename
  local langlabel=lang=='ja' and 'EN' or '日本語'
  local t=function(path) return str(path,lang) end
  local val=function(path) return resolve(path,lang) end
  local base=pandoc.utils.stringify(doc.meta.website and doc.meta.website['site-url'] or '')
  if base=='' then
    local f=assert(io.open(root..'/_quarto.yml','r'));local config=f:read('*a');f:close()
    base=config:match('site%-url:%s*([^\n]+)') or ''
    base=base:gsub('^%s*["\']',''):gsub('["\']%s*$',''):gsub('%s+$','')
  end
  if not base:match('^https://') then error('_quarto.ymlのwebsite.site-urlを確認してください',0) end
  base=base:gsub('/+$','')..'/'
  local function pageurl(language)
    return base..(language=='en' and 'en/' or '')..(page=='home' and '' or filename)
  end
  local title=val('site.pages.'..page..'.title')
  local description=val('site.pages.'..page..'.description')
  doc.meta.pagetitle=pandoc.MetaString(title)
  doc.meta.description=pandoc.MetaString(description)
  -- Render metadata here too so a profile edit updates structured data and sharing tags.
  local head={'<link rel="canonical" href="'..pageurl(lang)..'">'}
  for _,l in ipairs({'ja','en','x-default'}) do table.insert(head,'<link rel="alternate" hreflang="'..l..'" href="'..pageurl(l=='en' and 'en' or 'ja')..'">') end
  local person={['@context']='https://schema.org',['@type']='Person',name=resolve('profile.name','en'),alternateName=resolve('profile.name','ja'),url=base,image=base..data.profile.photo.path,jobTitle=resolve('profile.status','en'),sameAs={'https://orcid.org/'..data.profile.orcid},affiliation={['@type']='CollegeOrUniversity',name=resolve('profile.university.name','en'),url=data.profile.university.url}}
  table.insert(head,'<script type="application/ld+json">'..quarto.json.encode(person):gsub('<','\\u003c')..'</script>')
  local og={['og:type']='website',['og:title']=title,['og:description']=description,['og:url']=pageurl(lang),['og:image']=base..data.site.sharing_image,['og:locale']=lang=='ja' and 'ja_JP' or 'en_US'}
  for _,key in ipairs({'og:type','og:title','og:description','og:url','og:image','og:locale'}) do table.insert(head,'<meta property="'..key..'" content="'..esc(og[key])..'">') end
  table.insert(head,'<meta name="twitter:card" content="summary_large_image">')
  table.insert(head,'<meta name="twitter:title" content="'..esc(title)..'">')
  table.insert(head,'<meta name="twitter:description" content="'..esc(description)..'">')
  table.insert(head,'<meta name="twitter:image" content="'..esc(base..data.site.sharing_image)..'">')
  table.insert(head,'<script defer src="'..prefix..'assets/contact.js"></script>')
  local existing=doc.meta['header-includes']
  local headers=pandoc.MetaList({})
  if existing then
    if pandoc.utils.type(existing)=='List' then
      for _,entry in ipairs(existing) do headers:insert(entry) end
    else headers:insert(existing) end
  end
  headers:insert(pandoc.MetaBlocks({pandoc.RawBlock('html',table.concat(head,'\n'))}))
  doc.meta['header-includes']=headers
  local out={}
  local add=function(s) table.insert(out,s) end
  add(anchor('#main-content',t('site.skip_link'),' class="skip-link"'))
  add('<header class="site-header">'..anchor('./',str('profile.name','en')..'<span lang="ja">'..str('profile.name','ja')..'</span>',' class="wordmark"')..'<nav aria-label="'..t('site.navigation.label')..'">')
  for _,key in ipairs({'home','research','publications','contact'}) do
    local href=key=='home' and 'index.html' or key=='contact' and 'index.html#contact' or key..'.html'
    add(anchor(href,t('site.navigation.'..key),key==page and ' aria-current="page"' or ''))
  end
  add(anchor(alternate,langlabel,' class="language" lang="'..other..'" hreflang="'..other..'"')..'</nav></header><main>')
  if page=='home' then
    add('<div class="hero" id="main-content"><div class="hero-copy"><p><span class="eyebrow">'..t('home.eyebrow')..'</span></p>')
    local lines=val('home.headline');local safe={};for _,line in ipairs(lines) do table.insert(safe,esc(line)) end
    add('<h1 class="hero-title">'..table.concat(safe,'<br>')..'</h1><p><span class="person-name">'..t('profile.name')..'</span><br><span class="roman-name" lang="'..other..'">'..str('profile.name',other)..'</span></p>')
    add('<p>'..t('home.subtitle')..'</p><p>'..anchor('research.html',t('home.buttons.research'),' class="button"')..' '..anchor('#contact',t('home.buttons.contact'),' class="text-link"')..'</p></div>')
    add('<div class="hero-visual"><img class="molecule-image" src="'..asset(data.home.illustration.path,prefix)..'" alt="'..t('home.illustration.alt')..'"><p><span class="figure-label">'..t('home.illustration.label')..'</span></p></div></div>')
    add('<div class="methods-strip"><p>'..t('home.methods_strip')..'</p></div>')
    -- Derive the latest publication news from the same data as the bilingual records.
    local recent={}
    for _,entry in ipairs(data.publications.entries or {}) do
      if entry.public==true and entry.category=='article' then table.insert(recent,entry) end
    end
    table.sort(recent,function(a,b)
      local ad,bd=a.published_on or a.date,b.published_on or b.date
      return ad==bd and a.id>b.id or ad>bd
    end)
    if #recent>0 then
      add('<section class="content-section" id="news" aria-labelledby="news-heading"><div class="section-heading"><h2 id="news-heading">'..(lang=='ja' and '最新情報' or 'Latest News')..'</h2></div><div class="section-body">')
      for i=1,math.min(3,#recent) do
        local e=recent[i]
        local date=e.published_on or e.date
        local shown=date
        if lang=='ja' then
          local y,m,d=date:match('^(%d%d%d%d)%-(%d%d)%-(%d%d)$')
          if y then shown=y..'年'..tonumber(m)..'月'..tonumber(d)..'日'
          else y,m=date:match('^(%d%d%d%d)%-(%d%d)$');if y then shown=y..'年'..tonumber(m)..'月' end end
        end
        local venue=(e.venue or {})[lang] or ''
        add('<article class="record"><p class="small-note"><time datetime="'..esc(date)..'">'..esc(shown)..'</time> · '..(lang=='ja' and '共著論文掲載' or 'Co-authored article published')..'</p>')
        add('<h3>'..anchor('publications.html#'..e.id,esc(e.title[lang]))..'</h3>')
        add('<p>'..esc(venue)..'</p>')
        if type(e.doi)=='string' then add('<p>'..anchor('https://doi.org/'..e.doi,lang=='ja' and '論文を読む' or 'Read the article',' class="text-link"')..'</p>') end
        add('</article>')
      end
      add('</div></section>')
    end
    add('<section class="content-section" id="profile"><div class="section-heading"><p><span class="eyebrow">PROFILE</span></p><h2>'..t('home.profile_heading')..'</h2><div class="portrait-frame"><img src="'..asset(data.profile.photo.path,prefix)..'" loading="lazy" alt="'..t('profile.photo.alt')..'"></div></div><div class="section-body">')
    add('<div class="profile-name"><p>'..t('profile.name')..(lang=='ja' and (' <span class="roman-name">'..str('profile.name','en')..'</span>') or '')..'</p></div>')
    add('<table aria-label="'..t('home.profile_heading')..'"><tbody>')
    for i,row in ipairs(data.profile_rows) do
      local path='profile_rows.'..i
      local value=t(path..'.value')
      local url=row.url~=nil and val(path..'.url') or ''
      value=anchor(url,value)
      add('<tr><td role="rowheader">'..t(path..'.label')..'</td><td>'..value..'</td></tr>')
    end
    add('</tbody></table></div></section>')
    local email=data.contact.email
    if type(email.user)~='string' or type(email.domain)~='string' or email.user:find('@',1,true) or email.domain:find('@',1,true) then error('contact.json: email.userとdomainは@で分けてください',0) end
    add('<section class="contact-section" id="contact"><div class="contact-inner"><p><span class="eyebrow">CONTACT</span></p><h2>'..t('contact.heading')..'</h2><p>'..t('contact.intro')..'</p><p><span data-contact-email data-user="'..esc(email.user)..'" data-domain="'..esc(email.domain)..'">'..esc(email.user..email.fallback_separator..email.domain)..'</span></p></div></section>')
  else
    add('<div class="page-intro" id="main-content"><p><span class="eyebrow">'..(page=='research' and 'RESEARCH' or 'PUBLICATIONS')..'</span></p><h1>'..t('site.pages.'..page..'.heading')..'</h1>')
    if page=='research' then add('<p>'..t('research.intro')..'</p>') end
    add('</div>')
    if page=='research' then
      add('<section class="content-section" id="research"><div class="section-heading"><p><span class="eyebrow">RESEARCH</span></p><h2>'..t('research.section_heading')..'</h2></div><div class="section-body"><p><span class="lead">'..t('research.lead')..'</span></p><p>'..t('research.overview')..'</p>')
      for i,_ in ipairs(data.research.topics) do add('<div class="research-row"><h3>'..t('research.topics.'..i..'.title')..'</h3><p>'..t('research.topics.'..i..'.text')..'</p></div>') end
      add('<p>'..anchor('publications.html',t('research.publications_link'),' class="text-link"')..'</p></div></section>')
      add('<section class="content-section" id="tools"><div class="section-heading"><p><span class="eyebrow">TOOLS</span></p><h2>'..t('research.tools_heading')..'</h2></div><div class="section-body"><p>'..t('research.tools_intro')..'</p><ul>')
      for i,group in ipairs(data.research.tools) do
        local safe={};for _,name in ipairs(group.items) do table.insert(safe,esc(name)) end
        add('<li><strong>'..t('research.tools.'..i..'.label')..(lang=='ja' and '：' or ': ')..'</strong>'..table.concat(safe,lang=='ja' and '、' or ', ')..'</li>')
      end
      add('</ul><p>'..t('research.tools_note')..'</p></div></section>')
    end
  end
  doc.blocks=pandoc.List({pandoc.RawBlock('html',table.concat(out,'\n'))})
  if page=='publications' then
    doc.blocks:insert(pandoc.Div({pandoc.Div({},pandoc.Attr('',{'publications-data'},{['data-lang']=lang}))},pandoc.Attr('',{'records'})))
  end
  doc.blocks:insert(pandoc.RawBlock('html','</main><footer class="site-footer"><span>'..str('profile.name','en')..' · <span lang="ja">'..str('profile.name','ja')..'</span></span><span>'..t('site.footer')..'</span>'..anchor(alternate,lang=='ja' and 'English' or '日本語',' lang="'..other..'" hreflang="'..other..'"')..'</footer>'))
  return doc
end

