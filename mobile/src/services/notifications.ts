import { Platform } from 'react-native';
import * as Notifications from 'expo-notifications';
import { Audio } from 'expo-av';
import { ADVANCE_META, ALARM_SOUNDS, AlarmSoundId, ReminderTask } from '../types/models';

export const NOTIFICATION_CATEGORY_ID = 'NHACVIEC_ALARM';
export const ACTION_COMPLETE = 'COMPLETE_TASK';
export const ACTION_SNOOZE_5 = 'SNOOZE_5';
export const ACTION_SNOOZE_15 = 'SNOOZE_15';

const SOUND_ASSETS: Partial<Record<AlarmSoundId, number>> = {
  gentle_chime: require('../../assets/sounds/gentle_chime.wav'),
  crystal_bell: require('../../assets/sounds/crystal_bell.wav'),
  urgent_pulse: require('../../assets/sounds/urgent_pulse.wav'),
  morning_marimba: require('../../assets/sounds/morning_marimba.wav'),
  classic_alarm: require('../../assets/sounds/classic_alarm.wav'),
};

let activePreviewSound: Audio.Sound | null = null;

Notifications.setNotificationHandler({
  handleNotification: async () => ({
    shouldShowAlert: true,
    shouldPlaySound: true,
    shouldSetBadge: true,
    priority: Notifications.AndroidNotificationPriority.MAX,
  }),
});

export async function configureNotifications(): Promise<boolean> {
  try {
    if (Platform.OS === 'android') {
      await Notifications.setNotificationChannelAsync('nhacviec_deadlines', {
        name: 'Báo hạn & Nhắc việc',
        importance: Notifications.AndroidImportance.HIGH,
        vibrationPattern: [0, 250, 200, 250],
        lightColor: '#4F46E5',
        sound: 'gentle_chime.wav',
      });

      await Notifications.setNotificationChannelAsync('nhacviec_urgent', {
        name: 'Báo hạn khẩn cấp (Chuông lớn)',
        importance: Notifications.AndroidImportance.MAX,
        vibrationPattern: [0, 400, 200, 400, 200, 400],
        lightColor: '#EF4444',
        bypassDnd: true,
        sound: 'urgent_pulse.wav',
      });
    }

    await Notifications.setNotificationCategoryAsync(NOTIFICATION_CATEGORY_ID, [
      {
        identifier: ACTION_COMPLETE,
        buttonTitle: '✓ Hoàn thành',
        options: { opensAppToForeground: false },
      },
      {
        identifier: ACTION_SNOOZE_5,
        buttonTitle: 'Báo lại 5p',
        options: { opensAppToForeground: false },
      },
      {
        identifier: ACTION_SNOOZE_15,
        buttonTitle: 'Báo lại 15p',
        options: { opensAppToForeground: false },
      },
    ]);

    const current = await Notifications.getPermissionsAsync();
    if (current.granted) return true;
    const requested = await Notifications.requestPermissionsAsync({
      ios: {
        allowAlert: true,
        allowBadge: true,
        allowSound: true,
      },
    });
    return requested.granted;
  } catch {
    return false;
  }
}

function resolveSoundFilename(soundId: AlarmSoundId): string | boolean {
  const found = ALARM_SOUNDS.find((s) => s.id === soundId);
  return found?.filename ?? true;
}

export async function cancelTaskNotifications(taskId: string): Promise<void> {
  try {
    const scheduled = await Notifications.getAllScheduledNotificationsAsync();
    const matches = scheduled.filter(
      (item) => (item.content.data as { taskId?: string } | undefined)?.taskId === taskId
    );
    await Promise.all(
      matches.map((item) => Notifications.cancelScheduledNotificationAsync(item.identifier))
    );
  } catch {
    // Ignore on unsupported web preview runtime
  }
}

export async function scheduleTaskNotifications(task: ReminderTask): Promise<void> {
  await cancelTaskNotifications(task.id);
  if (task.isCompleted) return;

  const now = Date.now();
  const channelId = task.isTimeSensitive ? 'nhacviec_urgent' : 'nhacviec_deadlines';
  const sound = resolveSoundFilename(task.alarmSound);

  const scheduleAt = async (title: string, body: string, fireAt: number) => {
    if (fireAt <= now + 1000) return;
    try {
      await Notifications.scheduleNotificationAsync({
        content: {
          title,
          body,
          sound,
          categoryIdentifier: NOTIFICATION_CATEGORY_ID,
          priority: task.isTimeSensitive
            ? Notifications.AndroidNotificationPriority.MAX
            : Notifications.AndroidNotificationPriority.HIGH,
          interruptionLevel: task.isTimeSensitive ? 'timeSensitive' : 'active',
          data: { taskId: task.id },
        },
        trigger: {
          type: Notifications.SchedulableTriggerInputTypes.DATE,
          date: new Date(fireAt),
          channelId,
        },
      });
    } catch {
      // Ignore scheduling failures when notifications are denied or running in Expo web
    }
  };

  for (const minutes of task.advanceAlerts) {
    const fireAt = task.dueAt - minutes * 60 * 1000;
    const label = ADVANCE_META[minutes].label.toLowerCase();
    await scheduleAt(
      `Sắp đến hạn (${label})`,
      task.notes ? `${task.title} — ${task.notes}` : task.title,
      fireAt
    );
  }

  await scheduleAt(
    task.isTimeSensitive ? '⏰ ĐẾN HẠN KHẨN CẤP!' : '🔔 Đến hạn nhắc việc',
    task.notes ? `${task.title}\n${task.notes}` : task.title,
    task.dueAt
  );

  if (task.isTimeSensitive) {
    for (const overdueMin of [5, 15]) {
      await scheduleAt(
        `⚠️ Quá hạn ${overdueMin} phút!`,
        `Chưa hoàn thành: ${task.title}`,
        task.dueAt + overdueMin * 60 * 1000
      );
    }
  }
}

export async function previewAlarmSound(soundId: AlarmSoundId): Promise<void> {
  try {
    if (activePreviewSound) {
      await activePreviewSound.stopAsync();
      await activePreviewSound.unloadAsync();
      activePreviewSound = null;
    }
    const asset = SOUND_ASSETS[soundId];
    if (!asset) return;

    await Audio.setAudioModeAsync({
      playsInSilentModeIOS: true,
      staysActiveInBackground: false,
      shouldDuckAndroid: true,
    });

    const { sound } = await Audio.Sound.createAsync(asset, { shouldPlay: true });
    activePreviewSound = sound;
    sound.setOnPlaybackStatusUpdate((status) => {
      if (status.isLoaded && status.didJustFinish) {
        sound.unloadAsync().catch(() => {});
        if (activePreviewSound === sound) activePreviewSound = null;
      }
    });
  } catch {
    // Graceful no-op on simulators without audio device
  }
}
