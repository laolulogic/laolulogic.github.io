# Laolu Logic - static site builder
# 1. Wraps every file in src/pages with the shared layout (head, SEO, header, footer).
# 2. Generates a full page for every case study (from the pop-ups in src/pages/work.html) at /case-studies/<slug>.
# 3. Generates the blog (src/blog/*.html) at /blog/<slug> plus the blog index at /blog/.
# 4. Generates the search landing pages (src/landing/*.html) at /<slug>.
# 5. Writes sitemap.xml and robots.txt.
# Usage (from this folder):  powershell -ExecutionPolicy Bypass -File build.ps1
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$SITE = 'https://laolulogic.com'
$utf8 = New-Object System.Text.UTF8Encoding $false
# Search engine ownership tags: paste only the content="..." value, then rebuild. Empty = nothing is added.
$GOOGLE_VERIFY = ''     # Google Search Console > Add property (URL prefix) > HTML tag
$BING_VERIFY   = ''     # Bing Webmaster Tools > Add site > HTML Meta Tag (or just import from Search Console)
$TODAY = (Get-Date).ToUniversalTime().AddHours(1).ToString('yyyy-MM-dd')   # Lagos date, also when GitHub builds the site

# The public contact address. To move to a domain address, follow docs/DOMAIN-EMAIL.md first, then change this one line and rebuild.
$EMAIL = 'laolulogic@gmail.com'

# Case studies that are my own builds or templates, not work for one named client. Everything else in work.html is a client project.
$BUILDS = @('klaviyo-ecom','ai-email-triage','lead-validation','ai-booking-agents','hubspot-scoring','outbound-engine','content-engine','rag-docs','airtable-ops','ghl-missed-call','ghl-ai-nurture','ghl-mortgage','ghl-onboarding')

# ---- Speed: bundle + minify CSS (fonts.css + style.css -> css/site.css) and JS (config, main, fx, track -> js/site.js).
# Edit the source files as usual; the build regenerates the bundles. ?v= is a content hash so visitors never get a stale copy.
function Min-Css([string]$s) {
  $s = [regex]::Replace($s, '/\*[\s\S]*?\*/', '')
  $s = [regex]::Replace($s, '\s+', ' ')
  $s = [regex]::Replace($s, '\s*([{};,>])\s*', '$1')
  $s = [regex]::Replace($s, ':\s+', ':')
  $s = $s -replace ';}', '}'
  return $s.Trim()
}
function Short-Hash([string]$s) { $sha = [Security.Cryptography.SHA1]::Create(); (($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($s)) | Select-Object -First 4 | ForEach-Object { $_.ToString('x2') }) -join '') }
$cssBundle = Min-Css (([IO.File]::ReadAllText((Join-Path $Root 'css\fonts.css'))) + "`n" + ([IO.File]::ReadAllText((Join-Path $Root 'css\style.css'))))
# Each page carries only the CSS rules it can use, inside its own <head>, so no stylesheet request delays the first paint.
# css/site.css (all rules) is still written as a reference copy.
[IO.File]::WriteAllText((Join-Path $Root 'css\site.css'), $cssBundle, $utf8)
if (-not ('CssPurge' -as [type])) { Add-Type -TypeDefinition ([IO.File]::ReadAllText((Join-Path $Root 'src\build\CssPurge.cs'))) }

# Code between /*@only work*/ and /*@end*/ ships only in js/site-work.js, and so on. Every other page gets the smaller js/site.js.
$jsSrc = (@('config', 'main', 'fx', 'track') | ForEach-Object { [IO.File]::ReadAllText((Join-Path $Root "js\$_.js")).Trim() + "`n;" }) -join "`n"
$jsFor = @{}; $jsVer = @{}; $jsWords = @{}
foreach ($k in 'core', 'work', 'contact') {
  $keep = $k
  $txt = [regex]::Replace($jsSrc, '(?s)/\*@only (\w+)\*/(.*?)/\*@end\*/', { param($m) if ($m.Groups[1].Value -eq $keep) { $m.Groups[2].Value } else { '' } })
  $txt = [regex]::Replace($txt, '(?m)^[ \t]*/\*[^\r\n]*\*/[ \t]*\r?$', '')
  $txt = [regex]::Replace($txt, '(?m)^\s+', '')
  $txt = $txt.Replace('laolulogic@gmail.com', $EMAIL)
  $name = if ($k -eq 'core') { 'site.js' } else { "site-$k.js" }
  [IO.File]::WriteAllText((Join-Path $Root "js\$name"), $txt, $utf8)
  $jsFor[$k] = $name; $jsVer[$k] = Short-Hash $txt; $jsWords[$k] = $txt
}

$nav = @(
  @{ id = 'home';        href = '/';            label = 'Home' },
  @{ id = 'about';       href = '/about';       label = 'About' },
  @{ id = 'services';    href = '/services';    label = 'Services' },
  @{ id = 'real-estate'; href = '/real-estate'; label = 'Real Estate' },
  @{ id = 'work';        href = '/work';        label = 'Case Studies' },
  @{ id = 'blog';        href = '/blog/';       label = 'Blog' },
  @{ id = 'contact';     href = '/contact';     label = 'Contact' }
)

$mark = '<svg class="mark" viewBox="0 0 40 40" aria-hidden="true"><rect class="m-bg" width="40" height="40" rx="11"/><path class="m-l" d="M12 9.5v14h9" fill="none" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/><path class="m-l" d="M19 16.5v14h9" fill="none" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/><circle class="m-n1" cx="12" cy="9.5" r="2.7"/><circle class="m-n2" cx="28" cy="30.5" r="2.7"/></svg>'

$creds = @('HighLevel Certified Admin|HighLevel','HighLevel Certified AI Employee|HighLevel','HubSpot Digital Marketing Certification|HubSpot Academy','HubSpot Marketing Software Certification|HubSpot Academy','HubSpot Revenue Operations (RevOps) Certification|HubSpot Academy','Zapier Certified|Zapier','Make Intermediate Certification|Make','n8n Academy Certified: Advanced AI & API Integrations|n8n','Klaviyo Academy Certification|Klaviyo','Zoho CRM Certification|Zoho','Airtable Builder Certification|Airtable') | ForEach-Object { $n, $o = $_.Split('|'); '{"@type":"EducationalOccupationalCredential","credentialCategory":"certification","name":"' + $n + '","recognizedBy":{"@type":"Organization","name":"' + $o + '"}}' }

# Who is who. The business and the person are two separate entities that point at each other.
# Profiles checked on 24 December 2026. x.com/laolulogic does not exist, so the real X profile is used.
# LinkedIn, Upwork, Facebook and X are profiles of the person, in his own name. The GitHub organisation belongs to the brand. Keeping them apart is what stops the two being mixed up.
$personLinks = '"https://www.linkedin.com/in/ibrahim-awosanya","https://www.upwork.com/freelancers/~01319b2bfa0f24446a","https://x.com/IbrahimAwosanya"'
$brandLinks = '"https://www.facebook.com/laolulogic","https://github.com/laolulogic"'
$baseGraph = @"
{"@context":"https://schema.org","@graph":[
 {"@type":["Organization","ProfessionalService"],"@id":"$SITE/#business","name":"Laolu Logic","alternateName":["LaoluLogic","laolulogic.com"],"url":"$SITE/","logo":{"@type":"ImageObject","@id":"$SITE/#logo","url":"$SITE/assets/img/icon-512.png","contentUrl":"$SITE/assets/img/icon-512.png","width":512,"height":512,"caption":"Laolu Logic"},"image":"$SITE/assets/img/og.png","slogan":"CRM and AI automation that follows up for you","description":"Laolu Logic is the CRM and AI automation practice of Ibrahim Awosanya. It designs and builds CRM systems, workflow automation and AI voice agents for service businesses worldwide, with real estate as its deepest specialism.","disambiguatingDescription":"A CRM and AI automation practice founded by Ibrahim Awosanya. Not related to the musicians and artists named Laolu, to the rapper Louis Logic or to the packaging company Laulogic.","foundingDate":"2026-01","email":"$EMAIL","telephone":"+2349169731457","areaServed":"Worldwide","founder":{"@id":"$SITE/#person"},"contactPoint":{"@type":"ContactPoint","contactType":"sales","email":"$EMAIL","telephone":"+2349169731457","url":"$SITE/contact","availableLanguage":"English"},"sameAs":[$brandLinks],"knowsAbout":["CRM implementation","AI automation","Follow Up Boss","Lofty CRM","GoHighLevel","HubSpot","Zapier","Make.com","n8n","Vapi","Retell AI","CRM migration","Real estate CRM","AI voice agents","Email marketing automation","SMS automation","A2P 10DLC","Database reactivation","Lead routing"]},
 {"@type":"Person","@id":"$SITE/#person","name":"Ibrahim Awosanya","givenName":"Ibrahim","familyName":"Awosanya","alternateName":["Laolu","Laolu Awosanya","Ibrahim Laolu Awosanya"],"jobTitle":"CRM & AI Automation Specialist","description":"Ibrahim Awosanya, known to clients as Laolu, is the founder of Laolu Logic. He designs and builds CRM systems, automations and AI voice agents for service businesses worldwide.","disambiguatingDescription":"The CRM and AI automation specialist who founded Laolu Logic and studies Mechatronics Engineering at LASUSTECH. Other people named Ibrahim Awosanya work in accounting, retail software and other fields.","url":"$SITE/about","mainEntityOfPage":"$SITE/about","image":"$SITE/assets/img/laolu-portrait.png","worksFor":{"@id":"$SITE/#business"},"affiliation":{"@type":"CollegeOrUniversity","name":"Lagos State University of Science and Technology","alternateName":"LASUSTECH"},"knowsAbout":["CRM architecture","Revenue operations","Workflow automation","AI voice agents","Real estate CRM"],"sameAs":[$personLinks],"hasCredential":[$($creds -join ',')]},
 {"@type":"WebSite","@id":"$SITE/#website","url":"$SITE/","name":"Laolu Logic","alternateName":["LaoluLogic","laolulogic.com"],"publisher":{"@id":"$SITE/#business"},"inLanguage":"en"}
]}
"@
$authorLd = '{"@type":"Person","@id":"' + $SITE + '/#person","name":"Ibrahim Awosanya","url":"' + $SITE + '/about"}'

# Moving row of platform names. Two identical halves, so the loop has no jump; the second half is hidden from screen readers.
# It stops on hover, on keyboard focus, with the pause button and for visitors who prefer reduced motion.
# The fading edges and paired tracks follow a common open-source pattern (Uiverse, MIT). Written for this site, no library.
function Marquee([string]$label, [string]$items, [string]$link = '') {
  $li = ($items -split ',' | ForEach-Object { $n, $logo = $_.Trim().Split('|'); if ($logo) { "<li><i style=""--logo:url(/assets/logos/$logo.svg)""></i>$n</li>" } else { "<li>$n</li>" } }) -join ''
  "<div class=""mq"" data-mq><div class=""container mq-head""><p>$label</p><span>$link<button type=""button"" class=""mq-btn"" data-mq-btn aria-pressed=""false""><span>Pause</span></button></span></div><div class=""mq-view""><ul>$li</ul><ul aria-hidden=""true"">$li</ul></div></div>"
}
$mqHome = Marquee 'Platforms I build on' 'Follow Up Boss,Lofty,GoHighLevel,HubSpot|hubspot,Zapier|zapier,Make|make,n8n|n8n,Vapi,Retell AI,OpenAI|openai,Zoho|zoho,Twilio|twilio,Klaviyo,Airtable|airtable,Google Sheets|googlesheets' '<a class="link" href="/services#stack">Full tool stack</a>'
$mqRealEstate = Marquee 'Real estate CRMs and lead sources I work with' 'Follow Up Boss,Lofty,GoHighLevel,REsimpli,Zillow,Realtor.com,Meta Lead Ads|meta,Twilio|twilio'

function Enc($s) { [System.Net.WebUtility]::HtmlEncode($s) }
function Txt($html) { [System.Net.WebUtility]::HtmlDecode(([regex]::Replace([string]$html, '<[^>]+>', ' ') -replace '\s+', ' ').Trim()) }
function Slug($s) { ((Txt $s).ToLower() -replace '&', ' and ' -replace '[^a-z0-9]+', '-').Trim('-') }
function Clip($s, $n) { $t = Txt $s; if ($t.Length -le $n) { return $t }; $c = $t.Substring(0, $n); $c.Substring(0, $c.LastIndexOf(' ')).TrimEnd(',', '.', ';', ':') + '...' }

# inner HTML of the first <div ...openTag...> block, balanced
function Get-DivBlock([string]$s, [string]$openTag) {
  $i = $s.IndexOf($openTag); if ($i -lt 0) { return $null }
  $start = $i + $openTag.Length; $depth = 1
  $m = ([regex]'<div\b[^>]*>|</div>').Match($s, $start)
  while ($m.Success) {
    if ($m.Value -eq '</div>') { $depth--; if ($depth -eq 0) { return $s.Substring($start, $m.Index - $start) } } else { $depth++ }
    $m = $m.NextMatch()
  }
  return $null
}
# inner HTML of each top-level <div> in a fragment
function Get-TopDivs([string]$s) {
  $out = New-Object System.Collections.ArrayList; $depth = 0; $st = 0
  foreach ($m in ([regex]'<div\b[^>]*>|</div>').Matches($s)) {
    if ($m.Value -eq '</div>') { $depth--; if ($depth -eq 0) { [void]$out.Add($s.Substring($st, $m.Index - $st)) } }
    else { if ($depth -eq 0) { $st = $m.Index + $m.Length }; $depth++ }
  }
  return ,$out
}

function Get-Header($active) {
  $links = ($nav | ForEach-Object { $cur = if ($_.id -eq $active) { ' aria-current="page"' } else { '' }; "<li><a href=""$($_.href)""$cur>$($_.label)</a></li>" }) -join ''
  $mlinks = ($nav | ForEach-Object { "<li><a href=""$($_.href)"">$($_.label)</a></li>" }) -join ''
@"
<header class="site-header">
  <div class="container nav">
    <a href="/" class="brand" aria-label="LaoluLogic, home">$mark<span><b>Laolu</b><em>Logic</em></span></a>
    <nav aria-label="Main"><ul class="nav-links">$links</ul></nav>
    <div class="nav-actions">
      <button class="icon-btn theme-toggle" type="button" aria-label="Switch to dark mode"><svg class="i-moon"><use href="/assets/icons.svg#moon"/></svg><svg class="i-sun"><use href="/assets/icons.svg#sun"/></svg></button>
      <a href="/contact#book" class="btn btn--solid btn--sm"><span class="dot" aria-hidden="true"></span>Book a call</a>
      <button class="icon-btn menu-btn" type="button" aria-expanded="false" aria-controls="menu-panel" aria-label="Open menu"><span></span></button>
    </div>
  </div>
</header>
<div class="menu-panel" id="menu-panel" aria-hidden="true">
  <ol>$mlinks</ol>
  <div class="menu-foot">
    <a class="btn btn--accent btn--sm" href="/contact#book">Book a strategy call</a>
    <a class="btn btn--line btn--sm" href="https://wa.me/2349169731457" target="_blank" rel="noopener">WhatsApp</a>
    <a class="btn btn--line btn--sm" href="mailto:laolulogic@gmail.com">Email</a>
  </div>
</div>
"@
}

# Landing pages are read first, because the footer links to them
$landing = @()
$landDir = Join-Path $Root 'src\landing'
if (Test-Path $landDir) {
  foreach ($f in Get-ChildItem $landDir -Filter *.html | Sort-Object Name) {
    $raw = [IO.File]::ReadAllText($f.FullName, $utf8)
    $m = [regex]::Match($raw, '(?s)^<!--META(.*?)META-->'); if (-not $m.Success) { throw "Missing META in $($f.Name)" }
    $l = $m.Groups[1].Value | ConvertFrom-Json
    $l | Add-Member -NotePropertyName slug -NotePropertyValue $f.BaseName -Force
    $l | Add-Member -NotePropertyName html -NotePropertyValue ($raw.Substring($m.Length).Trim()) -Force
    $landing += $l
  }
}
$landNames = [ordered]@{
  'crm-consultant' = 'CRM consultant'; 'revops-consultant' = 'RevOps consultant'; 'real-estate-crm' = 'Real estate CRM'
  'follow-up-boss-setup' = 'Follow Up Boss setup'; 'lofty-crm-consultant' = 'Lofty CRM consultant'; 'gohighlevel-automation' = 'GoHighLevel automation'
  'ai-voice-agent-real-estate' = 'AI voice agents for real estate'; 'database-reactivation' = 'Database reactivation'
  'n8n-automation-consultant' = 'n8n consultant'; 'crm-automation-nigeria' = 'CRM automation in Nigeria'
}
$landLinks = ($landNames.Keys | ForEach-Object { "<li><a href=""/$_"">$($landNames[$_])</a></li>" }) -join ''

# The first natural mention of a service in an article becomes a link to its page (three per article at most)
$autoLinks = @(
  @('Follow Up Boss', 'follow-up-boss-setup'), @('GoHighLevel', 'gohighlevel-automation'), @('Lofty', 'lofty-crm-consultant'),
  @('database reactivation', 'database-reactivation'), @('reactivation campaign', 'database-reactivation'), @('real estate CRM', 'real-estate-crm'),
  @('n8n', 'n8n-automation-consultant'), @('revenue operations', 'revops-consultant'), @('CRM consultant', 'crm-consultant'), @('CRM setup', 'crm-consultant'), @('your CRM', 'crm-consultant')
)
function Add-ServiceLinks([string]$h, [int]$max = 3) {
  $n = 0
  foreach ($a in $autoLinks) {
    if ($n -ge $max) { break }
    if ($h.Contains("href=""/$($a[1])""")) { continue }
    # only plain text inside paragraphs and list items: tags, existing links, bold text and code are skipped
    foreach ($t in [regex]::Matches($h, '(?i)(?<![\w/-])' + [regex]::Escape($a[0]) + '(?![\w-])')) {
      $before = $h.Substring(0, $t.Index)
      if ($before.LastIndexOf('<') -gt $before.LastIndexOf('>')) { continue }
      $open = [regex]::Match($before, '<(/?)(a|strong|b|code|h[1-6]|p|li|td|th|summary|blockquote)\b[^>]*>', 'RightToLeft')
      if (-not $open.Success) { continue }
      if (-not ($open.Value -match '^<(p|li)\b' -or $open.Value -match '^</(a|strong|b|code)>')) { continue }
      $h = $h.Remove($t.Index, $t.Length).Insert($t.Index, "<a href=""/$($a[1])"">$($t.Value)</a>"); $n++; break
    }
  }
  return $h
}
# Visible questions become the FAQPage schema, so the two can never disagree
function Faq-Ld([string]$h) {
  $qs = [regex]::Matches($h, '(?s)<summary><span class="q">(.*?)</span>.*?<div class="answer">(.*?)</div>')
  if (-not $qs.Count) { return $null }
  '{"@context":"https://schema.org","@type":"FAQPage","mainEntity":[' + (($qs | ForEach-Object { '{"@type":"Question","name":' + ((Txt $_.Groups[1].Value) | ConvertTo-Json) + ',"acceptedAnswer":{"@type":"Answer","text":' + ((Txt $_.Groups[2].Value) | ConvertTo-Json) + '}}' }) -join ',') + ']}'
}

$footer = @"
<footer class="site-footer band">
  <div class="container">
    <div class="f-cta">
      <div><h2>Ready for a CRM that follows up for you?</h2><p>Free 30-minute strategy call. You leave with a clear plan, even if we don't work together.</p></div>
      <div class="hero-cta"><a class="btn btn--accent" href="/contact#book">Book a strategy call <svg><use href="/assets/icons.svg#arrow"/></svg></a><a class="btn btn--line" href="https://wa.me/2349169731457" target="_blank" rel="noopener">WhatsApp me</a></div>
    </div>
    <div class="f-top">
      <div>
        <a href="/" class="brand" aria-label="LaoluLogic, home">$mark<span><b>Laolu</b><em>Logic</em></span></a>
        <p>CRM and AI automation for businesses that live on follow-up. Deep real estate CRM experience, certified on the platforms I build on.</p>
        <div class="socials">
          <a href="https://www.linkedin.com/in/ibrahim-awosanya" target="_blank" rel="noopener" aria-label="LinkedIn"><i style="--logo:url(/assets/logos/linkedin.svg)"></i></a>
          <a href="https://www.upwork.com/freelancers/~01319b2bfa0f24446a" target="_blank" rel="noopener" aria-label="Upwork"><i style="--logo:url(/assets/logos/upwork.svg)"></i></a>
          <a href="https://www.facebook.com/laolulogic" target="_blank" rel="noopener" aria-label="Facebook"><i style="--logo:url(/assets/logos/facebook.svg)"></i></a>
          <a href="https://x.com/IbrahimAwosanya" target="_blank" rel="noopener" aria-label="X"><i style="--logo:url(/assets/logos/x.svg)"></i></a>
          <a href="https://github.com/laolulogic" target="_blank" rel="noopener" aria-label="GitHub"><i style="--logo:url(/assets/logos/github.svg)"></i></a>
          <a href="https://wa.me/2349169731457" target="_blank" rel="noopener" aria-label="WhatsApp"><i style="--logo:url(/assets/logos/whatsapp.svg)"></i></a>
          <a href="mailto:laolulogic@gmail.com" aria-label="Email laolulogic@gmail.com"><svg aria-hidden="true"><use href="/assets/icons.svg#mail"/></svg></a>
        </div>
      </div>
      <div class="f-col"><p class="f-h">Company</p><ul><li><a href="/about">About</a></li><li><a href="/services">Services</a></li><li><a href="/services#packages">Packages</a></li><li><a href="/real-estate">Real Estate CRM</a></li><li><a href="/work">Case studies</a></li><li><a href="/blog/">Blog</a></li><li><a href="https://laolu-logic.kit.com/the-follow-up-leak" target="_blank" rel="noopener">Newsletter, Tue/Fri</a></li><li><a href="/faq">FAQ</a></li><li><a href="/contact">Contact</a></li></ul></div>
      <div class="f-col"><p class="f-h">Services</p><ul><li><a href="/services#crm">CRM setup &amp; migration</a></li><li><a href="/services#automation">Workflow automation</a></li><li><a href="/services#ai-voice">AI voice agents</a></li><li><a href="/services#email-sms">Email &amp; SMS automation</a></li><li><a href="/services#reactivation">Database reactivation</a></li><li><a href="/services#management">CRM management</a></li></ul></div>
      <div class="f-col"><p class="f-h">Specialisms</p><ul>$landLinks</ul></div>
      <div class="f-col"><p class="f-h">Get in touch</p><ul><li><a href="/contact#book">Book a strategy call</a></li><li><a href="mailto:laolulogic@gmail.com">laolulogic@gmail.com</a></li><li><a href="https://wa.me/2349169731457" target="_blank" rel="noopener">WhatsApp</a></li><li><a href="tel:+2349169731457">Call me</a></li><li><a href="https://www.upwork.com/freelancers/~01319b2bfa0f24446a" target="_blank" rel="noopener">Hire on Upwork</a></li></ul></div>
    </div>
    <div class="f-bottom"><span>&copy; <span data-year>2026</span> Laolu Logic &middot; Ibrahim &ldquo;Laolu&rdquo; Awosanya</span><span><a href="/faq">FAQ</a> &middot; <a href="/privacy">Privacy</a> &middot; <a href="/terms">Terms</a> &middot; <button type="button" class="link-btn" data-cookie-settings>Cookie settings</button> &middot; <a href="/sitemap.xml">Sitemap</a></span></div>
  </div>
</footer>
<div class="m-cta" aria-label="Quick contact"><a class="btn btn--accent btn--sm" href="/contact#book">Book a free call</a><a class="btn btn--line btn--sm" href="https://wa.me/2349169731457" target="_blank" rel="noopener"><i style="--logo:url(/assets/logos/whatsapp.svg)"></i>WhatsApp</a></div>
<a class="wa-float" href="https://wa.me/2349169731457?text=Hi%20Laolu%2C%20I%20found%20you%20on%20your%20website." target="_blank" rel="noopener" aria-label="Chat on WhatsApp"><i style="--logo:url(/assets/logos/whatsapp.svg)"></i><span class="tip">Chat on WhatsApp</span></a>
<button class="to-top" type="button" aria-label="Back to top"><svg class="ring" viewBox="0 0 56 56" aria-hidden="true"><circle cx="28" cy="28" r="26"/></svg><svg class="arrow" aria-hidden="true"><use href="/assets/icons.svg#arrow"/></svg></button>
"@

# Free checklist sign-up card (blog posts, blog index, home). Does not replace any contact form.
function Lead-Magnet([string]$id) {
@"
<aside class="lm" aria-labelledby="lm-h-$id">
  <div class="lm-visual" aria-hidden="true"><div class="lm-sheet"><i></i><b>The CRM Leak Checklist</b><span></span><span></span><span></span><span></span><span></span></div><div class="lm-sheet lm-sheet--back"></div></div>
  <div class="lm-copy"><span class="lm-tag">Free download &middot; PDF</span><h3 id="lm-h-$id">The CRM Leak Checklist</h3><p>32 quick checks to find where your CRM is losing leads, from speed to lead and routing to follow-up and texting compliance. Takes about 20 minutes.</p></div>
  <form class="lm-form" data-lead-magnet novalidate>
    <div class="field"><label for="lm-n-$id">First name</label><input id="lm-n-$id" name="name" autocomplete="given-name" required></div>
    <div class="field"><label for="lm-e-$id">Email</label><input id="lm-e-$id" name="email" type="email" autocomplete="email" required></div>
    <input class="hp" type="text" name="website_url" tabindex="-1" autocomplete="off" aria-hidden="true">
    <button class="btn btn--accent" type="submit"><span class="btn-text">Get the checklist</span><svg><use href="/assets/icons.svg#arrow"/></svg></button>
    <p class="lm-note" role="status">Instant download. No spam, ever.</p>
  </form>
</aside>
"@
}

# Newsletter sign-up: a plain link to the Kit page, so nothing from Kit loads on this website. Never replaces a contact form.
$NEWSLETTER = 'https://laolu-logic.kit.com/the-follow-up-leak'
function Newsletter([string]$id) {
@"
<aside class="nl" data-nl="$id" aria-labelledby="nl-h-$id">
  <div><span class="lm-tag">Free newsletter</span><h3 id="nl-h-$id">Get The Follow-Up Leak &mdash; Tue/Fri, one leak, one fix.</h3><p>Practical follow-up systems for real estate, agencies, coaching and home services, by email.</p></div>
  <div class="nl-act"><a class="btn btn--accent" href="$NEWSLETTER" target="_blank" rel="noopener">Get the newsletter <svg><use href="/assets/icons.svg#arrow"/></svg></a><a class="link" href="/work">See the systems I've built</a><p class="lm-note">Sign-up opens on Kit. Unsubscribe any time.</p></div>
</aside>
"@
}

# One-line version, for pages where booking a call stays the main action
function Newsletter-Line([string]$id) {
  "<aside class=""nl-line"" data-nl=""$id"" aria-label=""Newsletter""><p><strong>Get The Follow-Up Leak &mdash; Tue/Fri, one leak, one fix.</strong> Free, by email.</p><a class=""btn btn--line btn--sm"" href=""$NEWSLETTER"" target=""_blank"" rel=""noopener"">Get the newsletter <svg><use href=""/assets/icons.svg#arrow""/></svg></a></aside>"
}

# Make every internal URL root-absolute and clean (works from any folder depth)
function Fix-Urls([string]$h) {
  $h = [regex]::Replace($h, '(\s(?:href|src|data-src|data-preview|poster)=")(?!https?:|//|/|#|mailto:|tel:|data:|javascript:)([^"]+)"', '$1/$2"')
  $ev = [System.Text.RegularExpressions.MatchEvaluator] { param($m) $m.Groups[1].Value + '="' + (($m.Groups[2].Value.Split(',') | ForEach-Object { $p = $_.Trim(); if ($p -and $p -notmatch '^(https?:|/)') { '/' + $p } else { $p } }) -join ', ') + '"' }
  $h = [regex]::Replace($h, '(srcset|imagesrcset)="([^"]+)"', $ev)
  $h = [regex]::Replace($h, '(\shref=")/index\.html((?:#|\?)[^"]*)?"', '$1/$2"')
  $h = [regex]::Replace($h, '(\shref=")/([\w/-]+)\.html((?:#|\?)[^"]*)?"', '$1/$2$3"')
  return $h
}

# Width and height of a PNG or WebP, so the browser can reserve the space before the picture arrives
$imgDims = @{}
function Img-Dims([string]$rel) {
  if ($imgDims.ContainsKey($rel)) { return $imgDims[$rel] }
  $d = ''; $p = Join-Path $Root $rel.Replace('/', '\')
  if (Test-Path $p) {
    $fs = [IO.File]::OpenRead($p); $b = New-Object byte[] 32; [void]$fs.Read($b, 0, 32); $fs.Close()
    $w = 0; $h = 0
    if ($b[0] -eq 0x89 -and $b[1] -eq 0x50) { $w = $b[16] * 16777216 + $b[17] * 65536 + $b[18] * 256 + $b[19]; $h = $b[20] * 16777216 + $b[21] * 65536 + $b[22] * 256 + $b[23] }
    elseif ($b[8] -eq 0x57 -and $b[9] -eq 0x45) {
      $type = [Text.Encoding]::ASCII.GetString($b, 12, 4)
      if ($type -eq 'VP8 ') { $w = ($b[26] + $b[27] * 256) -band 0x3FFF; $h = ($b[28] + $b[29] * 256) -band 0x3FFF }
      elseif ($type -eq 'VP8L') { $n = [uint64]$b[21] + [uint64]$b[22] * 256 + [uint64]$b[23] * 65536 + [uint64]$b[24] * 16777216; $w = [int]($n -band 0x3FFF) + 1; $h = [int](($n -shr 14) -band 0x3FFF) + 1 }
      elseif ($type -eq 'VP8X') { $w = 1 + $b[24] + $b[25] * 256 + $b[26] * 65536; $h = 1 + $b[27] + $b[28] * 256 + $b[29] * 65536 }
    }
    if ($w -gt 0 -and $h -gt 0) { $d = " width=""$w"" height=""$h""" }
  }
  $imgDims[$rel] = $d; return $d
}

function Write-Page($meta, [string]$body, [string]$outRel) {
  $canon = if ($meta.path -eq '/') { "$SITE/" } else { "$SITE$($meta.path)" }
  $schemas = @($baseGraph)
  if ($meta.schema) { foreach ($s in $meta.schema) { $schemas += $(if ($s -is [string]) { $s } else { $s | ConvertTo-Json -Depth 20 -Compress }) } }
  $schemaTags = ($schemas | ForEach-Object { "<script type=""application/ld+json"">$($_.Replace('__SITE__', $SITE).Replace('__MODIFIED__', $(if ($_.Contains('__MODIFIED__')) { Page-Date $meta.path } else { '' })))</script>" }) -join "`n  "
  $preload = if ($meta.preload) { "`n  <link rel=""preload"" as=""image"" type=""image/webp"" href=""$($meta.preload)"" imagesrcset=""assets/img/laolu-portrait-480.webp 480w, assets/img/laolu-portrait.webp 780w"" imagesizes=""(max-width: 900px) 78vw, 440px"" fetchpriority=""high"">" } else { '' }
  $robots = if ($meta.noindex) { 'noindex, follow' } else { 'index, follow, max-image-preview:large' }
  $kind = switch -Regex ($outRel) { '^work\.html$' { 'work' } '^contact\.html$' { 'contact' } default { 'core' } }
  $title = Enc $meta.title; $desc = Enc $meta.description
  $ogType = if ($meta.ogType) { $meta.ogType } else { 'website' }
  $ogKey = ($outRel -replace '\.html$', '') -replace '\\', '-'
  $ogKey = switch -Regex ($ogKey) { '^index$' { 'home' } '^blog-index$' { 'blog' } '^case-studies-(.+)$' { 'case-' + $Matches[1] } default { $ogKey } }
  $ogImg = if (Test-Path (Join-Path $Root "assets\og\$ogKey.jpg")) { "$SITE/assets/og/$ogKey.jpg" } elseif ($meta.ogImage) { "$SITE/$($meta.ogImage.TrimStart('/'))" } else { "$SITE/assets/img/og.png" }
  $extraHead = if ($meta.extraHead) { "`n  " + $meta.extraHead } else { '' }
  if ($GOOGLE_VERIFY) { $extraHead += "`n  <meta name=""google-site-verification"" content=""$GOOGLE_VERIFY"">" }
  if ($BING_VERIFY)   { $extraHead += "`n  <meta name=""msvalidate.01"" content=""$BING_VERIFY"">" }
  $foot = if ($body -match 'class="section (?:band|invert) big-cta') { [regex]::Replace($footer, '(?s)\s*<div class="f-cta">.*?</div>\s*</div>', '', 1) } else { $footer }
  if ($schemaTags.Contains('"__CASELIST__"')) {
    $n = 0; $li = ($cases | ForEach-Object { $n++; '{"@type":"ListItem","position":' + $n + ',"url":"' + $SITE + '/case-studies/' + $_.slug + '","name":' + ($_.title | ConvertTo-Json) + '}' }) -join ','
    $schemaTags = $schemaTags.Replace('"__CASELIST__"', '{"@type":"ItemList","numberOfItems":' + $n + ',"itemListElement":[' + $li + ']}')
  }
  $html = @"
<!DOCTYPE html>
<html lang="en" data-theme="light">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
  <title>$title</title>
  <meta name="description" content="$desc">
  <link rel="canonical" href="$canon">
  <meta name="robots" content="$robots">
  <meta name="author" content="Ibrahim Awosanya (Laolu)">
  <meta name="theme-color" content="#0c0a11">
  <meta property="og:type" content="$ogType">
  <meta property="og:site_name" content="Laolu Logic">
  <meta property="og:title" content="$title">
  <meta property="og:description" content="$desc">
  <meta property="og:url" content="$canon">
  <meta property="og:image" content="$ogImg">
  <meta property="og:image:width" content="1200">
  <meta property="og:image:height" content="630">
  <meta property="og:image:alt" content="$title">
  <meta property="og:locale" content="en_US">
  <meta name="twitter:card" content="summary_large_image">
  <meta name="twitter:site" content="@IbrahimAwosanya">
  <meta name="twitter:creator" content="@IbrahimAwosanya">
  <meta name="twitter:title" content="$title">
  <meta name="twitter:description" content="$desc">
  <meta name="twitter:image" content="$ogImg">$extraHead
  <link rel="icon" href="assets/img/favicon.svg" type="image/svg+xml">
  <link rel="icon" href="assets/img/favicon-32.png" sizes="32x32" type="image/png">
  <link rel="apple-touch-icon" href="assets/img/apple-touch-icon.png">
  <link rel="manifest" href="site.webmanifest">
  <link rel="alternate" type="application/rss+xml" title="Laolu Logic blog" href="$SITE/blog/feed.xml">
  <script>if(location.hostname==='laolulogic.github.io')location.replace('$SITE'+location.pathname+location.search+location.hash);(function(){try{var t=localStorage.getItem('ll-theme');if(!t)t=matchMedia('(prefers-color-scheme: dark)').matches?'dark':'light';document.documentElement.setAttribute('data-theme',t)}catch(e){}})()</script>
  <link rel="preload" as="font" type="font/woff2" href="/assets/fonts/geist-normal-300_800-latin.woff2" crossorigin>
  <link rel="preload" as="font" type="font/woff2" href="/assets/fonts/geistmono-normal-400-latin.woff2" crossorigin>
  <link rel="preload" as="font" type="font/woff2" href="/assets/fonts/instrumentserif-italic-400-latin.woff2" crossorigin>
  <style>__CSS__</style>$preload
  $schemaTags
</head>
<body>
<a class="skip-link" href="#main">Skip to content</a>
<div class="progress" aria-hidden="true"></div>
$(Get-Header $meta.active)
<main id="main">
$body
</main>
$foot
<script src="js/$($jsFor[$kind])?v=$($jsVer[$kind])" defer></script>
</body>
</html>
"@
  $out = Join-Path $Root $outRel
  New-Item -ItemType Directory -Force (Split-Path $out) | Out-Null
  # Every WhatsApp link opens with a message that matches the page it was clicked on
  $pg = ($meta.title -replace '\s*\|\s*Laolu Logic\s*$', '').Trim()
  $rel = $outRel.Replace('/', '\')
  $wa = if ($rel -like 'blog\index.html') { "Hi Laolu, I've been reading your blog and I'd like to talk about my CRM and follow-up." }
    elseif ($rel -like 'blog\*') { "Hi Laolu, I just read your article `"$pg`" and I'd like to talk about my setup." }
    elseif ($rel -like 'case-studies\*') { "Hi Laolu, I saw your case study `"$pg`" and I want something similar for my business." }
    elseif ($rel -eq 'real-estate.html') { "Hi Laolu, I work in real estate and I'd like help with my CRM, lead follow-up and automation." }
    elseif ($rel -eq 'services.html') { "Hi Laolu, I'm interested in one of your CRM & AI automation packages. Can we talk?" }
    elseif ($rel -eq 'work.html') { "Hi Laolu, I've been looking through your case studies and I'd like to discuss a project." }
    elseif ($rel -eq 'about.html') { "Hi Laolu, I read about you and your work, and I'd like to talk about a project." }
    elseif ($rel -eq 'faq.html') { "Hi Laolu, I have a question that isn't answered on your FAQ page." }
    elseif ($rel -eq 'contact.html') { "Hi Laolu, I'd like to book a call about my CRM and automation." }
    elseif ($landNames.Contains($rel.Replace('.html', ''))) { "Hi Laolu, I was reading your page on $($landNames[$rel.Replace('.html', '')]) and I'd like to talk about my business." }
    else { "Hi Laolu, I found you on your website and I'd like to talk about CRM and AI automation for my business." }
  $waUrl = 'https://wa.me/2349169731457?text=' + [uri]::EscapeDataString($wa)
  $html = [regex]::Replace($html, 'https://wa\.me/2349169731457(?:\?text=[^"]*)?"', { param($m) $waUrl + '"' })
  if ($meta.noindex) { $html = [regex]::Replace($html, '\s*<link rel="canonical"[^>]*>', '') }
  $html = $html.Replace('<!--MARQUEE_HOME-->', $mqHome).Replace('<!--MARQUEE_RE-->', $mqRealEstate).Replace('laolulogic@gmail.com', $EMAIL)
  $html = Fix-Urls $html
  $html = [regex]::Replace($html, '<img\b(?![^>]*\swidth=)[^>]*?\ssrc="/(assets/[^"?]+\.(?:webp|png))"', { param($m) $m.Value + (Img-Dims $m.Groups[1].Value) })
  $html = $html.Replace('__CSS__', [CssPurge]::Run($cssBundle, $html, $jsWords[$kind]))
  [IO.File]::WriteAllText($out, $html, $utf8)
}

function Crumbs($items) { # items: @(@('Home','/'), @('Blog','/blog/'), @('Title',$null))
  $parts = $items | ForEach-Object { if ($_[1]) { "<a href=""$($_[1])"">$(Enc $_[0])</a>" } else { "<span aria-current=""page"">$(Enc $_[0])</span>" } }
  $ld = '{"@context":"https://schema.org","@type":"BreadcrumbList","itemListElement":[' + (((0..($items.Count - 1)) | ForEach-Object { $it = $items[$_]; $u = if ($it[1]) { "$SITE$($it[1])" } else { $null }; '{"@type":"ListItem","position":' + ($_ + 1) + ',"name":' + ($it[0] | ConvertTo-Json) + $(if ($u) { ',"item":"' + $u + '"' } else { '' }) + '}' }) -join ',') + ']}'
  return @{ html = ($parts -join '<span>/</span>'); ld = $ld }
}

# Adds ids to h2 headings, returns @{ body; toc }
function Add-Toc([string]$body) {
  $toc = New-Object System.Collections.ArrayList
  $ev = [System.Text.RegularExpressions.MatchEvaluator] {
    param($m)
    $inner = $m.Groups[2].Value; $id = Slug $inner; if (-not $id) { $id = 'section' }
    $n = 2; $base = $id; while ($toc | Where-Object { $_.id -eq $id }) { $id = "$base-$n"; $n++ }
    [void]$toc.Add(@{ id = $id; text = (Txt $inner) })
    "<h2 id=""$id""$($m.Groups[1].Value)>$inner</h2>"
  }
  $b = [regex]::Replace($body, '<h2(?![^>]*\bid=)([^>]*)>(.*?)</h2>', $ev)
  return @{ body = $b; toc = (($toc | ForEach-Object { "<li><a href=""#$($_.id)"">$(Enc $_.text)</a></li>" }) -join '') }
}

function Inline-Cta($title, $text, $btn) {
  "<aside class=""art-inline-cta""><div><strong>$title</strong><p>$text</p></div><a class=""btn btn--accent btn--sm"" href=""/contact#book"">$btn <svg><use href=""/assets/icons.svg#arrow""/></svg></a></aside>"
}

# Shared layout for case-study pages and blog posts
function Article-Html($a) {
  $kpis = if ($a.kpis) { "<div class=""container art-kpis"">$($a.kpis)</div>" } else { '' }
  $related = if ($a.related) { "<section class=""section band band--alt art-related"" aria-labelledby=""rel-title""><div class=""container""><div class=""sec-head""><div><h2 class=""h-lg"" id=""rel-title"">$($a.relatedTitle)</h2></div><a class=""link"" href=""$($a.allHref)"">$($a.allLabel) <svg><use href=""/assets/icons.svg#arrow-up-right""/></svg></a></div><div class=""rel-grid"">$($a.related)</div></div></section>" } else { '' }
@"
<article class="art art--$($a.kind)">
  <header class="art-hero band">
    <div class="container art-head">
      <nav class="crumbs" aria-label="Breadcrumb">$($a.crumbs)</nav>
      <p class="art-kicker">$($a.kicker)</p>
      <h1 class="art-title">$($a.title)</h1>
      <p class="art-dek">$($a.dek)</p>
      <div class="art-meta">$($a.meta)</div>
    </div>
  </header>
  <div class="container art-cover">$($a.cover)</div>
  $kpis
  <div class="container art-layout">
    <aside class="art-aside" aria-label="On this page">
      <div class="art-sticky">
        <p class="art-aside-h">On this page</p>
        <ol class="art-toc">$($a.toc)</ol>
        <div class="art-aside-cta"><strong>$($a.asideTitle)</strong><p>Free 30-minute strategy call. Clear plan, no pressure.</p><a class="btn btn--accent btn--sm" href="/contact#book">Book a call</a></div>
        <div class="art-share"><button type="button" class="link" data-copy-url><svg><use href="/assets/icons.svg#copy"/></svg>Copy link</button><a class="link" data-share="linkedin" href="#" target="_blank" rel="noopener"><i style="--logo:url(/assets/logos/linkedin.svg)"></i>Share</a></div>
      </div>
    </aside>
    <div class="art-body prose">
$($a.body)
    </div>
  </div>
  $related
</article>
"@
}

# Smaller copies of the covers live in assets/cover/sm (720 px wide) and are used automatically when they exist
function Src-Set([string]$src, [string]$sizes = '(max-width: 640px) 92vw, (max-width: 1100px) 46vw, 400px') {
  $sm = $src -replace '^assets/cover/', 'assets/cover/sm/'
  if ($sm -ne $src -and (Test-Path (Join-Path $Root $sm.Replace('/', '\')))) { " srcset=""/$sm 720w, /$src 1440w"" sizes=""$sizes""" } else { '' }
}
function Post-Date($p) { "<time datetime=""$($p.date)"">$(([datetime]$p.date).ToString('MMM d, yyyy', [Globalization.CultureInfo]::InvariantCulture))</time>" }
function Post-Row($p) { "<a class=""post-row"" href=""/blog/$($p.slug)""><b>$(Enc $p.h1)</b><span>$(Enc $p.category), $(Post-Date $p)</span></a>" }
function Post-Card($p, [string]$cls = '') {
  "<a class=""post-card $cls"" href=""/blog/$($p.slug)"" data-cat=""$($p.catSlug)""><span class=""post-media""><img src=""/$($p.cover)"" alt=""$(Enc $p.coverAlt)"" width=""1440"" height=""900"" loading=""lazy"" decoding=""async""$(Src-Set $p.cover)></span><span class=""post-body""><span class=""post-cat"">$(Enc $p.category)</span><b>$(Enc $p.h1)</b><span class=""post-ex"">$(Enc (Clip $p.description 150))</span><span class=""post-meta"">$(Post-Date $p) &middot; $($p.minutes) min read</span></span></a>"
}
function Case-Card($c) {
  $img = if ($c.cover) { "<img src=""/$($c.cover)"" alt="""" width=""1440"" height=""900"" loading=""lazy"" decoding=""async""$(Src-Set $c.cover)>" } else { "<span class=""post-mock"">$($c.mock)</span><span class=""ill"">Illustration</span>" }
  "<a class=""post-card"" href=""/case-studies/$($c.slug)""><span class=""post-media"">$img</span><span class=""post-body""><span class=""post-cat"">$(if ($BUILDS -contains $c.slug) { 'System build' } else { 'Client project' }) &middot; $(Enc $c.platforms)</span><b>$(Enc $c.title)</b><span class=""post-ex"">$(Enc (Clip $c.summary 140))</span><span class=""post-meta"">$(Enc $c.client)</span></span></a>"
}

# =====================================================================
# 1) BLOG: read posts first (home page shows the latest ones)
# =====================================================================
$posts = @(); $waiting = @()
$blogDir = Join-Path $Root 'src\blog'
if (Test-Path $blogDir) {
  foreach ($f in Get-ChildItem $blogDir -Filter *.html | Sort-Object Name) {
    $raw = [IO.File]::ReadAllText($f.FullName, $utf8)
    $m = [regex]::Match($raw, '(?s)^<!--META(.*?)META-->'); if (-not $m.Success) { throw "Missing META in $($f.Name)" }
    $p = $m.Groups[1].Value | ConvertFrom-Json
    $p | Add-Member -NotePropertyName slug -NotePropertyValue $f.BaseName -Force
    $p | Add-Member -NotePropertyName html -NotePropertyValue ($raw.Substring($m.Length).Trim()) -Force
    $faqText = (@($p.faq) | ForEach-Object { "$($_.q) $($_.a)" }) -join ' '
    $words = ((Txt "$($p.html) $(@($p.takeaways) -join ' ') $faqText") -split '\s+').Count
    $p | Add-Member -NotePropertyName minutes -NotePropertyValue ([Math]::Max(1, [Math]::Round($words / 220))) -Force
    $p | Add-Member -NotePropertyName catSlug -NotePropertyValue (Slug $p.category) -Force
    if (-not $p.date) { throw "Add a real publish date (yyyy-mm-dd) to $($f.Name)" }
    if (-not $p.updated) { $p | Add-Member -NotePropertyName updated -NotePropertyValue $p.date -Force }
    if ($p.date -gt $TODAY) {
      if (([datetime]$p.date).DayOfWeek -notin 'Tuesday', 'Friday') { throw "$($f.Name): $($p.date) is a $(([datetime]$p.date).DayOfWeek). Articles go out on Tuesday or Friday" }
      if ($waiting -contains $p.date) { throw "$($f.Name): another article already goes out on $($p.date)" }
      $waiting += $p.date
    }
    if ($p.date -gt $TODAY) { "scheduled for $($p.date): $($f.Name)"; continue }   # waits for its day, see docs/PUBLISHING.md
    $posts += $p
  }
  $posts = @($posts | Sort-Object @{ e = { $_.date }; Descending = $true }, @{ e = { [int]$_.order }; Ascending = $true })
}

# A page's date moves only when its own source text changes. The record lives in src/build/lastmod.json.
$ledgerFile = Join-Path $Root 'src\build\lastmod.json'
$old = if (Test-Path $ledgerFile) { [IO.File]::ReadAllText($ledgerFile, $utf8) | ConvertFrom-Json } else { $null }
function Page-Hash([string]$u) {
  $srcText = if ($u -like '/case-studies/*') { $sl = $u.Split('/')[-1]; $cc = $cases | Where-Object { $_.slug -eq $sl }; "$($cc.title)$($cc.lead)$($cc.hero)$($cc.cols)$($cc.kpis)$($cc.summary)" }
    elseif ($u -eq '/blog/') { ($posts | ForEach-Object { "$($_.slug)$($_.updated)" }) -join '|' }
    else { $n = if ($u -eq '/') { 'index' } else { $u.Trim('/') }; $sf = @("src\pages\$n.html", "src\landing\$n.html") | ForEach-Object { Join-Path $Root $_ } | Where-Object { Test-Path $_ } | Select-Object -First 1; [IO.File]::ReadAllText($sf, $utf8) }
  Short-Hash ($srcText -replace "`r", '')
}
function Page-Date([string]$u) { $prev = if ($old) { $old.$u } else { $null }; if ($prev -and $prev.hash -eq (Page-Hash $u)) { $prev.date } else { $TODAY } }

# =====================================================================
# 2) CASE STUDIES: parse cards + pop-ups from src/pages/work.html
# =====================================================================
$workSrc = [IO.File]::ReadAllText((Join-Path $Root 'src\pages\work.html'), $utf8)
$cards = @{}
foreach ($m in [regex]::Matches($workSrc, '(?s)<article class="case[^"]*" data-cat="([^"]+)"[^>]*>(.*?)</article>')) {
  $h = $m.Groups[2].Value
  $id = [regex]::Match($h, 'data-open="dlg-([\w-]+)"').Groups[1].Value
  $meta = [regex]::Matches($h, '<div class="case-meta"><span>(.*?)</span><span>(.*?)</span>')
  $kp = [regex]::Match($h, '(?s)<div class="kpis">(.*?)</div>\s*<div class="case-foot">').Groups[1].Value
  $cards[$id] = @{
    cat = $m.Groups[1].Value; client = $(if ($meta.Count) { Txt $meta[0].Groups[1].Value } else { '' }); scope = $(if ($meta.Count) { Txt $meta[0].Groups[2].Value } else { '' })
    summary = [regex]::Match($h, '(?s)</h3>\s*<p>(.*?)</p>').Groups[1].Value
    cover = [regex]::Match($h, 'src="(assets/cover/[^"]+)"').Groups[1].Value
    kpis = $kp
    mock = (Get-DivBlock $h '<div class="mock">')
  }
}
$cases = @()
foreach ($m in [regex]::Matches($workSrc, '(?s)<dialog class="case-dialog" id="dlg-([\w-]+)"[^>]*>(.*?)</dialog>')) {
  $slug = $m.Groups[1].Value; $d = $m.Groups[2].Value; $card = $cards[$slug]
  $label = Txt ([regex]::Match($d, '<p class="label">(.*?)</p>').Groups[1].Value)
  $platforms = (($label -split '\s*·\s*') | Select-Object -Skip 1) -join ' · '
  $cases += [pscustomobject]@{
    slug = $slug; label = $label; platforms = $platforms
    title = Txt ([regex]::Match($d, '<h2[^>]*>(.*?)</h2>').Groups[1].Value)
    lead = [regex]::Match($d, '(?s)<p class="lead">(.*?)</p>').Groups[1].Value
    hero = (Get-DivBlock $d '<div class="dlg-hero">')
    cols = (Get-DivBlock $d '<div class="dlg-cols">')
    kpis = (Get-DivBlock $d '<div class="dlg-kpis">')
    btn = Txt ([regex]::Match($d, '(?s)<div class="hero-cta"[^>]*><a [^>]*>(.*?)</a>').Groups[1].Value)
    cat = $card.cat; client = $card.client; scope = $card.scope; summary = $card.summary; cover = $card.cover; cardKpis = $card.kpis; mock = $card.mock
  }
}

# =====================================================================
# 3) STATIC PAGES
# =====================================================================
$latest = (($posts | Select-Object -First 5) | ForEach-Object { Post-Row $_ }) -join "`n"
Get-ChildItem (Join-Path $Root 'src\pages') -Filter *.html | ForEach-Object {
  $raw = [IO.File]::ReadAllText($_.FullName, $utf8)
  $m = [regex]::Match($raw, '(?s)^<!--META(.*?)META-->')
  if (-not $m.Success) { throw "Missing META block in $($_.Name)" }
  $meta = $m.Groups[1].Value | ConvertFrom-Json
  $body = $raw.Substring($m.Length).Trim().Replace('<!--LATEST_ROWS-->', $latest).Replace('<!--LEAD_MAGNET-->', (Newsletter-Line 'home') + "`n" + (Lead-Magnet 'home')).Replace('<section class="section band band--alt" id="library"', '<div class="container">' + (Newsletter-Line 'case-list') + "</div>`n" + '<section class="section band band--alt" id="library"')
  $body = [regex]::Replace($body, '<img src="(assets/cover/[^"]+)"(?![^>]*srcset)', { param($x) $x.Value + (Src-Set $x.Groups[1].Value) })
  $fl = Faq-Ld $body; if ($fl) { $meta | Add-Member -NotePropertyName schema -NotePropertyValue (@($meta.schema | Where-Object { $_ }) + $fl) -Force }
  Write-Page $meta $body $_.Name
  "built $($_.Name)"
}

# =====================================================================
# 4) CASE STUDY PAGES  /case-studies/<slug>
# =====================================================================
$allKpiRx = '<div><strong>(.*?)</strong><span>(.*?)</span></div>'
foreach ($c in $cases) {
  $isBuild = $BUILDS -contains $c.slug
  $cr = Crumbs @(@('Home', '/'), @('Case studies', '/work'), @($c.title, $null))
  # cover: the real screenshot, whole, with zoom; or the illustrated panel
  $img = [regex]::Match([string]$c.hero, 'src="([^"]+)"').Groups[1].Value
  if ($img) {
    $cover = "<figure class=""art-shot""><div class=""art-shot-bar""><i></i><i></i><i></i><span>$(Enc $c.platforms)</span></div><button class=""art-shot-img"" type=""button"" data-zoom=""/$img"" aria-label=""Zoom screenshot""><img src=""/$img"" alt=""$(Enc $c.title): workflow screenshot"" decoding=""async"" fetchpriority=""high""></button><figcaption><span>Screenshot of the build</span><span>$(if ($isBuild) { 'Shown with example data' } else { 'Client details removed' })</span></figcaption></figure>"
  } else {
    $mk = Get-DivBlock ([string]$c.hero) '<div class="mock">'
    $cover = "<figure class=""art-shot art-shot--mock""><div class=""mock"">$mk</div><figcaption><span>Illustration of the build, not a screenshot</span><span>Client screens stay private</span></figcaption></figure>"
  }
  $kp = if ($c.kpis) { $c.kpis } else { $c.cardKpis }
  $kpiHtml = ''
  if ($kp) { $kpiHtml = (([regex]::Matches($kp, $allKpiRx)) | ForEach-Object { "<div><strong>$($_.Groups[1].Value)</strong><span>$($_.Groups[2].Value)</span></div>" }) -join '' }
  # body from the pop-up columns
  $sections = @(); $builtDone = $false
  foreach ($col in (Get-TopDivs ([string]$c.cols))) {
    $h3 = [regex]::Match($col, '<h3[^>]*>(.*?)</h3>')
    $head = if ($h3.Success) { $h3.Groups[1].Value } else { 'Overview' }
    $rest = if ($h3.Success) { $col.Remove($h3.Index, $h3.Length) } else { $col }
    $rest = $rest.Replace('<div class="tool-row" style="margin:0">', '<div class="tool-row">').Replace(' style="margin-top:1.5rem"', '')
    if ($head -match '(?i)built|designed|what i did|agents|systems i') { $rest = $rest.Replace('<ul>', '<ol class="art-steps">').Replace('</ul>', '</ol>') }
    if ($head -match '(?i)^stack$') { $head = 'Tools used' }
    $sections += "<h2>$head</h2>`n$rest"
    if (-not $builtDone -and $head -match '(?i)built|designed|what i did|agents|systems i') { $sections += (Inline-Cta 'Want a system like this?' 'Tell me how your leads come in. I will map what to automate first, free.' 'Book a strategy call'); $builtDone = $true }
  }
  $toc = Add-Toc ($sections -join "`n")
  $body = $toc.body + "`n<div class=""art-end-cta""><h2 class=""no-toc"">Your version of this, built properly.</h2><p>Every system I build is tested end to end, documented and handed over in your accounts.</p><div class=""hero-cta""><a class=""btn btn--accent"" href=""/contact#book"">$(if ($c.btn) { Enc $c.btn } else { 'Book a strategy call' }) <svg><use href=""/assets/icons.svg#arrow""/></svg></a><a class=""btn btn--line"" href=""https://wa.me/2349169731457?text=$([uri]::EscapeDataString('Hi Laolu, I read your case study "' + $c.title + '" and want something similar.'))"" target=""_blank"" rel=""noopener"">WhatsApp me</a></div></div>`n" + (Newsletter-Line 'case-study')
  # related: same first category
  $first = ([string]$c.cat).Split(' ')[0]
  $same = @($cases | Where-Object { ([string]$_.cat).Split(' ')[0] -eq $first })
  $at = [array]::IndexOf(@($same.slug), $c.slug)
  $rel = @(if ($same.Count -gt 1) { 1..([Math]::Min(3, $same.Count - 1)) | ForEach-Object { $same[($at + $_) % $same.Count] } })
  if ($rel.Count -lt 3) { $rel += @($cases | Where-Object { $_.slug -ne $c.slug -and $rel.slug -notcontains $_.slug } | Select-Object -First (3 - $rel.Count)) }
  $chips = (($c.platforms -split ' · ') | Where-Object { $_ } | ForEach-Object { "<span class=""chip"">$(Enc $_)</span>" }) -join ''
  $metaRow = "<span><svg><use href=""/assets/icons.svg#user-check""/></svg>$(Enc $c.client)</span>" + $(if ($c.scope) { "<span><svg><use href=""/assets/icons.svg#clock""/></svg>$(Enc $c.scope)</span>" } else { '' }) + $(if ($isBuild) { "<span>My own build or template, not work for one named client</span>" } else { '' })
  $desc = Clip ("$($c.title). " + (Txt $c.lead)) 158
  $coverAbs = if ($c.cover) { "$SITE/$($c.cover)" } else { "$SITE/assets/img/og.png" }
  $articleLd = '{"@context":"https://schema.org","@type":"Article","headline":' + ($c.title | ConvertTo-Json) + ',"description":' + ($desc | ConvertTo-Json) + ',"image":"' + $coverAbs + '","datePublished":"2026-11-17","dateModified":"' + (Page-Date "/case-studies/$($c.slug)") + '","author":' + $authorLd + ',"publisher":{"@id":"' + $SITE + '/#business"},"mainEntityOfPage":"' + $SITE + '/case-studies/' + $c.slug + '","articleSection":"Case studies","about":' + ($c.platforms | ConvertTo-Json) + '}'
  $a = @{
    kind = 'case'; crumbs = $cr.html; kicker = "<span class=""chip chip--accent"">$(if ($isBuild) { 'System build' } else { 'Client project' })</span>$chips"
    title = Enc $c.title; dek = $c.lead; meta = $metaRow; cover = $cover; kpis = $kpiHtml; toc = $toc.toc
    asideTitle = 'Want results like these?'; body = $body
    relatedTitle = 'More case studies'; related = (($rel | ForEach-Object { Case-Card $_ }) -join ''); allHref = '/work'; allLabel = 'All case studies'
  }
  $meta = [pscustomobject]@{ title = "$($c.title) | Case Study | Laolu Logic"; description = $desc; path = "/case-studies/$($c.slug)"; active = 'work'; ogType = 'article'; ogImage = $c.cover; schema = @($articleLd, $cr.ld) }
  Write-Page $meta (Article-Html $a) "case-studies\$($c.slug).html"
}
"built $($cases.Count) case study pages"

# =====================================================================
# 5) BLOG POSTS  /blog/<slug>  + index + RSS
# =====================================================================
foreach ($p in $posts) {
  $cr = Crumbs @(@('Home', '/'), @('Blog', '/blog/'), @($p.h1, $null))
  $take = if ($p.takeaways) { "<div class=""art-takeaways""><p class=""art-takeaways-h"">Key takeaways</p><ul>" + (($p.takeaways | ForEach-Object { "<li>$_</li>" }) -join '') + "</ul></div>" } else { '' }
  $html = Add-ServiceLinks ([string]$p.html)
  # mid-article CTA before the 3rd h2
  $h2s = [regex]::Matches($html, '<h2')
  if ($h2s.Count -ge 3) { $html = $html.Insert($h2s[2].Index, (Inline-Cta $p.ctaTitle $p.ctaText 'Book a free strategy call') + "`n") }
  $faqHtml = ''; $faqLd = $null
  if ($p.faq) {
    $faqHtml = "<h2>Frequently asked questions</h2><div class=""faq art-faq"">" + (($p.faq | ForEach-Object { "<details><summary><span class=""q"">$(Enc $_.q)</span><span class=""pm""><svg><use href=""/assets/icons.svg#plus""/></svg></span></summary><div class=""answer""><p>$($_.a)</p></div></details>" }) -join '') + "</div>"
    $faqLd = '{"@context":"https://schema.org","@type":"FAQPage","mainEntity":[' + (($p.faq | ForEach-Object { '{"@type":"Question","name":' + ($_.q | ConvertTo-Json) + ',"acceptedAnswer":{"@type":"Answer","text":' + ((Txt $_.a) | ConvertTo-Json) + '}}' }) -join ',') + ']}'
  }
  $author = "<div class=""art-author""><img src=""/assets/img/laolu-portrait-480.webp"" alt=""Ibrahim 'Laolu' Awosanya"" width=""72"" height=""72"" loading=""lazy""><div><p class=""art-author-h"">Written by Ibrahim Awosanya (Laolu)</p><p>CRM &amp; AI automation specialist, certified across HighLevel, HubSpot, Zapier, Make, n8n and more. I build CRMs and automations that follow up on every lead. <a class=""link"" href=""/about"">More about me</a></p></div></div>"
  $endCta = "<div class=""art-end-cta""><h2 class=""no-toc"">$($p.ctaTitle)</h2><p>$($p.ctaText)</p><div class=""hero-cta""><a class=""btn btn--accent"" href=""/contact#book"">Book a free strategy call <svg><use href=""/assets/icons.svg#arrow""/></svg></a><a class=""btn btn--line"" href=""/services#packages"">See packages</a></div></div>"
  # Where the facts come from: outside sources, and how any numbers of my own were counted
  $srcHtml = ''; $citeLd = ''
  if ($p.sources) {
    $srcHtml = "<h2>Sources and method</h2>" + $(if ($p.method) { "<p>$($p.method)</p>" } else { '' }) + "<ul class=""art-sources"">" + (($p.sources | ForEach-Object { "<li><a href=""$($_.url)"" rel=""noopener"">$(Enc $_.name)</a>$(if ($_.note) { ', ' + (Enc $_.note) })</li>" }) -join '') + "</ul>"
    $citeLd = ',"citation":[' + ((@($p.sources | Where-Object { $_.url -like 'http*' }) | ForEach-Object { '{"@type":"CreativeWork","name":' + ($_.name | ConvertTo-Json) + ',"url":"' + $_.url + '"}' }) -join ',') + ']'
  }
  $toc = Add-Toc ($html + $faqHtml + $srcHtml)
  $body = $take + "`n" + $toc.body + "`n" + (Newsletter "article") + "`n" + $author + "`n" + (Lead-Magnet "post") + "`n" + $endCta
  $relPosts = @($posts | Where-Object { $_.slug -ne $p.slug -and $_.catSlug -eq $p.catSlug } | Select-Object -First 2)
  if ($relPosts.Count -lt 2) { $relPosts += @($posts | Where-Object { $_.slug -ne $p.slug -and $relPosts.slug -notcontains $_.slug } | Select-Object -First (2 - $relPosts.Count)) }
  $relHtml = ($relPosts | ForEach-Object { Post-Card $_ }) -join ''
  $rc = $cases | Where-Object { $_.slug -eq $p.relatedCase } | Select-Object -First 1
  if ($rc) { $relHtml += (Case-Card $rc) }
  $updHtml = if ($p.updated -ne $p.date) { ', updated <time datetime="' + $p.updated + '">' + ([datetime]$p.updated).ToString('MMMM d, yyyy', [Globalization.CultureInfo]::InvariantCulture) + '</time>' } else { '' }
  $metaRow = "<span class=""art-by""><img src=""/assets/img/laolu-portrait-480.webp"" alt="""" width=""28"" height=""28""><a href=""/about"" rel=""author"">Ibrahim Awosanya</a></span><span><svg><use href=""/assets/icons.svg#calendar""/></svg><time datetime=""$($p.date)"">$(([datetime]$p.date).ToString('MMMM d, yyyy', [Globalization.CultureInfo]::InvariantCulture))</time>$updHtml</span><span><svg><use href=""/assets/icons.svg#clock""/></svg>$($p.minutes) min read</span>"
  $cover = "<figure class=""art-shot""><div class=""art-shot-bar""><i></i><i></i><i></i><span>$(Enc $p.coverLabel)</span></div><button class=""art-shot-img"" type=""button"" data-zoom=""/$($p.cover)"" aria-label=""Zoom image""><img src=""/$($p.cover)"" alt=""$(Enc $p.coverAlt)"" width=""1440"" height=""900"" decoding=""async"" fetchpriority=""high""></button></figure>"
  $postLd = '{"@context":"https://schema.org","@type":"BlogPosting","headline":' + ($p.h1 | ConvertTo-Json) + ',"description":' + ($p.description | ConvertTo-Json) + ',"image":"' + $SITE + '/' + $p.cover + '","datePublished":"' + $p.date + '","dateModified":"' + $p.updated + '","author":' + $authorLd + ',"publisher":{"@id":"' + $SITE + '/#business"},"mainEntityOfPage":"' + $SITE + '/blog/' + $p.slug + '","articleSection":' + ($p.category | ConvertTo-Json) + ',"keywords":' + ($p.keywords | ConvertTo-Json) + ',"inLanguage":"en","wordCount":' + ((Txt $p.html) -split '\s+').Count + $citeLd + '}'
  $a = @{
    kind = 'post'; crumbs = $cr.html; kicker = "<a class=""chip chip--accent"" href=""/blog/?cat=$($p.catSlug)"">$(Enc $p.category)</a>"
    title = Enc $p.h1; dek = Enc $p.description; meta = $metaRow; cover = $cover; kpis = $null; toc = $toc.toc
    asideTitle = $p.asideTitle; body = $body
    relatedTitle = 'Keep reading'; related = $relHtml; allHref = '/blog/'; allLabel = 'All articles'
  }
  if (-not $a.asideTitle) { $a.asideTitle = 'Want this done for you?' }
  $schema = @($postLd, $cr.ld); if ($faqLd) { $schema += $faqLd }
  $meta = [pscustomobject]@{ title = $p.title; description = $p.description; path = "/blog/$($p.slug)"; active = 'blog'; ogType = 'article'; ogImage = $p.cover; schema = $schema; extraHead = "<meta property=""article:published_time"" content=""$($p.date)""><meta property=""article:modified_time"" content=""$($p.updated)""><meta name=""keywords"" content=""$(Enc $p.keywords)"">" }
  Write-Page $meta (Article-Html $a) "blog\$($p.slug).html"
}

if ($posts.Count) {
  $cats = $posts | Group-Object category | Sort-Object Name
  $filters = "<button class=""filter"" type=""button"" data-filter=""all"" aria-pressed=""true"">All<sup>$($posts.Count)</sup></button>" + (($cats | ForEach-Object { "<button class=""filter"" type=""button"" data-filter=""$(Slug $_.Name)"" aria-pressed=""false"">$(Enc $_.Name)<sup>$($_.Count)</sup></button>" }) -join '')
  $feat = $posts[0]
  $grid = (($posts | Select-Object -Skip 1) | ForEach-Object { Post-Card $_ }) -join "`n"
  $cr = Crumbs @(@('Home', '/'), @('Blog', $null))
  $blogBody = @"
<section class="page-hero band">
  <div class="container ph-grid">
    <div>
      <nav class="crumbs" aria-label="Breadcrumb">$($cr.html)</nav>
      <h1 class="h-xl">The CRM &amp; AI automation <br><em>playbook.</em></h1>
      <p class="lead">Practical guides on CRM setup, real estate lead follow-up, workflow automation and AI agents. Written from real client builds, not theory.</p>
      $(Newsletter-Line 'blog-top')
    </div>
    <div class="ph-aside">
      <div><strong>$($posts.Count)</strong><span>practical guides</span></div>
      <div><strong>$($cats.Count)</strong><span>topics</span></div>
      <div><strong>Free</strong><span>strategy call if you want it built</span></div>
    </div>
  </div>
</section>
<section class="section band" style="padding-top:1rem" aria-label="Articles">
  <div class="container">
    <h2 class="visually-hidden">All articles</h2>
    <a class="post-feature" href="/blog/$($feat.slug)" data-cat="$($feat.catSlug)"><span class="post-media"><img src="/$($feat.cover)" alt="$(Enc $feat.coverAlt)" width="1440" height="900" decoding="async" fetchpriority="high"$(Src-Set $feat.cover '(max-width: 900px) 92vw, 680px')></span><span class="post-body"><span class="post-cat">Latest &middot; $(Enc $feat.category)</span><b>$(Enc $feat.h1)</b><span class="post-ex">$(Enc $feat.description)</span><span class="post-meta">$(Post-Date $feat) &middot; $($feat.minutes) min read <svg><use href="/assets/icons.svg#arrow"/></svg></span></span></a>
    <div class="filters" role="group" aria-label="Filter articles by topic">$filters</div>
    <p class="visually-hidden" aria-live="polite" data-filter-status></p>
    <div class="post-grid">
$grid
    </div>
$(Newsletter 'blog-end')
$(Lead-Magnet 'blog')
  </div>
</section>
"@
  $listLd = '{"@context":"https://schema.org","@type":"Blog","name":"Laolu Logic blog","url":"' + $SITE + '/blog/","publisher":{"@id":"' + $SITE + '/#business"},"blogPost":[' + (($posts | ForEach-Object { '{"@type":"BlogPosting","headline":' + ($_.h1 | ConvertTo-Json) + ',"url":"' + $SITE + '/blog/' + $_.slug + '","datePublished":"' + $_.date + '","dateModified":"' + $_.updated + '"}' }) -join ',') + ']}'
  $meta = [pscustomobject]@{ title = 'Blog | CRM, Real Estate CRM & AI Automation Guides | Laolu Logic'; description = 'Practical guides on CRM setup, Follow Up Boss and Lofty, GoHighLevel, Zapier, Make and n8n automation, AI voice agents and email and SMS follow-up, from real client builds.'; path = '/blog/'; active = 'blog'; schema = @($listLd, $cr.ld) }
  Write-Page $meta $blogBody 'blog\index.html'
  # RSS
  $items = ($posts | ForEach-Object { "  <item><title>$(Enc $_.h1)</title><link>$SITE/blog/$($_.slug)</link><guid>$SITE/blog/$($_.slug)</guid><pubDate>$((Get-Date $_.date).ToString('r'))</pubDate><description>$(Enc $_.description)</description></item>" }) -join "`n"
  [IO.File]::WriteAllText((Join-Path $Root 'blog\feed.xml'), "<?xml version=""1.0"" encoding=""UTF-8""?>`n<rss version=""2.0""><channel><title>Laolu Logic blog</title><link>$SITE/blog/</link><description>CRM and AI automation guides</description>`n$items`n</channel></rss>`n", $utf8)
  "built $($posts.Count) blog posts + index + feed"
}

# =====================================================================
# 6) SEARCH LANDING PAGES  /<slug>  (src/landing/*.html)
# =====================================================================
$arrow = '<svg><use href="/assets/icons.svg#arrow"/></svg>'
foreach ($l in $landing) {
  $cr = Crumbs @(@('Home', '/'), @($l.parent[0], $l.parent[1]), @($landNames[$l.slug], $null))
  $c = $cases | Where-Object { $_.slug -eq $l.case } | Select-Object -First 1
  if (-not $c) { throw "Unknown case study '$($l.case)' in $($l.slug)" }
  $kp = if ($c.kpis) { $c.kpis } else { $c.cardKpis }
  $kpis = (([regex]::Matches([string]$kp, $allKpiRx)) | Select-Object -First 3 | ForEach-Object { "<div><strong>$($_.Groups[1].Value)</strong><span>$($_.Groups[2].Value)</span></div>" }) -join ''
  $img = if ($c.cover) { "<img src=""/$($c.cover)"" alt=""$(Enc $c.title): screenshot of the build"" width=""1440"" height=""900"" loading=""lazy"" decoding=""async""$(Src-Set $c.cover '(max-width: 900px) 92vw, 560px')>" } else { "<div class=""mock"">$($c.mock)</div><span class=""ill"">Illustration</span>" }
  $flow = ($l.flow | ForEach-Object { "<li><h3>$(Enc $_[0])</h3><p>$(Enc $_[1])</p></li>" }) -join ''
  $faq = ($l.faq | ForEach-Object { "<details><summary><span class=""q"">$(Enc $_[0])</span><span class=""pm""><svg><use href=""/assets/icons.svg#plus""/></svg></span></summary><div class=""answer""><p>$(Enc $_[1])</p></div></details>" }) -join ''
  $relL = ($l.related | ForEach-Object { "<li><a href=""$($_[1])"">$(Enc $_[0])</a></li>" }) -join ''
  $relP = ($l.posts | ForEach-Object { $sl = $_; $pp = $posts | Where-Object { $_.slug -eq $sl }; if (-not $pp) { throw "Unknown post $sl in $($l.slug)" }; "<li><a href=""/blog/$sl"">$(Enc $pp.h1)</a></li>" }) -join ''
  $body = @"
<section class="page-hero band lp-hero">
  <div class="container">
    <nav class="crumbs" aria-label="Breadcrumb">$($cr.html)</nav>
    <h1 class="h-xl">$($l.h1)</h1>
    <p class="lp-answer">$($l.answer)</p>
    <div class="hero-cta" style="margin-top:2rem"><a class="btn btn--accent" href="/contact#book">Book a free audit call $arrow</a><a class="btn btn--line" href="https://wa.me/2349169731457" target="_blank" rel="noopener">Ask on WhatsApp</a></div>
  </div>
</section>

<section class="section band" style="padding-top:1.5rem" aria-label="Overview">
  <div class="container lp-body">
    <div class="prose">
$($l.html)
    </div>
    <aside class="lp-side" aria-label="Related pages"><p>Related services</p><ul>$relL</ul><p>Read next</p><ul>$relP</ul></aside>
  </div>
</section>

<section class="section band band--alt" aria-labelledby="lp-case">
  <div class="container lp-case">
    <div><h2 id="lp-case">$(Enc $c.title)</h2><p class="lead">$(Enc $l.caseNote)</p><div class="lp-kpis">$kpis</div><a class="btn btn--line" href="/case-studies/$($c.slug)">Read the case study $arrow</a></div>
    <a href="/case-studies/$($c.slug)" tabindex="-1" aria-hidden="true">$img</a>
  </div>
</section>

<section class="section band" aria-labelledby="lp-flow">
  <div class="container lp-flow"><h2 class="h-lg" id="lp-flow">How the work <em>goes.</em></h2><ol class="next">$flow</ol></div>
</section>

<section class="section band band--alt" aria-labelledby="lp-faq">
  <div class="container"><h2 class="h-md" id="lp-faq">Before you ask</h2><div class="faq lp-faq">$faq</div></div>
</section>

<section class="section invert big-cta" aria-labelledby="lp-cta">
  <div class="container"><h2 id="lp-cta">Walk me through <em>one real lead.</em></h2><p class="lead">On a free 30-minute call we follow it from first contact to last reply. You will see where it slowed down, and what I would fix first.</p><div class="hero-cta"><a class="btn btn--accent" href="/contact#book">Book a call $arrow</a><a class="btn btn--line" href="https://wa.me/2349169731457" target="_blank" rel="noopener">WhatsApp me</a></div></div>
</section>
"@
  $area = if ($l.area) { '{"@type":"Country","name":"' + $l.area + '"}' } else { '"Worldwide"' }
  $svcLd = '{"@context":"https://schema.org","@type":"Service","@id":"' + $SITE + '/' + $l.slug + '#service","name":' + ($l.serviceName | ConvertTo-Json) + ',"serviceType":' + ($l.serviceType | ConvertTo-Json) + ',"description":' + ((Txt $l.answer) | ConvertTo-Json) + ',"url":"' + $SITE + '/' + $l.slug + '","provider":{"@id":"' + $SITE + '/#business"},"areaServed":' + $area + '}'
  $meta = [pscustomobject]@{ title = $l.title; description = $l.description; path = "/$($l.slug)"; active = $(if ($l.parent[1] -eq '/real-estate') { 'real-estate' } else { 'services' }); ogImage = $c.cover; schema = @($svcLd, $cr.ld, (Faq-Ld $body)) }
  Write-Page $meta $body "$($l.slug).html"
}
"built $($landing.Count) landing pages"

# =====================================================================
# 7) SITEMAP + ROBOTS
# =====================================================================
$mod = @{}; foreach ($p in $posts) { $mod["/blog/$($p.slug)"] = $p.updated }
$paths = @('/', '/about', '/services', '/real-estate', '/work', '/contact') + @($landing | ForEach-Object { "/$($_.slug)" }) + @('/blog/', '/faq') + @($cases | ForEach-Object { "/case-studies/$($_.slug)" }) + @($posts | ForEach-Object { "/blog/$($_.slug)" }) + @('/privacy', '/terms')
$ledger = [ordered]@{}
foreach ($u in $paths) {
  if ($mod[$u]) { continue }
  $d = Page-Date $u
  $ledger[$u] = [ordered]@{ hash = (Page-Hash $u); date = $d }; $mod[$u] = $d
}
[IO.File]::WriteAllText($ledgerFile, ($ledger | ConvertTo-Json), $utf8)
$urls = $paths | ForEach-Object {
  $loc = if ($_ -eq '/') { "$SITE/" } else { "$SITE$_" }
  $lm = $mod[$_]
  "  <url><loc>$loc</loc><lastmod>$lm</lastmod></url>"
}
[IO.File]::WriteAllText((Join-Path $Root 'sitemap.xml'), "<?xml version=""1.0"" encoding=""UTF-8""?>`n<urlset xmlns=""http://www.sitemaps.org/schemas/sitemap/0.9"">`n$($urls -join "`n")`n</urlset>`n", $utf8)
[IO.File]::WriteAllText((Join-Path $Root 'robots.txt'), "User-agent: *`nAllow: /`nDisallow: /backend/`nDisallow: /src/`n`nSitemap: $SITE/sitemap.xml`n", $utf8)
"built sitemap.xml ($($paths.Count) urls), robots.txt"

# =====================================================================
# 8) LLMS.TXT: the article list is rewritten from what is published
# =====================================================================
$llmsFile = Join-Path $Root 'llms.txt'
$llms = [IO.File]::ReadAllText($llmsFile, $utf8) -replace "`r", ''
$cut = $llms.IndexOf("## Blog"); if ($cut -lt 0) { throw 'llms.txt needs a ## Blog heading' }
$llms = $llms.Substring(0, $cut) + "## Blog`n" + (($posts | ForEach-Object { "- [$($_.h1)]($SITE/blog/$($_.slug)): $($_.description) Published $($_.date)." }) -join "`n") + "`n"
[IO.File]::WriteAllText($llmsFile, $llms.Replace('laolulogic@gmail.com', $EMAIL), $utf8)
