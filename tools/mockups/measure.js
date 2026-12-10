// node measure.js  < [{font,size,weight,text}]  ->  [width,...]
const { Resvg } = require('@resvg/resvg-js');
const path = require('path');
const fontsDir = path.join(__dirname, '..', '..', 'assets', 'fonts');
const files = require('fs').readdirSync(fontsDir).filter(f => f.endsWith('.ttf')).map(f => path.join(fontsDir, f));
const esc = s => s.replace(/&/g, '&amp;').replace(/</g, '&lt;');
let input = '';
process.stdin.on('data', d => input += d);
process.stdin.on('end', () => {
  const items = JSON.parse(input);
  const out = items.map(it => {
    const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="2000" height="200"><text x="10" y="120" font-family="${it.font}" font-size="${it.size}" font-weight="${it.weight || 400}">${esc(it.text)}</text></svg>`;
    const r = new Resvg(svg, { font: { fontFiles: files, loadSystemFonts: false } });
    const b = r.getBBox();
    return b ? b.width : 0;
  });
  console.log(JSON.stringify(out));
});
