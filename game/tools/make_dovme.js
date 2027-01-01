// Araç dövmeleri: game-icons.net çizimleri (CC BY 3.0) tek resimde uzaklık alanı olarak toplanır. node tools/make_dovme.js icons.json çıkan.png
// icons.json: npm paketi @iconify-json/game-icons. Sıra scripts/boya.gd içindeki DOVME ile aynıdır: 6 sütun, 4 satır, kare 256.
const {chromium} = require('playwright'), fs = require('fs')
const LIST = 'eagle-emblem wolf-howl wolf-head lion tiger-head double-dragon spiked-dragon-head sea-dragon snake scorpion rose dagger-rose crowned-skull skull-crossed-bones anchor pegasus horse-head charging-bull stag-head curly-wing crossed-swords spider-web lotus-flower octopus'.split(' ')
;(async () => {
	const d = JSON.parse(fs.readFileSync(process.argv[2])).icons
	const b = await chromium.launch(), p = await b.newPage({viewport: {width: 1536, height: 1024}})
	let h = '<body style="margin:0;background:#000;width:1536px;display:grid;grid-template-columns:repeat(6,256px);color:#fff">'
	for (const k of LIST) h += `<svg viewBox="-36 -36 584 584" width=256 height=256 style="display:block">${d[k].body}</svg>`
	await p.setContent(h); await p.screenshot({path: process.argv[3]}); await b.close()
})()
