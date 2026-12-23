import {
  PRIORITY_META,
  QuickDeadlinePreset,
  ReminderTask,
  RepeatRule,
  StickyNote,
  TaskFilter,
} from '../types/models';

export function nextRepeatTimestamp(dueAt: number, rule: RepeatRule): number | null {
  if (rule === 'none') return null;
  const date = new Date(dueAt);
  if (rule === 'daily') {
    date.setDate(date.getDate() + 1);
  } else if (rule === 'weekly') {
    date.setDate(date.getDate() + 7);
  } else if (rule === 'monthly') {
    date.setMonth(date.getMonth() + 1);
  }
  return date.getTime();
}

export function resolvePresetTimestamp(
  preset: QuickDeadlinePreset,
  nowMs: number = Date.now()
): number | null {
  if (preset === 'none') return null;
  if (preset === '15m') return nowMs + 15 * 60 * 1000;
  if (preset === '1h') return nowMs + 60 * 60 * 1000;
  if (preset === 'tonight') {
    const candidate = new Date(nowMs);
    candidate.setHours(20, 0, 0, 0);
    return candidate.getTime() > nowMs ? candidate.getTime() : nowMs + 2 * 3600 * 1000;
  }
  if (preset === 'tomorrow') {
    const tomorrow = new Date(nowMs);
    tomorrow.setDate(tomorrow.getDate() + 1);
    tomorrow.setHours(9, 0, 0, 0);
    return tomorrow.getTime();
  }
  return null;
}

export function isSameLocalDay(aMs: number, bMs: number): boolean {
  const a = new Date(aMs);
  const b = new Date(bMs);
  return (
    a.getFullYear() === b.getFullYear() &&
    a.getMonth() === b.getMonth() &&
    a.getDate() === b.getDate()
  );
}

export function isTaskOverdue(task: ReminderTask, nowMs: number = Date.now()): boolean {
  return !task.isCompleted && task.dueAt < nowMs;
}

export function formatCountdown(
  dueAt: number,
  nowMs: number = Date.now(),
  compact: boolean = false
): string {
  const deltaSec = Math.floor((dueAt - nowMs) / 1000);
  const abs = Math.abs(deltaSec);
  const days = Math.floor(abs / 86400);
  const hours = Math.floor((abs % 86400) / 3600);
  const minutes = Math.floor((abs % 3600) / 60);
  const seconds = abs % 60;

  let value: string;
  if (days > 0) {
    value = `${days}n ${hours}g`;
  } else if (hours > 0) {
    value = `${hours}g ${String(minutes).padStart(2, '0')}p`;
  } else if (minutes > 0) {
    value = compact
      ? `${minutes}p ${String(seconds).padStart(2, '0')}s`
      : `${minutes}p ${seconds}s`;
  } else {
    value = `${seconds}s`;
  }

  if (deltaSec < 0) {
    return compact ? `Quá ${value}` : `Quá hạn ${value}`;
  }
  return `Còn ${value}`;
}

export function formatTimeShort(ts: number): string {
  const d = new Date(ts);
  const hh = String(d.getHours()).padStart(2, '0');
  const mm = String(d.getMinutes()).padStart(2, '0');
  return `${hh}:${mm}`;
}

export function formatDateTimeShort(ts: number, nowMs: number = Date.now()): string {
  const d = new Date(ts);
  const time = formatTimeShort(ts);
  if (isSameLocalDay(ts, nowMs)) return `Hôm nay, ${time}`;
  const tomorrow = new Date(nowMs);
  tomorrow.setDate(tomorrow.getDate() + 1);
  if (isSameLocalDay(ts, tomorrow.getTime())) return `Ngày mai, ${time}`;
  return `${String(d.getDate()).padStart(2, '0')}/${String(d.getMonth() + 1).padStart(2, '0')}, ${time}`;
}

export function filterAndSortTasks(
  tasks: ReminderTask[],
  filter: TaskFilter,
  query: string = '',
  nowMs: number = Date.now()
): ReminderTask[] {
  let base: ReminderTask[];
  switch (filter) {
    case 'active':
      base = tasks.filter((t) => !t.isCompleted);
      break;
    case 'today':
      base = tasks.filter(
        (t) => !t.isCompleted && (isSameLocalDay(t.dueAt, nowMs) || t.dueAt < nowMs)
      );
      break;
    case 'overdue':
      base = tasks.filter((t) => !t.isCompleted && t.dueAt < nowMs);
      break;
    case 'upcoming':
      base = tasks.filter(
        (t) => !t.isCompleted && !isSameLocalDay(t.dueAt, nowMs) && t.dueAt >= nowMs
      );
      break;
    case 'completed':
      base = tasks.filter((t) => t.isCompleted);
      break;
  }

  const normalized = query.trim().toLowerCase();
  if (normalized) {
    base = base.filter(
      (t) =>
        t.title.toLowerCase().includes(normalized) ||
        t.notes.toLowerCase().includes(normalized) ||
        t.tags.some((tag) => tag.toLowerCase().includes(normalized))
    );
  }

  return [...base].sort((a, b) => {
    if (a.isCompleted !== b.isCompleted) return a.isCompleted ? 1 : -1;
    if (a.dueAt !== b.dueAt) return a.dueAt - b.dueAt;
    return PRIORITY_META[b.priority].weight - PRIORITY_META[a.priority].weight;
  });
}

export function getPinnedNotesSorted(notes: StickyNote[]): StickyNote[] {
  return notes
    .filter((n) => n.isPinnedToWidget)
    .sort((a, b) => {
      if (a.pinOrder !== b.pinOrder) return a.pinOrder - b.pinOrder;
      return b.updatedAt - a.updatedAt;
    });
}

export function getNoteDisplayTitle(note: StickyNote): string {
  const trimmed = note.title.trim();
  if (trimmed) return trimmed;
  const firstLine = note.content.split('\n')[0]?.trim() ?? '';
  return firstLine ? firstLine.slice(0, 42) : 'Ghi chú nhanh';
}
