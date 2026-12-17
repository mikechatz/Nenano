import { defineConfig } from 'vitepress'

// The repository ("owner/name") comes from GitHub Actions; the site lives at https://owner.github.io/name/
const REPO = process.env.GITHUB_REPOSITORY || 'mikechatz/Nenano'
const NAME = REPO.split('/')[1]
const SITE = `https://${REPO.split('/')[0].toLowerCase()}.github.io/${NAME}/`
const VERSION = '1.0.2'
const EMAIL = 'chatziasemidis@gmail.com'
const LINKS: Record<string, string> = {
  '__DOWNLOAD__': `https://github.com/${REPO}/releases/latest`,
  '__RELEASES__': `https://github.com/${REPO}/releases`,
  '__REPO__': `https://github.com/${REPO}`,
  '__EMAIL__': `mailto:${EMAIL}?subject=Nenano`,
}
const TEXT: Record<string, string> = { '__VERSION__': VERSION, '__EMAILTEXT__': EMAIL }

// labels of each language
const L = {
  en: { contact: 'Contact', pdf: 'Manual (PDF)', who: 'Michaïl Chatziasemidis', guide: 'Guide', install: 'Install', manual: 'Manual', status: 'Experimental and known issues', download: 'Download', changelog: 'Changelog',
        outline: 'On this page', prev: 'Previous', next: 'Next', lang: 'Language', theme: 'Appearance', top: 'Return to top', menu: 'Menu',
        search: 'Search', footer: 'Free software under the GPL-3.0 licence.' },
  el: { contact: 'Επικοινωνία', pdf: 'Εγχειρίδιο (PDF)', who: 'Μιχαήλ Χατζηασεμίδης', guide: 'Οδηγός', install: 'Εγκατάσταση', manual: 'Εγχειρίδιο', status: 'Πειραματικά και γνωστά προβλήματα', download: 'Λήψη', changelog: 'Αλλαγές',
        outline: 'Σε αυτή τη σελίδα', prev: 'Προηγούμενη', next: 'Επόμενη', lang: 'Γλώσσα', theme: 'Εμφάνιση', top: 'Επιστροφή στην αρχή', menu: 'Μενού',
        search: 'Αναζήτηση', footer: 'Ελεύθερο λογισμικό με την άδεια GPL-3.0.' },
  grc: { contact: 'Ἐπικοινωνία', pdf: 'Ἐγχειρίδιον (PDF)', who: 'Μιχαὴλ Χατζηασεμίδης', guide: 'Ὁδηγός', install: 'Ἐγκατάστασις', manual: 'Ἐγχειρίδιον', status: 'Πειραματικὰ καὶ γνωστὰ προβλήματα', download: 'Λῆψις', changelog: 'Μεταβολαί',
         outline: 'Ἐν τῇδε τῇ σελίδι', prev: 'Προτέρα', next: 'Ἑξῆς', lang: 'Γλῶσσα', theme: 'Ὄψις', top: 'Εἰς τὴν ἀρχήν', menu: 'Κατάλογος',
         search: 'Ζήτησις', footer: 'Ἐλεύθερον λογισμικὸν ὑπὸ τὴν ἄδειαν GPL-3.0.' },
  ro: { contact: 'Contact', pdf: 'Manual (PDF)', who: 'Michaïl Chatziasemidis', guide: 'Ghid', install: 'Instalare', manual: 'Manual', status: 'Experimental și probleme cunoscute', download: 'Descărcare', changelog: 'Modificări',
        outline: 'Pe această pagină', prev: 'Anterior', next: 'Următor', lang: 'Limbă', theme: 'Aspect', top: 'Înapoi sus', menu: 'Meniu',
        search: 'Căutare', footer: 'Software liber sub licența GPL-3.0.' },
}
function theme(code: 'en' | 'el' | 'grc' | 'ro') {
  const t = L[code], p = code === 'en' ? '/' : `/${code}/`
  return {
    nav: [
      { text: t.guide, link: `${p}guide/install` },
      { text: t.download, link: `${p}download` },
      { text: t.pdf, link: `${SITE}manual-${code}.pdf`, target: '_blank' },
      { text: t.changelog, link: LINKS.__RELEASES__ },
      { text: t.contact, link: `${p}contact` },
    ],
    sidebar: { [`${p}guide/`]: [{ text: t.guide, items: [
      { text: t.install, link: `${p}guide/install` },
      { text: t.manual, link: `${p}guide/manual` },
      { text: t.status, link: `${p}guide/status` },
    ] }] },
    outline: { level: [2, 3] as [number, number], label: t.outline },
    docFooter: { prev: t.prev, next: t.next },
    langMenuLabel: t.lang, darkModeSwitchLabel: t.theme, returnToTopLabel: t.top, sidebarMenuLabel: t.menu,
    footer: { message: t.footer, copyright: `Copyright © 2026 <a href="https://michailchatzias.com" target="_blank">${t.who}</a>` },
  }
}

export default defineConfig({
  base: `/${NAME}/`,
  cleanUrls: true,
  lastUpdated: false,
  head: [
    ['link', { rel: 'icon', type: 'image/png', href: `/${NAME}/favicon.png` }],
    ['link', { rel: 'preload', href: `/${NAME}/NeanesBN.otf`, as: 'font', type: 'font/otf', crossorigin: '' }],
    ['meta', { name: 'keywords', content: 'MuseScore, plugin, Byzantine music, Byzantine chant, notation, neumes, psaltiki, New Method, 72 moria, microtonal, Βυζαντινή μουσική, παρασημαντική, ψαλτική, Νέα Μέθοδος, muzică bizantină, psaltică' }],
    ['meta', { property: 'og:type', content: 'website' }],
    ['meta', { property: 'og:image', content: `https://${REPO.split('/')[0]}.github.io/${NAME}/icon-512.png` }],
    ['script', { type: 'application/ld+json' }, JSON.stringify({ '@context': 'https://schema.org', '@type': 'SoftwareApplication', name: 'Nenano',
      applicationCategory: 'MultimediaApplication', operatingSystem: 'Windows, macOS, Linux', softwareVersion: VERSION,
      description: 'MuseScore Studio 4 plugin for Byzantine music notation (New Method, 72 moria), with neumes and staff notation kept in step.',
      offers: { '@type': 'Offer', price: '0' }, author: { '@type': 'Person', name: 'Michaïl Chatziasemidis', url: 'https://michailchatzias.com' }, downloadUrl: LINKS.__DOWNLOAD__ })],
  ],
  markdown: {
    config(md) {
      // the links and words that depend on the repository and the version
      md.core.ruler.push('nenano_links', (state) => {
        const walk = (tokens: any[]) => {
          for (const tk of tokens) {
            if (tk.type === 'link_open') { const h = tk.attrGet('href'); if (h && LINKS[h]) tk.attrSet('href', LINKS[h]); else if (h && /^\/manual-[a-z]+\.pdf$/.test(h)) tk.attrSet('href', `/${NAME}${h}`); }
            if ((tk.type === 'text' || tk.type === 'code_inline' || tk.type === 'html_inline' || tk.type === 'html_block') && tk.content)
              for (const k in TEXT) tk.content = tk.content.split(k).join(TEXT[k]);
            if ((tk.type === 'html_inline' || tk.type === 'html_block') && tk.content)
              for (const k in LINKS) tk.content = tk.content.split(`"${k}"`).join(`"${LINKS[k]}"`);
            if (tk.children) walk(tk.children);
          }
        }
        walk(state.tokens)
      })
    },
  },
  transformPageData(pageData) {
    const fm: any = pageData.frontmatter
    if (fm.hero && fm.hero.actions) for (const a of fm.hero.actions) { if (LINKS[a.link]) a.link = LINKS[a.link]; for (const k in TEXT) a.text = a.text.split(k).join(TEXT[k]) }
    if (fm.hero && fm.hero.text) for (const k in TEXT) fm.hero.text = fm.hero.text.split(k).join(TEXT[k])
  },
  themeConfig: {
    logo: '/icon-192.png',
    socialLinks: [{ icon: 'github', link: LINKS.__REPO__ }],
    search: { provider: 'local', options: { locales: {
      el: { translations: { button: { buttonText: L.el.search } } },
      grc: { translations: { button: { buttonText: L.grc.search } } },
      ro: { translations: { button: { buttonText: L.ro.search } } },
    } } },
  },
  locales: {
    root: { label: 'English', lang: 'en', title: 'Nenano', description: 'Byzantine music notation in MuseScore', themeConfig: theme('en') },
    el: { label: 'Νέα Ελληνικά', lang: 'el', title: 'Νενανώ', description: 'Βυζαντινή Παρασημαντική στο MuseScore', themeConfig: theme('el') },
    grc: { label: 'Ἀρχαία ἑλληνική', lang: 'grc', title: 'Νενανῶ', description: 'Ἡ βυζαντινὴ παρασημαντικὴ ἐν τῷ MuseScore', themeConfig: theme('grc') },
    ro: { label: 'Română', lang: 'ro', title: 'Nenano', description: 'Notație bizantină în MuseScore', themeConfig: theme('ro') },
  },
})
