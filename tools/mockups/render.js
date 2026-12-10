// node render.js in.svg out.png [scale]
const { Resvg } = require('@resvg/resvg-js');
const fs = require('fs');
const path = require('path');
const fontsDir = path.join(__dirname, '..', '..', 'assets', 'fonts');
const files = fs.readdirSync(fontsDir).filter(f => f.endsWith('.ttf')).map(f => path.join(fontsDir, f));
const [,, inp, out, scale] = process.argv;
const svg = fs.readFileSync(inp, 'utf8');
const r = new Resvg(svg, {
  font: { fontFiles: files, loadSystemFonts: false, defaultFontFamily: 'IBM Plex Sans Arabic' },
  fitTo: { mode: 'zoom', value: Number(scale || 2) },
});
fs.writeFileSync(out, r.render().asPng());
console.log('wrote', out);
