import React, { useEffect, useState } from 'react';
import { Pressable, ScrollView, StyleSheet, Switch, Text, TextInput, View } from 'react-native';
import {
  ADVANCE_META,
  AdvanceReminderMinutes,
  ALARM_SOUNDS,
  AlarmSoundId,
  AppPreferences,
  PRIORITY_META,
  ReminderTask,
  REPEAT_META,
  RepeatRule,
  TaskPriority,
} from '../types/models';
import { useAdaptiveTheme } from '../theme/ThemeContext';
import { previewAlarmSound } from '../services/notifications';
import { BottomSheetModal } from './BottomSheetModal';
import { AdaptiveButton } from './AdaptiveButton';

const DUE_OFFSETS = [
  { label: '+15 phút', minutes: 15 },
  { label: '+45 phút', minutes: 45 },
  { label: '+2 giờ', minutes: 120 },
  { label: 'Ngày mai', minutes: 24 * 60 },
];

const PRIORITIES: TaskPriority[] = ['urgent', 'high', 'medium', 'low'];
const REPEATS: RepeatRule[] = ['none', 'daily', 'weekly', 'monthly'];
const ADVANCES: AdvanceReminderMinutes[] = [15, 60, 1440];
const SNOOZES = [5, 10, 15, 30];

interface TaskEditorSheetProps {
  visible: boolean;
  task: ReminderTask | null;
  preferences: AppPreferences;
  onClose: () => void;
  onSave: (task: ReminderTask) => void;
  onDelete?: (taskId: string) => void;
}

export function TaskEditorSheet({
  visible,
  task,
  preferences,
  onClose,
  onSave,
  onDelete,
}: TaskEditorSheetProps) {
  const { theme } = useAdaptiveTheme();

  const [title, setTitle] = useState('');
  const [notes, setNotes] = useState('');
  const [dueAt, setDueAt] = useState(() => Date.now() + 45 * 60_000);
  const [selectedOffset, setSelectedOffset] = useState<number | null>(45);
  const [priority, setPriority] = useState<TaskPriority>('high');
  const [repeatRule, setRepeatRule] = useState<RepeatRule>('none');
  const [advanceAlerts, setAdvanceAlerts] = useState<AdvanceReminderMinutes[]>([15, 60]);
  const [alarmSound, setAlarmSound] = useState<AlarmSoundId>('gentle_chime');
  const [isTimeSensitive, setIsTimeSensitive] = useState(true);
  const [snoozeMinutes, setSnoozeMinutes] = useState(10);

  useEffect(() => {
    if (!visible) return;
    if (task) {
      setTitle(task.title);
      setNotes(task.notes);
      setDueAt(task.dueAt);
      setSelectedOffset(null);
      setPriority(task.priority);
      setRepeatRule(task.repeatRule);
      setAdvanceAlerts(task.advanceAlerts);
      setAlarmSound(task.alarmSound);
      setIsTimeSensitive(task.isTimeSensitive);
      setSnoozeMinutes(task.snoozeMinutes);
    } else {
      setTitle('');
      setNotes('');
      setDueAt(Date.now() + 45 * 60_000);
      setSelectedOffset(45);
      setPriority('high');
      setRepeatRule('none');
      setAdvanceAlerts(preferences.defaultAdvanceAlerts);
      setAlarmSound(preferences.defaultSound);
      setIsTimeSensitive(preferences.defaultTimeSensitive);
      setSnoozeMinutes(preferences.defaultSnoozeMinutes);
    }
  }, [visible, task, preferences]);

  const toggleAdvance = (m: AdvanceReminderMinutes) => {
    setAdvanceAlerts((prev) =>
      prev.includes(m) ? prev.filter((x) => x !== m) : [...prev, m].sort((a, b) => a - b)
    );
  };

  const canSave = title.trim().length > 0;

  const handleSave = () => {
    if (!canSave) return;
    const now = Date.now();
    onSave({
      id: task?.id ?? `task_${now}`,
      title: title.trim(),
      notes: notes.trim(),
      dueAt,
      isCompleted: task?.isCompleted ?? false,
      completedAt: task?.completedAt ?? null,
      priority,
      repeatRule,
      advanceAlerts,
      alarmSound,
      isTimeSensitive,
      snoozeMinutes,
      tags: task?.tags ?? [],
      createdAt: task?.createdAt ?? now,
      updatedAt: now,
    });
    onClose();
  };

  return (
    <BottomSheetModal
      visible={visible}
      title={task ? 'Chỉnh sửa nhắc việc' : 'Tạo nhắc việc & Báo hạn'}
      onClose={onClose}
      rightActionLabel="Lưu"
      onRightAction={handleSave}
      rightActionDisabled={!canSave}
    >
      <View
        style={[
          styles.card,
          { backgroundColor: theme.colors.surfaceElevated, borderRadius: theme.radii.input },
        ]}
      >
        <TextInput
          value={title}
          onChangeText={setTitle}
          placeholder="Tên công việc hoặc hạn chót..."
          placeholderTextColor={theme.colors.textMuted}
          autoFocus={!task}
          style={[styles.titleInput, { color: theme.colors.text }]}
        />
        <View style={[styles.divider, { backgroundColor: theme.colors.border }]} />
        <TextInput
          value={notes}
          onChangeText={setNotes}
          placeholder="Ghi chú chi tiết (tùy chọn)..."
          placeholderTextColor={theme.colors.textMuted}
          multiline
          style={[styles.notesInput, { color: theme.colors.textSecondary }]}
        />
      </View>

      {/* Due time quick presets */}
      <View style={styles.section}>
        <Text style={[styles.sectionLabel, { color: theme.colors.textSecondary }]}>
          Hạn chót nhanh
        </Text>
        <View style={styles.wrapRow}>
          {DUE_OFFSETS.map((item) => {
            const active = selectedOffset === item.minutes;
            return (
              <Pressable
                key={item.minutes}
                onPress={() => {
                  setSelectedOffset(item.minutes);
                  setDueAt(Date.now() + item.minutes * 60_000);
                }}
                style={[
                  styles.chip,
                  {
                    borderRadius: theme.radii.chip,
                    backgroundColor: active ? theme.colors.primary : theme.colors.surfaceElevated,
                  },
                ]}
              >
                <Text
                  style={[
                    styles.chipText,
                    { color: active ? theme.colors.primaryOn : theme.colors.text },
                  ]}
                >
                  ⏰ {item.label}
                </Text>
              </Pressable>
            );
          })}
        </View>
      </View>

      {/* Priority */}
      <View style={styles.section}>
        <Text style={[styles.sectionLabel, { color: theme.colors.textSecondary }]}>
          Mức ưu tiên
        </Text>
        <View style={styles.wrapRow}>
          {PRIORITIES.map((p) => {
            const meta = PRIORITY_META[p];
            const active = priority === p;
            return (
              <Pressable
                key={p}
                onPress={() => setPriority(p)}
                style={[
                  styles.chip,
                  {
                    borderRadius: theme.radii.chip,
                    backgroundColor: active ? meta.color : theme.colors.surfaceElevated,
                  },
                ]}
              >
                <Text style={[styles.chipText, { color: active ? '#FFFFFF' : theme.colors.text }]}>
                  {meta.emoji} {meta.label}
                </Text>
              </Pressable>
            );
          })}
        </View>
      </View>

      {/* Repeat & Advance */}
      <View style={styles.section}>
        <Text style={[styles.sectionLabel, { color: theme.colors.textSecondary }]}>
          Lặp lại định kỳ
        </Text>
        <ScrollView horizontal showsHorizontalScrollIndicator={false} contentContainerStyle={styles.hRow}>
          {REPEATS.map((r) => {
            const active = repeatRule === r;
            return (
              <Pressable
                key={r}
                onPress={() => setRepeatRule(r)}
                style={[
                  styles.chip,
                  {
                    borderRadius: theme.radii.chip,
                    backgroundColor: active ? theme.colors.primary : theme.colors.surfaceElevated,
                  },
                ]}
              >
                <Text
                  style={[
                    styles.chipText,
                    { color: active ? theme.colors.primaryOn : theme.colors.text },
                  ]}
                >
                  {REPEAT_META[r].label}
                </Text>
              </Pressable>
            );
          })}
        </ScrollView>
      </View>

      <View style={styles.section}>
        <Text style={[styles.sectionLabel, { color: theme.colors.textSecondary }]}>
          Báo trước hạn
        </Text>
        <View style={styles.wrapRow}>
          {ADVANCES.map((m) => {
            const active = advanceAlerts.includes(m);
            return (
              <Pressable
                key={m}
                onPress={() => toggleAdvance(m)}
                style={[
                  styles.chip,
                  {
                    borderRadius: theme.radii.chip,
                    backgroundColor: active ? theme.colors.primaryContainer : theme.colors.surfaceElevated,
                    borderWidth: 1,
                    borderColor: active ? theme.colors.primary : 'transparent',
                  },
                ]}
              >
                <Text
                  style={[
                    styles.chipText,
                    { color: active ? theme.colors.primaryOnContainer : theme.colors.text },
                  ]}
                >
                  {active ? '✓ ' : ''}
                  {ADVANCE_META[m].label}
                </Text>
              </Pressable>
            );
          })}
        </View>
      </View>

      {/* Sound picker with live preview */}
      <View style={styles.section}>
        <Text style={[styles.sectionLabel, { color: theme.colors.textSecondary }]}>
          Âm thanh chuông báo (chạm 🔊 nghe thử)
        </Text>
        <View style={[styles.card, { backgroundColor: theme.colors.surfaceElevated, borderRadius: theme.radii.input }]}>
          {ALARM_SOUNDS.map((sound, idx) => {
            const active = alarmSound === sound.id;
            return (
              <View
                key={sound.id}
                style={[
                  styles.soundRow,
                  idx > 0 && { borderTopWidth: StyleSheet.hairlineWidth, borderTopColor: theme.colors.border },
                ]}
              >
                <Pressable
                  onPress={() => {
                    setAlarmSound(sound.id);
                    previewAlarmSound(sound.id);
                  }}
                  style={styles.soundSelect}
                >
                  <Text style={styles.soundRadio}>{active ? '🟣' : '⚪'}</Text>
                  <View style={styles.flex1}>
                    <Text style={[styles.soundTitle, { color: theme.colors.text }]}>{sound.title}</Text>
                    <Text style={[styles.soundSub, { color: theme.colors.textMuted }]}>{sound.subtitle}</Text>
                  </View>
                </Pressable>
                <Pressable
                  onPress={() => previewAlarmSound(sound.id)}
                  hitSlop={8}
                  style={[styles.playBtn, { backgroundColor: theme.colors.primaryContainer }]}
                >
                  <Text style={{ color: theme.colors.primaryOnContainer, fontSize: 13 }}>🔊</Text>
                </Pressable>
              </View>
            );
          })}
        </View>
      </View>

      {/* Time-Sensitive & Snooze */}
      <View style={[styles.switchRow, { backgroundColor: theme.colors.surfaceElevated, borderRadius: theme.radii.input }]}>
        <View style={styles.flex1}>
          <Text style={[styles.soundTitle, { color: theme.colors.text }]}>
            ⚡ Báo khẩn cấp (Time-Sensitive)
          </Text>
          <Text style={[styles.soundSub, { color: theme.colors.textSecondary }]}>
            Xuyên chế độ Không làm phiền & tự nhắc lại khi quá hạn 5p, 15p
          </Text>
        </View>
        <Switch
          value={isTimeSensitive}
          onValueChange={setIsTimeSensitive}
          trackColor={{ false: theme.colors.border, true: theme.colors.warning }}
        />
      </View>

      <View style={styles.section}>
        <Text style={[styles.sectionLabel, { color: theme.colors.textSecondary }]}>
          Thời gian Báo lại (Snooze)
        </Text>
        <View style={styles.wrapRow}>
          {SNOOZES.map((m) => {
            const active = snoozeMinutes === m;
            return (
              <Pressable
                key={m}
                onPress={() => setSnoozeMinutes(m)}
                style={[
                  styles.chip,
                  {
                    borderRadius: theme.radii.chip,
                    backgroundColor: active ? theme.colors.primary : theme.colors.surfaceElevated,
                  },
                ]}
              >
                <Text style={[styles.chipText, { color: active ? theme.colors.primaryOn : theme.colors.text }]}>
                  +{m} phút
                </Text>
              </Pressable>
            );
          })}
        </View>
      </View>

      {task && onDelete && (
        <AdaptiveButton
          label="Xóa nhắc việc này"
          variant="danger"
          onPress={() => {
            onDelete(task.id);
            onClose();
          }}
        />
      )}
    </BottomSheetModal>
  );
}

const styles = StyleSheet.create({
  card: {
    padding: 12,
    gap: 8,
  },
  titleInput: {
    fontSize: 16,
    fontWeight: '700',
    paddingVertical: 4,
  },
  divider: {
    height: StyleSheet.hairlineWidth,
  },
  notesInput: {
    fontSize: 14,
    minHeight: 54,
    textAlignVertical: 'top',
  },
  section: {
    gap: 8,
  },
  sectionLabel: {
    fontSize: 12,
    fontWeight: '700',
  },
  wrapRow: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: 8,
  },
  hRow: {
    gap: 8,
  },
  chip: {
    minHeight: 38,
    paddingHorizontal: 13,
    justifyContent: 'center',
  },
  chipText: {
    fontSize: 13,
    fontWeight: '700',
  },
  soundRow: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingVertical: 8,
    gap: 8,
  },
  soundSelect: {
    flex: 1,
    flexDirection: 'row',
    alignItems: 'center',
    gap: 10,
  },
  soundRadio: { fontSize: 14 },
  soundTitle: { fontSize: 14, fontWeight: '700' },
  soundSub: { fontSize: 12 },
  playBtn: {
    width: 38,
    height: 38,
    borderRadius: 19,
    alignItems: 'center',
    justifyContent: 'center',
  },
  switchRow: {
    flexDirection: 'row',
    alignItems: 'center',
    padding: 14,
    gap: 12,
  },
  flex1: { flex: 1 },
});
