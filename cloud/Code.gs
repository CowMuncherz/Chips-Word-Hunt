/**
 * The world high scores for Chip's Word Hunt, kept in a Google Sheet in your Drive.
 *
 * Setting it up (once):
 *  1. Open the Drive folder the scores should live in, choose New > Google Sheets, and name
 *     the sheet, for example "Chip's Word Hunt scores".
 *  2. Extensions > Apps Script. Replace what's there with this whole file, and save.
 *  3. Deploy > New deployment > gear icon > Web app.
 *     Execute as: Me. Who has access: Anyone (not "Anyone with Google account").
 *  4. Deploy, and allow access when asked. It can only touch this one sheet.
 *     If Google warns that the app isn't verified: Advanced > Go to (project name).
 *  5. Copy the web app URL (it ends in /exec) into URL in scripts/cloud_scores.gd.
 *     Opening that URL in a browser should show {"ok":true,...}.
 *
 * To remove a score, delete its row in the sheet.
 * After changing this file: Deploy > Manage deployments > edit > New version, which keeps the URL.
 *
 * @OnlyCurrentDoc
 */

const MODES = ['Classic', 'Action'];
const HEADINGS = ['Mode', 'Initials', 'Score', 'Date', 'Id'];
const SHOWN = 20; // per mode, so the game can pick the best 20 of both together
const KEPT = 100; // per mode, in the sheet, so there are spares if you delete some
const MAX_SENT = 50; // in one request
const MAX_SCORE = 10000000;

function doGet() {
  return reply({ ok: true, world: topScores(readScores(scoreSheet())) });
}

/** Takes {scores: [{mode, initials, score, date, id}]} and answers with the world tables. */
function doPost(e) {
  let sent;
  try {
    sent = JSON.parse(e.postData.contents).scores;
  } catch (error) {
    sent = null;
  }
  if (!Array.isArray(sent) || sent.length > MAX_SENT) return reply({ ok: false, error: 'bad request' });

  const lock = LockService.getScriptLock(); // two players may finish at once
  if (!lock.tryLock(10000)) return reply({ ok: false, error: 'busy' });
  try {
    const sheet = scoreSheet();
    const scores = readScores(sheet);
    const known = new Set(scores.map((s) => s.id));
    let added = false;
    for (const s of sent) {
      // The game resends when it never heard back, so a known id is not a new score.
      if (!isValid(s) || !/^[0-9a-f]{16}$/.test(s.id) || known.has(s.id)) continue;
      known.add(s.id);
      scores.push(s);
      added = true;
    }
    if (added) writeScores(sheet, MODES.flatMap((mode) => ranked(scores, mode).slice(0, KEPT)));
    return reply({ ok: true, world: topScores(scores) });
  } finally {
    lock.releaseLock();
  }
}

/** Anyone can send anything to a public address, so only accept what the game could send. */
function isValid(s) {
  return s !== null && typeof s === 'object' && MODES.includes(s.mode)
    && typeof s.initials === 'string' && /^\p{Lu}{1,3}$/u.test(s.initials)
    && Number.isInteger(s.score) && s.score > 0 && s.score <= MAX_SCORE
    && typeof s.date === 'string' && /^20\d\d-(0[1-9]|1[0-2])-(0[1-9]|[12]\d|3[01])$/.test(s.date);
}

/** Best first. Sorting keeps the order of ties, so the earlier score stays ahead. */
function ranked(scores, mode) {
  return scores.filter((s) => s.mode === mode).sort((a, b) => b.score - a.score);
}

function topScores(scores) {
  const world = {};
  for (const mode of MODES) {
    world[mode] = ranked(scores, mode).slice(0, SHOWN)
      .map(({ initials, score, date, id }) => ({ initials, score, date, id }));
  }
  return world;
}

function scoreSheet() {
  const file = SpreadsheetApp.getActiveSpreadsheet();
  return file.getSheetByName('High scores') || file.insertSheet('High scores');
}

function readScores(sheet) {
  if (sheet.getLastRow() < 2) return [];
  return sheet.getRange(2, 1, sheet.getLastRow() - 1, HEADINGS.length).getDisplayValues()
    .map(([mode, initials, score, date, id]) => ({ mode, initials, score: Number(score), date, id }))
    .filter(isValid);
}

function writeScores(sheet, scores) {
  const rows = [HEADINGS].concat(scores.map((s) => [s.mode, s.initials, s.score, s.date, s.id]));
  const range = sheet.getRange(1, 1, rows.length, HEADINGS.length);
  // Plain text, or Sheets would turn dates and some ids into numbers.
  range.setNumberFormats(rows.map(() => ['@', '@', '0', '@', '@']));
  range.setValues(rows);
  const extra = sheet.getLastRow() - rows.length;
  if (extra > 0) sheet.getRange(rows.length + 1, 1, extra, HEADINGS.length).clearContent();
  SpreadsheetApp.flush();
}

function reply(data) {
  return ContentService.createTextOutput(JSON.stringify(data)).setMimeType(ContentService.MimeType.JSON);
}
