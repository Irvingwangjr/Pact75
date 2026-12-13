const sharp = require('sharp');
const { readFileSync, writeFileSync } = require('node:fs');
const rows = readFileSync('model.js', 'utf8')
  .split('\n')
  .filter((x) => /^\d\d\|/.test(x))
  .map((x) => x.split('|'));
function label(t, x, y, size, color = '#2e2422', font = 'Helvetica') {
  return (
    '<text font-family="' +
    font +
    '" font-size="' +
    size +
    '" x="' +
    x +
    '" y="' +
    y +
    '" fill="' +
    color +
    '">' +
    t.replaceAll('&', '&amp;') +
    '</text>'
  );
}
async function compose(ids, cols, w, gap, filename, full) {
  const h = Math.round((w * 844) / 390),
    margin = gap * 2,
    width = margin * 2 + cols * (w + gap) - gap,
    head = full ? 202 : 0,
    step = h + (full ? 78 : gap),
    height = 2 * margin + head + Math.ceil(ids.length / cols) * step - (full ? 0 : gap);
  let overlay = full
    ? label('Pact75', margin, 112, 84, '#b04459', 'Georgia') +
      label('Keepsake', margin + 285, 112, 84, '#2e2422', 'Georgia') +
      label('A promise to yourself.    /    iPhone    /    54 journal states', margin, 171, 30, '#6e5f5a')
    : '';
  const images = [];
  for (const [k, n] of ids.entries()) {
    const [id, title] = rows[n - 1];
    const left = margin + (k % cols) * (w + gap),
      top = margin + head + Math.floor(k / cols) * step;
    if (full) overlay += label(id, left, top + 29, 19, '#b04459') + label(title, left + 35, top + 29, 19);
    images.push({
      input: await sharp('boards/' + id + '.jpg')
        .resize(w, h)
        .png()
        .toBuffer(),
      left,
      top: top + (full ? 45 : 0),
    });
  }
  if (full)
    images.push({
      input: Buffer.from(
        '<svg width="' +
          width +
          '" height="' +
          height +
          '" xmlns="http://www.w3.org/2000/svg">' +
          overlay +
          '</svg>',
      ),
      top: 0,
      left: 0,
    });
  await sharp({ create: { width, height, channels: 3, background: '#efe5dc' } })
    .composite(images)
    .jpeg({ quality: 92 })
    .toFile(filename);
}
(async () => {
  writeFileSync(
    'SCREENS.md',
    '# Keepsake · iPhone\n\n| Screen | Behavior |\n|---|---|\n' +
      rows
        .map(
          ([id, title, rule]) => '| [' + id + ' · ' + title + '](boards/' + id + '.jpg) | ' + rule + ' |',
        )
        .join('\n') +
      '\n',
  );
  await compose([1, 16, 25], 3, 390, 24, 'styles.jpg', false);
  await compose(
    rows.map(([id]) => +id),
    6,
    350,
    28,
    'overview.jpg',
    true,
  );
})().catch((e) => {
  console.error(e);
  process.exitCode = 1;
});
