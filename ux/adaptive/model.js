// Each screen has an independent fixture. A live run from screen 01 preserves its choices.
const groups = {
  1: 'Find your fit',
  8: 'Build a pact',
  16: 'Today',
  26: 'Make room',
  29: 'Journey',
  37: 'Milestones',
  41: 'Pacts',
  46: 'Preferences',
};
const cards = `
01|Invitation|Two routes. The quick setup uses editable defaults. No permission prompts on launch.
02|Motivation|Swipe-free, single choice. Seeds a routine and gives its view one vote.
03|What progress looks like|One vote. A three-way tie uses this answer.
04|A hard day|One vote and a separate support preference. Never auto-complete or pause.
05|Daily rhythm|Set a suggested time only. Keep reminders off until explicitly enabled.
06|Your recommendation|Show the winning view and evidence. Changing it keeps the user's goals.
07|Compare views|Try three layouts with the same commitments. Apply explicitly.
08|Duration|30, 60, 75 or 90 active days. Recalculate the end date in local calendar time.
09|Commitment editor|Use a three-item starter set. Require 3–7 items. Return here after editing.
10|Activity library|Choose one example to add. Filter out duplicates in the app.
11|Reading goal|Set pages per day. Keep whole numbers in range. No negative values.
12|Custom promise|Name a new check-off. Trim whitespace and prevent duplicate labels.
13|Signature|Confirm the commitments and duration before creating a pact. Support tap and VoiceOver.
14|Letter to self|Private, optional draft. Reveal at the end of the selected pact.
15|Reminder invitation|Ask for notification authorization only after the affirmative action. Denial keeps Today usable.
16|Keepsake · Today|A daily illustrated page. Tap the open circles to complete or the title to log details.
17|Pace · Today|A large live count. Tap + to finish one goal or open the label to log progress.
18|Still · Today|One open promise at a time. Rotate the queue without changing progress.
19|Water log|Add a serving. Store a canonical quantity and convert display units once.
20|Reading log|Record a daily delta. Preserve the existing total if cancelled.
21|Walk timer|Use elapsed time, account for suspension and offer manual completion.
22|Daily note|Keep the entry on this device. Never include a note in a public card by default.
23|Photo memory|User-selected photo only. Illustration stands in for local media. Strip location on export.
24|Mood check-in|Self-report is optional. Keep out of profile scoring and out of shared cards.
25|Daily seal|One success per day. Reopening a sealed day must never add a second seal.
26|Pause a day|Show the calendar shift before confirming. A pause creates no seal.
27|Yesterday|Edit only the prior local day. Recheck the entitlement for that specific date.
28|Return from pause|Resume without losing previous seals. A pause holds the active day number.
29|Seal wall|Choose a past date to inspect. The example shows the opening three weeks of a pact.
30|Past entry|Historical entries are read-only. Keep a private photo and note together.
31|Memory album|Private index of illustrated moments. In the app use local photos or preset artwork.
32|Keepsake · Week|Illustrated weekly letter aggregating sealed days and saved moments.
33|Pace · Week|Seven-day comparison. Separate measured results from the next goal.
34|Still · Week|Quiet guided reflection. Skip writing and keep all results available.
35|Habit detail|Drill down to daily page totals. Text summary duplicates chart meaning.
36|Week ahead|Choose one small experiment. Changes a cue, never a signed target.
37|Seven seals|First seven completed days, independent of the logging entitlement or streak.
38|Share card|Preview before system share. Exclude note, photo, mood and name by default.
39|Open your letter|Read the private letter at the end. With no draft, go directly to the closing page.
40|Closing page|Archive a finished pact and offer a new start. Keep the original journal.
41|Pact shelf|One active pact, a shelf of past journals and access to preferences.
42|Pact details|Inspect current promises and see when an amendment takes effect.
43|Amendment preview|One change per week, starting tomorrow. Require explicit confirmation.
44|Change log|Display versioned entries without rewriting past goals.
45|New pact templates|Start with a template after closing the active pact. Review all suggested goals.
46|Settings|Change view, presentation, units and notification settings independently.
47|Region and units|Start with system defaults. Let the user override volume and first weekday separately.
48|Reminder schedule|Set a local reminder. If authorization is denied, offer system settings.
49|Privacy|Explain local storage and preview what can leave the device.
50|Journal export|Opt in to private content separately. Preview the payload before system export.
51|Continue with Pro|Day 8 logging gate. Keep history available. Price examples require StoreKit data.
52|Restore purchases|Show a no-match path and retain access to history. No fake purchase success.
53|Personal stationery|Select a cover without changing mode, task list, progress or accessibility settings.
54|Search the journal|Search local entries, with an empty result and a clear action.
`
  .trim()
  .split('\n')
  .map((s) => s.split('|'));
const modes = ['Keepsake', 'Pace', 'Still'];
const quizzes = [
  [
    'What would you like more of?',
    'Start with the part of your day you miss.',
    [1, 2, 3],
    ['Time for things I love', 'A routine I can measure', 'Room to slow down'],
    ['Books, photos, little rituals', 'Walks, water, daily goals', 'A quieter evening'],
  ],
  [
    'What feels like progress?',
    'Pick the page you’d open again.',
    [5, 4, 2],
    ['A page of memories', 'A number moving up', 'One small thing done'],
    ['Photos and little notes', 'Totals and a weekly chart', 'One task in front of me'],
  ],
  [
    'On a busy day, what helps?',
    'This changes the support you see.',
    [10, 14, 6],
    ['Remembering my reason', 'Seeing what’s left', 'Taking a breather'],
    ['A personal note', 'A short list', 'An easy way to pause'],
  ],
];
const times = ['8:00 AM', '1:00 PM', '8:30 PM', 'Off'];
function recommend([a, b, c]) {
  const points = [0, 0, 0];
  points[a]++;
  points[b]++;
  points[c]++;
  return points[b] === Math.max(...points) ? b : points.indexOf(Math.max(...points));
}
const tasks = [
  ['Read', '10 pages', 3, 20],
  ['Walk', '15 minutes', 2, 21],
  ['Drink water', '64 fl oz', 4, 19],
  ['Write one line', 'In my journal', 5, 22],
  ['Take a photo', 'One moment', 8, 23],
  ['Stretch', '5 minutes', 14, 0],
  ['Leave my phone outside', 'At bedtime', 7, 0],
  ['Make tea', 'After dinner', 1, 0],
  ['Step outside', 'After breakfast', 13, 0],
];
const types = ['The Storyteller', 'The Finisher', 'The Quiet Starter'];
const sets = [
  [1, 0, 3],
  [1, 2, 0],
  [7, 0, 6],
];
function fixture(id) {
  const mode = [17, 33, 35].includes(id) ? 1 : [18, 34].includes(id) ? 2 : 0;
  return {
    answers: [mode, mode, mode],
    mode,
    time: 2,
    days: 75,
    day: 14,
    chosen: [1, 0, 2],
    done: [1],
    focus: 0,
    pages: 10,
    read: 4,
    water: 32,
    add: 6,
    custom: 'Practice guitar',
    mood: 1,
    cover: 0,
    note: 'The bakery was still warm when I passed it this morning.',
    letter: 'I hope you still take the long way home. I hope you’ve found a book you can’t put down.',
    unit: 0,
    first: 0,
    plan: 1,
    private: false,
    remind: true,
    format: 0,
    experiment: 0,
    started: false,
  };
}
