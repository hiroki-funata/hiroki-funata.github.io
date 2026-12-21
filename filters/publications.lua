-- Read shared JSON during the normal Quarto render. No Python or pre/post-render.
local function esc(s)
  return tostring(s or ''):gsub('&','&amp;'):gsub('<','&lt;'):gsub('>','&gt;'):gsub('"','&quot;')
end
local function fail(message)
  error('data/publications.json: '..message,0)
end
local function load_data()
  local file=assert(io.open(quarto.project.directory..'/data/publications.json','r'))
  local text=file:read('*a');file:close()
  local ok,data=pcall(quarto.json.decode,text)
  if not ok then fail('JSONを読み込めません。括弧・カンマ・引用符を確認してください。 / Check JSON brackets, commas and quotes.\n'..tostring(data)) end
  if type(data)~='table' or data.schema_version~=1 then fail('schema_version must be 1') end
  return data
end
local categories={article={'査読付き論文','Peer-Reviewed Articles'},preprint={'プレプリント','Preprints'},presentation={'学会発表・研究報告','Conference Presentations'},grant={'研究助成','Research Funding'}}
local types={poster={'ポスター発表','Poster presentation'},oral={'口頭発表','Oral presentation'},invited={'招待講演','Invited talk'}}
local months={'January','February','March','April','May','June','July','August','September','October','November','December'}
local function date_text(date,lang,published_on)
  local y,m=date:match('^(%d%d%d%d)%-(%d%d)$');m=tonumber(m)
  if not y or not m or m<1 or m>12 then fail('date must use YYYY-MM: '..tostring(date)) end
  if published_on then
    local py,pm,pd=published_on:match('^(%d%d%d%d)%-(%d%d)%-(%d%d)$')
    local day=tonumber(pd)
    if py~=y or tonumber(pm)~=m or not day or day<1 or day>31 then fail('published_on must be YYYY-MM-DD in the entry month: '..tostring(published_on)) end
    return lang=='ja' and (y..'年'..m..'月'..day..'日') or (day..' '..months[m]..' '..y)
  end
  return lang=='ja' and (y..'年'..m..'月') or (months[m]..' '..y)
end
local function links(items,lang)
  local out={}
  for _,item in ipairs(items or {}) do
    if type(item.url)~='string' or not item.url:match('^https://') then fail('URL must start with https://') end
    table.insert(out,'<a href="'..esc(item.url)..'" target="_blank" rel="noopener noreferrer">'..esc(item.label[lang])..'</a>')
  end
  return #out>0 and ('<p class="record-links">'..table.concat(out,' · ')..'</p>') or ''
end
function Div(div)
  if not div.classes:includes('publications-data') then return nil end
  local lang=div.attributes['data-lang'] or 'ja';local ix=lang=='ja' and 1 or 2
  local d=load_data();local entries={};local by_id={};local awards={};local out={}
  local function add(s) table.insert(out,s) end
  local function author(id,name_lang)
    local a=d.authors[id];if not a then fail('Unknown author ID: '..tostring(id)) end
    if a.profile then
      local f=assert(io.open(quarto.project.directory..'/data/profile.json','r'))
      local profile=quarto.json.decode(f:read('*a'));f:close();a=profile.name
    end
    local name=esc(a[name_lang or lang]);return id==d.self_author and ('<strong>'..name..'</strong>') or name
  end
  for _,a in ipairs(d.awards or {}) do
    if awards[a.id] then fail('Duplicate award ID: '..a.id) end
    awards[a.id]=a
  end
  for _,e in ipairs(d.entries or {}) do
    if type(e.id)~='string' or not e.id:match('^[a-z0-9-]+$') or by_id[e.id] then fail('Missing, invalid or duplicate entry ID') end
    by_id[e.id]=e
    if not categories[e.category] then fail('Unknown category for '..e.id) end
    date_text(e.date,lang,e.published_on)
    if not e.title.ja or not e.title.en then fail('Both language titles required for '..e.id) end
    if type(e.public)~='boolean' then fail('public must be true or false') end
    if e.public then table.insert(entries,e) end
  end
  table.sort(entries,function(a,b) return a.date==b.date and a.id>b.id or a.date>b.date end)
  for _,category in ipairs({'article','preprint','presentation','grant'}) do
    local rows={};for _,e in ipairs(entries) do if e.category==category then table.insert(rows,e) end end
    if #rows>0 then
      add('<section aria-labelledby="'..category..'-heading"><h2 id="'..category..'-heading">'..categories[category][ix]..' <span class="record-count">('..#rows..')</span></h2>')
      local year=nil
      for _,e in ipairs(rows) do
        local y=e.date:sub(1,4)
        if year~=y then
          if year then add('</ol>') end
          add('<h3 class="record-year">'..y..(lang=='ja' and '年' or '')..'</h3><ol class="record-list">');year=y
        end
        add('<li><article class="record" id="'..e.id..'"><h4 class="record-title">'..esc(e.title[lang])..'</h4>')
        local names={}
        -- Journal and preprint citations use their original romanized author names in both languages.
        local original_names=category=='article' or category=='preprint'
        if e.authors_complete then
          for _,id in ipairs(e.authors) do table.insert(names,author(id,original_names and 'en' or lang)) end
        else table.insert(names,(lang=='ja' and '発表者：' or 'Presenter: ')..author(e.presenter)) end
        add('<p class="record-authors">'..table.concat(names,(lang=='ja' and not original_names) and '、' or ', ')..'</p>')
        local event=e.event or e.venue or {}
        add('<p class="record-venue">'..esc(event[lang])..'</p>')
        local meta='<time datetime="'..esc(e.published_on or e.date)..'">'..date_text(e.date,lang,e.published_on)..'</time>'
        if category=='article' and e.open_access==true then meta=meta..' · <span class="record-type">Open Access</span>' end
        if category=='presentation' then
          if not types[e.presentation_type] then fail('Use poster, oral or invited for '..e.id) end
          meta=meta..' · <span class="record-type">'..types[e.presentation_type][ix]..'</span>'
        end
        if type(e.number)=='string' then meta=meta..' · '..esc(e.number) end
        add('<p class="record-meta">'..meta..'</p>')
        if type(e.award_id)=='string' then
          local a=awards[e.award_id];if not a then fail('Unknown award ID: '..e.award_id) end
          add('<p class="record-award">'..esc(a.title[lang])..'</p>')
        end
        add(links(e.urls,lang))
        if type(e.doi)=='string' then add('<p class="record-links"><a href="https://doi.org/'..esc(e.doi)..'" target="_blank" rel="noopener noreferrer">DOI: '..esc(e.doi)..'</a></p>') end
        add('</article></li>')
      end
      add('</ol></section>')
    end
  end
  local visible_awards={}
  for _,a in ipairs(d.awards or {}) do
    local entry=by_id[a.presentation_id]
    if not entry then fail('Unknown presentation_id: '..tostring(a.presentation_id)) end
    if entry.public then table.insert(visible_awards,a) end
  end
  table.sort(visible_awards,function(a,b) return a.date>b.date end)
  if #visible_awards>0 then
    add('<section aria-labelledby="awards-heading"><h2 id="awards-heading">'..(lang=='ja' and '受賞' or 'Honors and Awards')..' <span class="record-count">('..#visible_awards..')</span></h2><ol class="record-list">')
    for _,a in ipairs(visible_awards) do
      local e=by_id[a.presentation_id]
      add('<li><article class="record"><h3 class="record-title">'..esc(a.title[lang])..'</h3><p>'..date_text(a.date,lang)..'</p><p>'..(lang=='ja' and '受賞題目：' or 'Awarded for: ')..'<a href="#'..e.id..'">'..esc(e.title[lang])..'</a></p>'..links(a.urls,lang)..'</article></li>')
    end
    add('</ol></section>')
  end
  return pandoc.RawBlock('html',table.concat(out,'\n'))
end
