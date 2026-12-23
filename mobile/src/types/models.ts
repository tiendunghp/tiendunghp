export type TaskPriority = 'low' | 'medium' | 'high' | 'urgent';
export type RepeatRule = 'none' | 'daily' | 'weekly' | 'monthly';
export type AdvanceReminderMinutes = 15 | 60 | 1440;
export type AlarmSoundId =
  | 'gentle_chime'
  | 'crystal_bell'
  | 'urgent_pulse'
  | 'morning_marimba'
  | 'classic_alarm'
  | 'default';

export type StickyColorId = 'sunshine' | 'mint' | 'sky' | 'lavender' | 'peach' | 'rose';

export type QuickDeadlinePreset = 'none' | '15m' | '1h' | 'tonight' | 'tomorrow';

export type TaskFilter = 'active' | 'today' | 'overdue' | 'upcoming' | 'completed';

export type ThemeModePreference = 'system' | 'light' | 'dark';
export type PlatformStylePreference = 'auto' | 'ios' | 'android';

export interface ReminderTask {
  id: string;
  title: string;
  notes: string;
  dueAt: number; // epoch ms
  isCompleted: boolean;
  completedAt?: number | null;
  priority: TaskPriority;
  repeatRule: RepeatRule;
  advanceAlerts: AdvanceReminderMinutes[];
  alarmSound: AlarmSoundId;
  isTimeSensitive: boolean;
  snoozeMinutes: number;
  tags: string[];
  createdAt: number;
  updatedAt: number;
}

export interface StickyNote {
  id: string;
  title: string;
  content: string;
  color: StickyColorId;
  isPinnedToWidget: boolean;
  pinOrder: number;
  linkedTaskId?: string | null;
  createdAt: number;
  updatedAt: number;
}

export interface AppPreferences {
  defaultSound: AlarmSoundId;
  defaultSnoozeMinutes: number;
  defaultAdvanceAlerts: AdvanceReminderMinutes[];
  defaultTimeSensitive: boolean;
  themeMode: ThemeModePreference;
  platformStyle: PlatformStylePreference;
}

export interface AlarmSoundMeta {
  id: AlarmSoundId;
  filename: string | null;
  title: string;
  subtitle: string;
}

export const ALARM_SOUNDS: AlarmSoundMeta[] = [
  {
    id: 'gentle_chime',
    filename: 'gentle_chime.wav',
    title: 'Chuông gió dịu nhẹ',
    subtitle: 'Êm dịu cho việc thường ngày',
  },
  {
    id: 'crystal_bell',
    filename: 'crystal_bell.wav',
    title: 'Chuông pha lê',
    subtitle: 'Trong trẻo, dễ nghe',
  },
  {
    id: 'urgent_pulse',
    filename: 'urgent_pulse.wav',
    title: 'Báo hạn khẩn cấp',
    subtitle: 'Nhịp dồn dập cho deadline gấp',
  },
  {
    id: 'morning_marimba',
    filename: 'morning_marimba.wav',
    title: 'Marimba buổi sáng',
    subtitle: 'Tươi sáng, rõ ràng',
  },
  {
    id: 'classic_alarm',
    filename: 'classic_alarm.wav',
    title: 'Báo thức cổ điển',
    subtitle: 'Tiếng bíp báo thức mạnh',
  },
  {
    id: 'default',
    filename: null,
    title: 'Mặc định thiết bị',
    subtitle: 'Âm thanh thông báo mặc định của iOS / Android',
  },
];

export const PRIORITY_META: Record<
  TaskPriority,
  { label: string; color: string; weight: number; emoji: string }
> = {
  urgent: { label: 'Khẩn cấp', color: '#EF4444', weight: 3, emoji: '🔥' },
  high: { label: 'Cao', color: '#F97316', weight: 2, emoji: '⚡' },
  medium: { label: 'Trung bình', color: '#14B8A6', weight: 1, emoji: '●' },
  low: { label: 'Thấp', color: '#3B82F6', weight: 0, emoji: '○' },
};

export const REPEAT_META: Record<RepeatRule, { label: string; shortLabel: string | null }> = {
  none: { label: 'Không lặp', shortLabel: null },
  daily: { label: 'Hàng ngày', shortLabel: 'Mỗi ngày' },
  weekly: { label: 'Hàng tuần', shortLabel: 'Mỗi tuần' },
  monthly: { label: 'Hàng tháng', shortLabel: 'Mỗi tháng' },
};

export const ADVANCE_META: Record<AdvanceReminderMinutes, { label: string; shortLabel: string }> = {
  15: { label: 'Trước 15 phút', shortLabel: '-15p' },
  60: { label: 'Trước 1 giờ', shortLabel: '-1g' },
  1440: { label: 'Trước 1 ngày', shortLabel: '-1n' },
};
