import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import ts from 'typescript';

// Transpile TypeScript helpers & theme tokens on the fly so Node runs real source code directly
function loadTsModule(relPath) {
  const fullPath = path.resolve(process.cwd(), relPath);
  const src = fs.readFileSync(fullPath, 'utf8');
  const transpiled = ts.transpileModule(src, {
    compilerOptions: {
      module: ts.ModuleKind.CommonJS,
      target: ts.ScriptTarget.ES2022,
      esModuleInterop: true,
    },
  }).outputText;

  const mod = { exports: {} };
  const localRequire = (spec) => {
    if (spec.startsWith('.')) {
      const target = path.resolve(path.dirname(fullPath), spec);
      const tsFile = target.endsWith('.ts') ? target : `${target}.ts`;
      return loadTsModule(path.relative(process.cwd(), tsFile));
    }
    throw new Error(`Unexpected external import ${spec}`);
  };
  const fn = new Function('require', 'module', 'exports', transpiled);
  fn(localRequire, mod, mod.exports);
  return mod.exports;
}

const helpers = loadTsModule('src/utils/taskHelpers.ts');
const tokens = loadTsModule('src/theme/tokens.ts');

test('nextRepeatTimestamp computes daily, weekly, and monthly dates accurately', () => {
  const base = new Date(2026, 11, 21, 9, 0, 0).getTime();
  assert.equal(helpers.nextRepeatTimestamp(base, 'none'), null);

  const nextDay = new Date(helpers.nextRepeatTimestamp(base, 'daily'));
  assert.equal(nextDay.getDate(), 22);

  const nextWeek = new Date(helpers.nextRepeatTimestamp(base, 'weekly'));
  assert.equal(nextWeek.getDate(), 28);

  const nextMonth = new Date(helpers.nextRepeatTimestamp(base, 'monthly'));
  assert.equal(nextMonth.getFullYear(), 2027);
  assert.equal(nextMonth.getMonth(), 0);
});

test('formatCountdown formats upcoming and overdue durations in Vietnamese', () => {
  const now = 1_700_000_000_000;
  assert.equal(helpers.formatCountdown(now + 3 * 3600_000 + 5 * 60_000, now), 'Còn 3g 05p');
  assert.equal(helpers.formatCountdown(now - 12 * 60_000 - 30_000, now, true), 'Quá 12p 30s');
  assert.equal(helpers.formatCountdown(now + 45_000, now), 'Còn 45s');
});

test('filterAndSortTasks prioritizes incomplete and earlier due dates', () => {
  const now = Date.now();
  const sample = [
    { id: '1', title: 'Xong rồi', notes: '', dueAt: now - 1000, isCompleted: true, priority: 'high', tags: [] },
    { id: '2', title: 'Muộn hơn', notes: '', dueAt: now + 7200_000, isCompleted: false, priority: 'low', tags: [] },
    { id: '3', title: 'Quá hạn', notes: '', dueAt: now - 600_000, isCompleted: false, priority: 'urgent', tags: ['Gấp'] },
  ];

  const active = helpers.filterAndSortTasks(sample, 'active', '', now);
  assert.deepEqual(active.map((t) => t.id), ['3', '2']);

  const overdue = helpers.filterAndSortTasks(sample, 'overdue', '', now);
  assert.deepEqual(overdue.map((t) => t.id), ['3']);

  const searched = helpers.filterAndSortTasks(sample, 'active', 'gấp', now);
  assert.deepEqual(searched.map((t) => t.id), ['3']);
});

test('createAdaptiveTheme enforces iOS HIG vs Android Material 3 ergonomics and dark-safe stickies', () => {
  const iosLight = tokens.createAdaptiveTheme('ios', false);
  const androidDark = tokens.createAdaptiveTheme('android', true);

  assert.equal(iosLight.spacing.minTouch, 44);
  assert.equal(androidDark.spacing.minTouch, 48);
  assert.notEqual(iosLight.colors.canvas, androidDark.colors.canvas);
  assert.notEqual(iosLight.sticky.sunshine.bg, androidDark.sticky.sunshine.bg);
  assert.equal(tokens.getResponsiveMetrics(360).isCompact, true);
  assert.equal(tokens.getResponsiveMetrics(768).noteColumns, 3);
});
