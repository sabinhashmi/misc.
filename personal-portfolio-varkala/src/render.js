/* Pure string templates: content.js → semantic HTML, injected at build
   time by the Vite plugin so the page is readable without JavaScript. */
const esc = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');

export function renderNav(c) {
  const { site } = c;
  return `<header class="nav" id="nav">
  <a class="wordmark" href="#top" aria-label="${esc(site.name)} — top"><span class="wm-dot" aria-hidden="true"></span>${esc(site.name)}</a>
  <nav class="nav-links" aria-label="Sections">
    <a href="#walk">The walk</a>
    <a href="#record">Record</a>
    <a href="#contact">Contact</a>
    <a class="nav-cv" href="${esc(site.cv)}" download>CV <span aria-hidden="true">↓</span></a>
  </nav>
</header>`;
}

export function renderIntro(c) {
  const { hero, site } = c;
  return `<section class="intro" id="top" aria-label="Introduction">
  <div class="hero">
    <p class="kicker">${esc(hero.kicker)}</p>
    <h1><span class="h1-a">${esc(hero.title[0])}</span> <em class="h1-b">${esc(hero.title[1])}</em></h1>
    <p class="lede">${esc(hero.lede)}</p>
    <div class="hero-cta">
      <a class="btn btn-ink" href="#walk">${esc(hero.cta)} <span aria-hidden="true">↓</span></a>
      <a class="btn" href="${esc(site.cv)}" download>Download CV</a>
    </div>
    <dl class="hero-meta">
      ${hero.meta.map(([k, v]) => `<div><dt>${esc(k)}</dt><dd>${esc(v)}</dd></div>`).join('\n      ')}
    </dl>
  </div>
</section>`;
}

const facts = (f) => `<dl class="facts">${f.map(([k, v]) => `<div><dt>${esc(k)}</dt><dd>${esc(v)}</dd></div>`).join('')}</dl>`;

export function renderChapters(c) {
  const list = c.chapters.map((ch, i) => `<section class="chapter" id="${esc(ch.id)}" data-chapter="${i}" aria-labelledby="h-${esc(ch.id)}">
  <article class="card">
    <p class="kicker"><span class="dot" aria-hidden="true"></span>${esc(ch.kicker)} <span class="yrs">${esc(ch.years)}</span></p>
    <h2 id="h-${esc(ch.id)}">${esc(ch.title)}</h2>
    <p class="lede">${esc(ch.lede)}</p>
    ${facts(ch.facts)}
  </article>
</section>`).join('\n');
  const n = c.now;
  const now = `<section class="chapter chapter-now" id="${esc(n.id)}" data-chapter="${c.chapters.length}" aria-labelledby="h-now">
  <article class="card">
    <p class="kicker"><span class="dot dot-live" aria-hidden="true"></span>${esc(n.kicker)}</p>
    <h2 id="h-now">${esc(n.title)}</h2>
    <p class="lede">${esc(n.lede)}</p>
    <p class="status">${esc(n.status)}</p>
    <div class="hero-cta">
      <a class="btn btn-ink" href="mailto:${esc(c.site.email)}">Write to me</a>
      <a class="btn" href="${esc(c.site.cv)}" download>Download CV</a>
    </div>
  </article>
</section>`;
  return `<div id="walk">${list}\n${now}</div>`;
}

export function renderAfter(c) {
  const { record, site } = c;
  return `<section class="after" id="record" aria-label="Record">
  <div class="after-inner">
    <header class="after-head">
      <p class="kicker">Record</p>
      <h2>The numbers, <em>and the paper trail.</em></h2>
    </header>
    <div class="stats">
      ${record.stats.map(([n, l]) => `<div class="stat"><span class="stat-n">${esc(n)}</span><span class="stat-l">${esc(l)}</span></div>`).join('\n      ')}
    </div>
    <div class="cols">
      <div class="col">
        <h3>Publication</h3>
        <p class="pub">${esc(record.publication.text)}</p>
        <p class="note">${esc(record.publication.note)}</p>
        <h3>Education</h3>
        <ul class="edu">
          ${record.education.map(([d, w, y]) => `<li><span class="edu-d">${esc(d)}</span><span class="edu-w">${esc(w)}</span><span class="edu-y">${esc(y)}</span></li>`).join('\n          ')}
        </ul>
      </div>
      <div class="col">
        <h3>Toolkit</h3>
        <div class="tools">
          ${record.toolkit.map(([g, items]) => `<div class="tool"><span class="tool-g">${esc(g)}</span><span class="tool-i">${items.map(esc).join(' · ')}</span></div>`).join('\n          ')}
        </div>
      </div>
    </div>
  </div>
  <div class="contact" id="contact">
    <p class="kicker">Contact</p>
    <h2><a href="mailto:${esc(site.email)}">Write to me<span aria-hidden="true"> →</span></a></h2>
    <p class="contact-line"><a href="mailto:${esc(site.email)}">${esc(site.email)}</a><a href="${esc(site.github)}" rel="noopener">GitHub</a><a href="${esc(site.linkedin)}" rel="noopener">LinkedIn</a><a href="${esc(site.cv)}" download>CV</a></p>
  </div>
  <footer class="foot">
    <span>${esc(site.name)} — ${esc(site.roots)} · ${esc(site.base)}</span>
    <span>Built by hand: every palm, plank and wave is code.</span>
  </footer>
</section>`;
}
