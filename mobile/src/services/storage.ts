import AsyncStorage from '@react-native-async-storage/async-storage';
import { AppPreferences, ReminderTask, StickyNote } from '../types/models';

const KEYS = {
  tasks: 'nhacviec_tasks_v1',
  notes: 'nhacviec_notes_v1',
  prefs: 'nhacviec_prefs_v1',
  seeded: 'nhacviec_seeded_v1',
};

export const DEFAULT_PREFERENCES: AppPreferences = {
  defaultSound: 'gentle_chime',
  defaultSnoozeMinutes: 10,
  defaultAdvanceAlerts: [15, 60],
  defaultTimeSensitive: true,
  themeMode: 'system',
  platformStyle: 'auto',
};

export function createSampleTasks(now: number = Date.now()): ReminderTask[] {
  const tomorrow = new Date(now);
  tomorrow.setDate(tomorrow.getDate() + 1);
  tomorrow.setHours(9, 0, 0, 0);

  return [
    {
      id: 'task_1',
      title: 'Nộp báo cáo tuần cho sếp',
      notes: 'Đính kèm bảng số liệu KPI và slide tóm tắt tiến độ.',
      dueAt: now + 45 * 60 * 1000,
      isCompleted: false,
      priority: 'urgent',
      repeatRule: 'weekly',
      advanceAlerts: [15, 60],
      alarmSound: 'urgent_pulse',
      isTimeSensitive: true,
      snoozeMinutes: 5,
      tags: ['Công việc', 'Gấp'],
      createdAt: now - 3600_000,
      updatedAt: now - 3600_000,
    },
    {
      id: 'task_2',
      title: 'Thanh toán hóa đơn điện & Internet',
      notes: 'Kiểm tra app ngân hàng trước 18:00 để tránh trễ hạn.',
      dueAt: now + 3 * 3600 * 1000,
      isCompleted: false,
      priority: 'high',
      repeatRule: 'monthly',
      advanceAlerts: [60, 1440],
      alarmSound: 'crystal_bell',
      isTimeSensitive: true,
      snoozeMinutes: 15,
      tags: ['Cá nhân', 'Hóa đơn'],
      createdAt: now - 7200_000,
      updatedAt: now - 7200_000,
    },
    {
      id: 'task_3',
      title: 'Họp nhóm chốt tính năng iOS & Android',
      notes: 'Kiểm tra thao tác 1 tay, Dark Mode và Widget màn hình chính.',
      dueAt: tomorrow.getTime(),
      isCompleted: false,
      priority: 'medium',
      repeatRule: 'none',
      advanceAlerts: [15, 60],
      alarmSound: 'morning_marimba',
      isTimeSensitive: false,
      snoozeMinutes: 10,
      tags: ['Sản phẩm'],
      createdAt: now - 10800_000,
      updatedAt: now - 10800_000,
    },
    {
      id: 'task_4',
      title: 'Uống vitamin & tập thể dục 30 phút',
      notes: 'Nhắc lặp lại mỗi ngày.',
      dueAt: now + 26 * 3600 * 1000,
      isCompleted: false,
      priority: 'low',
      repeatRule: 'daily',
      advanceAlerts: [15],
      alarmSound: 'gentle_chime',
      isTimeSensitive: false,
      snoozeMinutes: 10,
      tags: ['Sức khỏe'],
      createdAt: now - 14400_000,
      updatedAt: now - 14400_000,
    },
  ];
}

export function createSampleNotes(now: number = Date.now()): StickyNote[] {
  return [
    {
      id: 'note_1',
      title: 'Việc cần nhớ hôm nay',
      content: '• Gọi anh Minh chốt lịch thứ 5\n• Mua cà phê hạt & sữa tươi\n• Gửi file hợp đồng bản PDF',
      color: 'sunshine',
      isPinnedToWidget: true,
      pinOrder: 0,
      createdAt: now - 3600_000,
      updatedAt: now - 1200_000,
    },
    {
      id: 'note_2',
      title: 'Ý tưởng nhanh',
      content: 'Giao diện thích ứng riêng iOS (Apple HIG) & Android (Material You), mở app viết ngay trong 1 chạm.',
      color: 'mint',
      isPinnedToWidget: true,
      pinOrder: 1,
      createdAt: now - 7200_000,
      updatedAt: now - 3000_000,
    },
    {
      id: 'note_3',
      title: 'Danh sách đi siêu thị',
      content: '• Trứng gà ta\n• Rau cải xanh, cà chua\n• Ức gà & yến mạch',
      color: 'peach',
      isPinnedToWidget: true,
      pinOrder: 2,
      createdAt: now - 10800_000,
      updatedAt: now - 5400_000,
    },
  ];
}

export async function loadInitialData(): Promise<{
  tasks: ReminderTask[];
  notes: StickyNote[];
  preferences: AppPreferences;
}> {
  const [seeded, rawTasks, rawNotes, rawPrefs] = await Promise.all([
    AsyncStorage.getItem(KEYS.seeded),
    AsyncStorage.getItem(KEYS.tasks),
    AsyncStorage.getItem(KEYS.notes),
    AsyncStorage.getItem(KEYS.prefs),
  ]);

  let tasks: ReminderTask[] = rawTasks ? JSON.parse(rawTasks) : [];
  let notes: StickyNote[] = rawNotes ? JSON.parse(rawNotes) : [];
  const preferences: AppPreferences = rawPrefs
    ? { ...DEFAULT_PREFERENCES, ...JSON.parse(rawPrefs) }
    : DEFAULT_PREFERENCES;

  if (!seeded) {
    tasks = createSampleTasks();
    notes = createSampleNotes();
    await Promise.all([
      AsyncStorage.setItem(KEYS.tasks, JSON.stringify(tasks)),
      AsyncStorage.setItem(KEYS.notes, JSON.stringify(notes)),
      AsyncStorage.setItem(KEYS.seeded, '1'),
    ]);
  }

  return { tasks, notes, preferences };
}

export async function persistTasks(tasks: ReminderTask[]): Promise<void> {
  await AsyncStorage.setItem(KEYS.tasks, JSON.stringify(tasks));
}

export async function persistNotes(notes: StickyNote[]): Promise<void> {
  await AsyncStorage.setItem(KEYS.notes, JSON.stringify(notes));
}

export async function persistPreferences(prefs: AppPreferences): Promise<void> {
  await AsyncStorage.setItem(KEYS.prefs, JSON.stringify(prefs));
}
