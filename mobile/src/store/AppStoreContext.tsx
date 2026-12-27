import React, { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState } from 'react';
import * as Haptics from 'expo-haptics';
import * as Notifications from 'expo-notifications';
import {
  AppPreferences,
  QuickDeadlinePreset,
  ReminderTask,
  StickyColorId,
  StickyNote,
} from '../types/models';
import {
  DEFAULT_PREFERENCES,
  loadInitialData,
  persistNotes,
  persistPreferences,
  persistTasks,
} from '../services/storage';
import {
  ACTION_COMPLETE,
  ACTION_SNOOZE_15,
  ACTION_SNOOZE_5,
  cancelTaskNotifications,
  configureNotifications,
  scheduleTaskNotifications,
} from '../services/notifications';
import { nextRepeatTimestamp, resolvePresetTimestamp } from '../utils/taskHelpers';

interface AppStoreValue {
  tasks: ReminderTask[];
  notes: StickyNote[];
  preferences: AppPreferences;
  isReady: boolean;
  notificationsGranted: boolean;
  toastMessage: string | null;
  upsertTask: (task: ReminderTask) => void;
  toggleTask: (taskId: string) => void;
  snoozeTask: (taskId: string, minutes: number) => void;
  deleteTask: (taskId: string) => void;
  saveQuickNote: (params: {
    title: string;
    content: string;
    color: StickyColorId;
    pinToWidget: boolean;
    deadlinePreset: QuickDeadlinePreset;
    customDueAt?: number | null;
  }) => void;
  upsertNote: (note: StickyNote) => void;
  togglePinNote: (noteId: string) => void;
  deleteNote: (noteId: string) => void;
  updatePreferences: (patch: Partial<AppPreferences>) => void;
  requestNotificationAccess: () => Promise<void>;
  showToast: (msg: string) => void;
}

const AppStoreContext = createContext<AppStoreValue | null>(null);

export function AppStoreProvider({ children }: { children: React.ReactNode }) {
  const [tasks, setTasks] = useState<ReminderTask[]>([]);
  const [notes, setNotes] = useState<StickyNote[]>([]);
  const [preferences, setPreferences] = useState<AppPreferences>(DEFAULT_PREFERENCES);
  const [isReady, setIsReady] = useState(false);
  const [notificationsGranted, setNotificationsGranted] = useState(false);
  const [toastMessage, setToastMessage] = useState<string | null>(null);

  const toastTimerRef = useRef<ReturnType<typeof setTimeout> | null>(null);
  const tasksRef = useRef<ReminderTask[]>(tasks);
  tasksRef.current = tasks;

  const showToast = useCallback((msg: string) => {
    setToastMessage(msg);
    if (toastTimerRef.current) clearTimeout(toastTimerRef.current);
    toastTimerRef.current = setTimeout(() => setToastMessage(null), 2400);
  }, []);

  const toggleTask = useCallback(
    (taskId: string) => {
      Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light).catch(() => {});
      let spawned: ReminderTask | null = null;
      let targetAfter: ReminderTask | null = null;

      setTasks((prev) => {
        const now = Date.now();
        const next = prev.map((t) => {
          if (t.id !== taskId) return t;
          const isCompleted = !t.isCompleted;
          targetAfter = {
            ...t,
            isCompleted,
            completedAt: isCompleted ? now : null,
            updatedAt: now,
          };
          return targetAfter;
        });

        if (targetAfter && (targetAfter as ReminderTask).isCompleted) {
          const completedTask = targetAfter as ReminderTask;
          const nextDue = nextRepeatTimestamp(completedTask.dueAt, completedTask.repeatRule);
          if (nextDue) {
            spawned = {
              ...completedTask,
              id: `task_${now}_${Math.random().toString(36).slice(2, 6)}`,
              dueAt: nextDue,
              isCompleted: false,
              completedAt: null,
              createdAt: now,
              updatedAt: now,
            };
            next.unshift(spawned);
          }
        }

        persistTasks(next).catch(() => {});
        return next;
      });

      if (targetAfter) {
        const t = targetAfter as ReminderTask;
        if (t.isCompleted) {
          cancelTaskNotifications(t.id);
          showToast(spawned ? 'Đã xong! Đã tạo lịch lặp tiếp theo' : `Đã hoàn thành: ${t.title}`);
        } else {
          scheduleTaskNotifications(t);
          showToast('Đã mở lại công việc');
        }
      }
      if (spawned) {
        scheduleTaskNotifications(spawned);
      }
    },
    [showToast]
  );

  const snoozeTask = useCallback(
    (taskId: string, minutes: number) => {
      Haptics.selectionAsync().catch(() => {});
      let updated: ReminderTask | null = null;

      setTasks((prev) => {
        const now = Date.now();
        const next = prev.map((t) => {
          if (t.id !== taskId) return t;
          updated = {
            ...t,
            dueAt: Math.max(now, t.dueAt) + minutes * 60 * 1000,
            isCompleted: false,
            updatedAt: now,
          };
          return updated;
        });
        persistTasks(next).catch(() => {});
        return next;
      });

      if (updated) {
        scheduleTaskNotifications(updated);
        showToast(`Báo lại sau +${minutes} phút`);
      }
    },
    [showToast]
  );

  useEffect(() => {
    let mounted = true;
    (async () => {
      const [data, granted] = await Promise.all([loadInitialData(), configureNotifications()]);
      if (!mounted) return;
      setTasks(data.tasks);
      setNotes(data.notes);
      setPreferences(data.preferences);
      setNotificationsGranted(granted);
      setIsReady(true);
    })();

    const sub = Notifications.addNotificationResponseReceivedListener((response) => {
      const data = response.notification.request.content.data as { taskId?: string } | undefined;
      const taskId = data?.taskId;
      if (!taskId) return;

      if (response.actionIdentifier === ACTION_COMPLETE) {
        toggleTask(taskId);
      } else if (response.actionIdentifier === ACTION_SNOOZE_5) {
        snoozeTask(taskId, 5);
      } else if (response.actionIdentifier === ACTION_SNOOZE_15) {
        snoozeTask(taskId, 15);
      }
    });

    return () => {
      mounted = false;
      sub.remove();
    };
  }, [toggleTask, snoozeTask]);

  const upsertTask = useCallback(
    (task: ReminderTask) => {
      Haptics.notificationAsync(Haptics.NotificationFeedbackType.Success).catch(() => {});
      const updatedTask = { ...task, updatedAt: Date.now() };
      setTasks((prev) => {
        const exists = prev.some((t) => t.id === updatedTask.id);
        const next = exists
          ? prev.map((t) => (t.id === updatedTask.id ? updatedTask : t))
          : [updatedTask, ...prev];
        persistTasks(next).catch(() => {});
        return next;
      });
      scheduleTaskNotifications(updatedTask);
      showToast('Đã lưu nhắc việc & hẹn chuông');
    },
    [showToast]
  );

  const deleteTask = useCallback(
    (taskId: string) => {
      Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Medium).catch(() => {});
      cancelTaskNotifications(taskId);
      setTasks((prev) => {
        const next = prev.filter((t) => t.id !== taskId);
        persistTasks(next).catch(() => {});
        return next;
      });
      showToast('Đã xóa nhắc việc');
    },
    [showToast]
  );

  const saveQuickNote = useCallback(
    ({
      title,
      content,
      color,
      pinToWidget,
      deadlinePreset,
      customDueAt,
    }: {
      title: string;
      content: string;
      color: StickyColorId;
      pinToWidget: boolean;
      deadlinePreset: QuickDeadlinePreset;
      customDueAt?: number | null;
    }) => {
      const cleanTitle = title.trim();
      const cleanContent = content.trim();
      if (!cleanTitle && !cleanContent) return;

      Haptics.notificationAsync(Haptics.NotificationFeedbackType.Success).catch(() => {});
      const now = Date.now();
      let linkedTaskId: string | null = null;

      const dueAt = customDueAt ?? resolvePresetTimestamp(deadlinePreset, now);
      if (dueAt) {
        linkedTaskId = `task_${now}`;
        const newTask: ReminderTask = {
          id: linkedTaskId,
          title: cleanTitle || cleanContent.split('\n')[0].slice(0, 48),
          notes: cleanTitle ? cleanContent : '',
          dueAt,
          isCompleted: false,
          priority: dueAt - now <= 30 * 60_000 ? 'urgent' : 'high',
          repeatRule: 'none',
          advanceAlerts: preferences.defaultAdvanceAlerts,
          alarmSound: preferences.defaultSound,
          isTimeSensitive: preferences.defaultTimeSensitive,
          snoozeMinutes: preferences.defaultSnoozeMinutes,
          tags: ['Ghi chú nhanh'],
          createdAt: now,
          updatedAt: now,
        };
        setTasks((prev) => {
          const next = [newTask, ...prev];
          persistTasks(next).catch(() => {});
          return next;
        });
        scheduleTaskNotifications(newTask);
      }

      const newNote: StickyNote = {
        id: `note_${now}`,
        title: cleanTitle,
        content: cleanContent || cleanTitle,
        color,
        isPinnedToWidget: pinToWidget,
        pinOrder: 0,
        linkedTaskId,
        createdAt: now,
        updatedAt: now,
      };

      setNotes((prev) => {
        const bumped = pinToWidget
          ? prev.map((n) => (n.isPinnedToWidget ? { ...n, pinOrder: n.pinOrder + 1 } : n))
          : prev;
        const next = [newNote, ...bumped];
        persistNotes(next).catch(() => {});
        return next;
      });

      if (linkedTaskId) {
        showToast('Đã lưu ghi chú, ghim màn hình chính và đặt chuông!');
      } else if (pinToWidget) {
        showToast('Đã lưu và ghim lên màn hình chính');
      } else {
        showToast('Đã lưu ghi chú');
      }
    },
    [preferences, showToast]
  );

  const upsertNote = useCallback(
    (note: StickyNote) => {
      const updated = { ...note, updatedAt: Date.now() };
      setNotes((prev) => {
        const exists = prev.some((n) => n.id === updated.id);
        const next = exists
          ? prev.map((n) => (n.id === updated.id ? updated : n))
          : [updated, ...prev];
        persistNotes(next).catch(() => {});
        return next;
      });
      showToast('Đã cập nhật ghi chú');
    },
    [showToast]
  );

  const togglePinNote = useCallback(
    (noteId: string) => {
      Haptics.selectionAsync().catch(() => {});
      let nowPinned = false;
      setNotes((prev) => {
        const next = prev.map((n) => {
          if (n.id !== noteId) return n;
          nowPinned = !n.isPinnedToWidget;
          return {
            ...n,
            isPinnedToWidget: nowPinned,
            pinOrder: nowPinned ? 0 : n.pinOrder,
            updatedAt: Date.now(),
          };
        });
        persistNotes(next).catch(() => {});
        return next;
      });
      showToast(nowPinned ? 'Đã ghim lên Widget màn hình chính' : 'Đã bỏ ghim khỏi Widget');
    },
    [showToast]
  );

  const deleteNote = useCallback(
    (noteId: string) => {
      Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Medium).catch(() => {});
      setNotes((prev) => {
        const next = prev.filter((n) => n.id !== noteId);
        persistNotes(next).catch(() => {});
        return next;
      });
      showToast('Đã xóa ghi chú');
    },
    [showToast]
  );

  const updatePreferences = useCallback((patch: Partial<AppPreferences>) => {
    setPreferences((prev) => {
      const next = { ...prev, ...patch };
      persistPreferences(next).catch(() => {});
      return next;
    });
  }, []);

  const requestNotificationAccess = useCallback(async () => {
    const granted = await configureNotifications();
    setNotificationsGranted(granted);
    showToast(granted ? 'Đã bật quyền thông báo & chuông' : 'Hãy bật thông báo trong Cài đặt máy');
  }, [showToast]);

  const value = useMemo<AppStoreValue>(
    () => ({
      tasks,
      notes,
      preferences,
      isReady,
      notificationsGranted,
      toastMessage,
      upsertTask,
      toggleTask,
      snoozeTask,
      deleteTask,
      saveQuickNote,
      upsertNote,
      togglePinNote,
      deleteNote,
      updatePreferences,
      requestNotificationAccess,
      showToast,
    }),
    [
      tasks,
      notes,
      preferences,
      isReady,
      notificationsGranted,
      toastMessage,
      upsertTask,
      toggleTask,
      snoozeTask,
      deleteTask,
      saveQuickNote,
      upsertNote,
      togglePinNote,
      deleteNote,
      updatePreferences,
      requestNotificationAccess,
      showToast,
    ]
  );

  return <AppStoreContext.Provider value={value}>{children}</AppStoreContext.Provider>;
}

export function useAppStore(): AppStoreValue {
  const ctx = useContext(AppStoreContext);
  if (!ctx) {
    throw new Error('useAppStore must be used within AppStoreProvider');
  }
  return ctx;
}
