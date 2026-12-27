import React, { useMemo, useState } from 'react';
import { Pressable, ScrollView, StyleSheet, Text, TextInput, View } from 'react-native';
import {
  ALARM_SOUNDS,
  PRIORITY_META,
  QuickDeadlinePreset,
  ReminderTask,
  StickyColorId,
  StickyNote,
} from '../types/models';
import { useAdaptiveTheme } from '../theme/ThemeContext';
import { useAppStore } from '../store/AppStoreContext';
import {
  filterAndSortTasks,
  formatDateTimeShort,
  getNoteDisplayTitle,
  getPinnedNotesSorted,
  isTaskOverdue,
} from '../utils/taskHelpers';
import { CountdownPill } from '../components/CountdownPill';
import { AdaptiveButton } from '../components/AdaptiveButton';
import { StickyColorDropdown } from '../components/StickyColorDropdown';

const QUICK_PRESETS: { id: Exclude<QuickDeadlinePreset, 'none'>; label: string }[] = [
  { id: '15m', label: '+15p' },
  { id: '1h', label: '+1 giờ' },
  { id: 'tonight', label: 'Tối nay' },
  { id: 'tomorrow', label: 'Ngày mai' },
];

interface HomeScreenProps {
  onOpenNewTask: () => void;
  onEditTask: (task: ReminderTask) => void;
  onEditNote: (note: StickyNote) => void;
  onNavigateTab: (tab: 'tasks' | 'notes') => void;
}

export function HomeScreen({
  onOpenNewTask,
  onEditTask,
  onEditNote,
  onNavigateTab,
}: HomeScreenProps) {
  const { theme, metrics } = useAdaptiveTheme();
  const { tasks, notes, saveQuickNote, toggleTask, snoozeTask } = useAppStore();

  const [quickTitle, setQuickTitle] = useState('');
  const [quickContent, setQuickContent] = useState('');
  const [quickColor, setQuickColor] = useState<StickyColorId>('sunshine');
  const [pinToWidget, setPinToWidget] = useState(true);
  const [preset, setPreset] = useState<QuickDeadlinePreset>('none');
  const [customDateEnabled, setCustomDateEnabled] = useState(false);
  const [customDueAt, setCustomDueAt] = useState(() => Date.now() + 3600_000);

  const activeTasks = useMemo(() => filterAndSortTasks(tasks, 'active'), [tasks]);
  const urgentTask = activeTasks[0] ?? null;
  const pinnedNotes = useMemo(() => getPinnedNotesSorted(notes), [notes]);

  const stickyTheme = theme.sticky[quickColor];
  const canSaveQuick = quickTitle.trim().length > 0 || quickContent.trim().length > 0;
  const hasSchedule = customDateEnabled || preset !== 'none';

  const adjustCustomTime = (deltaMinutes: number) => {
    setCustomDueAt((prev) => Math.max(Date.now() + 5 * 60_000, prev + deltaMinutes * 60_000));
  };

  const handleSaveQuick = () => {
    if (!canSaveQuick) return;
    saveQuickNote({
      title: quickTitle,
      content: quickContent,
      color: quickColor,
      pinToWidget,
      deadlinePreset: customDateEnabled ? 'none' : preset,
      customDueAt: customDateEnabled ? customDueAt : null,
    });
    setQuickTitle('');
    setQuickContent('');
    setPreset('none');
    setCustomDateEnabled(false);
  };

  return (
    <ScrollView
      keyboardShouldPersistTaps="handled"
      contentContainerStyle={{
        paddingHorizontal: metrics.horizontalPadding,
        paddingTop: 10,
        paddingBottom: theme.platform === 'android' ? 104 : 32,
        gap: 16,
      }}
    >
      {/* Compact single-line header: Nhắc Việc cho Lê Tiến Dũng + "+ Tạo nhắc việc" */}
      <View style={styles.headerRow}>
        <Text
          numberOfLines={1}
          adjustsFontSizeToFit
          minimumFontScale={0.65}
          style={[styles.pageTitle, { color: theme.colors.text }]}
        >
          Nhắc Việc cho Lê Tiến Dũng
        </Text>
        <AdaptiveButton label="+ Tạo nhắc việc" compact onPress={onOpenNewTask} />
      </View>

      {/* 1. Instant Quick-Note Composer right on Home Screen */}
      <View
        style={[
          styles.composerCard,
          {
            backgroundColor: stickyTheme.bg,
            borderColor: stickyTheme.border,
            borderRadius: theme.radii.card,
            padding: metrics.cardPadding,
          },
        ]}
      >
        <View style={styles.composerTopRow}>
          <Text style={[styles.composerHeading, { color: stickyTheme.ink }]}>
            ✍️ Viết ghi chú nhanh
          </Text>
          <Pressable
            onPress={() => setPinToWidget((v) => !v)}
            hitSlop={8}
            style={[styles.pinToggle, { backgroundColor: stickyTheme.inputBg }]}
          >
            <Text style={[styles.pinToggleText, { color: pinToWidget ? stickyTheme.accent : stickyTheme.mutedInk }]}>
              {pinToWidget ? '📌 Ghim màn hình' : 'Không ghim'}
            </Text>
          </Pressable>
        </View>

        <TextInput
          value={quickTitle}
          onChangeText={setQuickTitle}
          placeholder="Tiêu đề ngắn (tùy chọn)..."
          placeholderTextColor={stickyTheme.mutedInk}
          style={[styles.composerTitleInput, { color: stickyTheme.ink }]}
        />

        <TextInput
          value={quickContent}
          onChangeText={setQuickContent}
          placeholder="Gõ ngay ý tưởng, việc cần nhớ..."
          placeholderTextColor={stickyTheme.mutedInk}
          multiline
          textAlignVertical="top"
          style={[
            styles.composerBodyInput,
            {
              color: stickyTheme.ink,
              backgroundColor: stickyTheme.inputBg,
              borderRadius: theme.radii.input,
            },
          ]}
        />

        {/* Custom Date & Time Picker button + 1-tap deadline presets (no "Chỉ ghi chú") */}
        <ScrollView horizontal showsHorizontalScrollIndicator={false} contentContainerStyle={styles.presetRow}>
          <Pressable
            onPress={() => {
              setCustomDateEnabled((v) => {
                const next = !v;
                if (next) {
                  setPreset('none');
                  if (customDueAt < Date.now()) setCustomDueAt(Date.now() + 3600_000);
                }
                return next;
              });
            }}
            style={[
              styles.presetChip,
              {
                backgroundColor: customDateEnabled ? stickyTheme.accent : stickyTheme.inputBg,
                borderRadius: theme.radii.chip,
              },
            ]}
          >
            <Text
              style={[
                styles.presetLabel,
                { color: customDateEnabled ? '#FFFFFF' : stickyTheme.ink },
              ]}
            >
              📅 {customDateEnabled ? formatDateTimeShort(customDueAt) : 'Chọn ngày giờ'}
            </Text>
          </Pressable>

          {QUICK_PRESETS.map((item) => {
            const active = !customDateEnabled && preset === item.id;
            return (
              <Pressable
                key={item.id}
                onPress={() => {
                  setCustomDateEnabled(false);
                  setPreset((prev) => (prev === item.id ? 'none' : item.id));
                }}
                style={[
                  styles.presetChip,
                  {
                    backgroundColor: active ? stickyTheme.accent : stickyTheme.inputBg,
                    borderRadius: theme.radii.chip,
                  },
                ]}
              >
                <Text
                  style={[
                    styles.presetLabel,
                    { color: active ? '#FFFFFF' : stickyTheme.ink },
                  ]}
                >
                  🔔 {item.label}
                </Text>
              </Pressable>
            );
          })}
        </ScrollView>

        {customDateEnabled && (
          <View
            style={[
              styles.dateStepperBox,
              { backgroundColor: stickyTheme.inputBg, borderRadius: theme.radii.input },
            ]}
          >
            <Text style={[styles.dateReadout, { color: stickyTheme.ink }]}>
              Hẹn lúc: {formatDateTimeShort(customDueAt)}
            </Text>
            <View style={styles.stepperBtns}>
              <Pressable onPress={() => adjustCustomTime(-30)} style={styles.stepBtn}>
                <Text style={[styles.stepBtnText, { color: stickyTheme.accent }]}>-30p</Text>
              </Pressable>
              <Pressable onPress={() => adjustCustomTime(30)} style={styles.stepBtn}>
                <Text style={[styles.stepBtnText, { color: stickyTheme.accent }]}>+30p</Text>
              </Pressable>
              <Pressable onPress={() => adjustCustomTime(1440)} style={styles.stepBtn}>
                <Text style={[styles.stepBtnText, { color: stickyTheme.accent }]}>+1 ngày</Text>
              </Pressable>
              <Pressable onPress={() => setCustomDateEnabled(false)} style={styles.stepBtn}>
                <Text style={[styles.stepBtnText, { color: stickyTheme.mutedInk }]}>✕</Text>
              </Pressable>
            </View>
          </View>
        )}

        {/* Bottom row: Single multi-color dropdown + Save button */}
        <View style={styles.composerBottomRow}>
          <View style={styles.flex1}>
            <StickyColorDropdown selectedColor={quickColor} onSelectColor={setQuickColor} />
          </View>

          <Pressable
            onPress={handleSaveQuick}
            disabled={!canSaveQuick}
            style={[
              styles.saveNoteBtn,
              {
                backgroundColor: stickyTheme.accent,
                borderRadius: theme.radii.button,
                opacity: canSaveQuick ? 1 : 0.45,
              },
            ]}
          >
            <Text style={styles.saveNoteText}>
              {hasSchedule ? 'Lưu & Báo hạn' : 'Lưu ghi chú'}
            </Text>
          </Pressable>
        </View>
      </View>

      {/* 2. Nearest Urgent Deadline Hero Card */}
      {urgentTask && (
        <View
          style={[
            styles.surfaceCard,
            {
              backgroundColor: theme.colors.surface,
              borderColor: isTaskOverdue(urgentTask) ? theme.colors.danger : theme.colors.border,
              borderWidth: isTaskOverdue(urgentTask) ? 1.5 : 1,
              borderRadius: theme.radii.card,
              padding: metrics.cardPadding,
            },
          ]}
        >
          <View style={styles.rowBetween}>
            <Text
              style={[
                styles.heroEyebrow,
                { color: isTaskOverdue(urgentTask) ? theme.colors.danger : theme.colors.warning },
              ]}
            >
              {isTaskOverdue(urgentTask) ? '⚠️ ĐANG QUÁ HẠN' : '🔥 HẠN CHÓT GẦN NHẤT'}
            </Text>
            <CountdownPill dueAt={urgentTask.dueAt} isCompleted={urgentTask.isCompleted} />
          </View>

          <Pressable onPress={() => onEditTask(urgentTask)} style={styles.heroBody}>
            <Text style={[styles.heroTitle, { color: theme.colors.text }]} numberOfLines={2}>
              {urgentTask.title}
            </Text>
            <Text style={[styles.heroMeta, { color: theme.colors.textSecondary }]}>
              ⏰ {formatDateTimeShort(urgentTask.dueAt)} • 🔔{' '}
              {ALARM_SOUNDS.find((s) => s.id === urgentTask.alarmSound)?.title ?? 'Chuông'}
            </Text>
          </Pressable>

          <View style={styles.heroActions}>
            <AdaptiveButton
              label="✓ Hoàn thành"
              variant="tonal"
              compact
              onPress={() => toggleTask(urgentTask.id)}
              style={styles.flex1}
            />
            <AdaptiveButton
              label={`+${urgentTask.snoozeMinutes}p Báo lại`}
              variant="ghost"
              compact
              onPress={() => snoozeTask(urgentTask.id, urgentTask.snoozeMinutes)}
            />
          </View>
        </View>
      )}

      {/* 3. Upcoming Today Checklist */}
      <View style={styles.sectionBlock}>
        <View style={styles.rowBetween}>
          <Text style={[styles.sectionTitle, { color: theme.colors.text, fontSize: metrics.sectionFontSize }]}>
            Nhắc việc sắp tới ({activeTasks.length})
          </Text>
          <Pressable onPress={() => onNavigateTab('tasks')} hitSlop={8}>
            <Text style={[styles.linkText, { color: theme.colors.primary }]}>Xem tất cả</Text>
          </Pressable>
        </View>

        {activeTasks.length === 0 ? (
          <View
            style={[
              styles.surfaceCard,
              {
                backgroundColor: theme.colors.surface,
                borderColor: theme.colors.border,
                borderRadius: theme.radii.card,
                padding: metrics.cardPadding,
              },
            ]}
          >
            <Text style={[styles.emptyTitle, { color: theme.colors.text }]}>
              🎉 Tuyệt vời! Không còn việc gấp
            </Text>
            <Text style={[styles.emptySub, { color: theme.colors.textSecondary }]}>
              Viết ghi chú nhanh ở trên hoặc tạo nhắc việc mới có chuông báo.
            </Text>
          </View>
        ) : (
          <View style={styles.listGap}>
            {activeTasks.slice(0, 3).map((task) => (
              <View
                key={task.id}
                style={[
                  styles.taskRow,
                  {
                    backgroundColor: theme.colors.surface,
                    borderColor: theme.colors.border,
                    borderRadius: theme.radii.card,
                  },
                ]}
              >
                <Pressable
                  onPress={() => toggleTask(task.id)}
                  hitSlop={8}
                  style={styles.checkTouch}
                  accessibilityLabel={`Đánh dấu hoàn thành ${task.title}`}
                >
                  <View
                    style={[
                      styles.checkCircle,
                      { borderColor: PRIORITY_META[task.priority].color },
                    ]}
                  />
                </Pressable>

                <Pressable onPress={() => onEditTask(task)} style={styles.flex1}>
                  <Text style={[styles.taskTitle, { color: theme.colors.text }]} numberOfLines={1}>
                    {task.title}
                  </Text>
                  <Text style={[styles.taskMeta, { color: theme.colors.textSecondary }]}>
                    {formatDateTimeShort(task.dueAt)}
                  </Text>
                </Pressable>

                <CountdownPill dueAt={task.dueAt} isCompleted={task.isCompleted} compact />
              </View>
            ))}
          </View>
        )}
      </View>

      {/* 4. Pinned Sticky Notes Carousel */}
      <View style={styles.sectionBlock}>
        <View style={styles.rowBetween}>
          <Text style={[styles.sectionTitle, { color: theme.colors.text, fontSize: metrics.sectionFontSize }]}>
            📌 Đang ghim màn hình chính ({pinnedNotes.length})
          </Text>
          <Pressable onPress={() => onNavigateTab('notes')} hitSlop={8}>
            <Text style={[styles.linkText, { color: theme.colors.primary }]}>Quản lý</Text>
          </Pressable>
        </View>

        <ScrollView horizontal showsHorizontalScrollIndicator={false} contentContainerStyle={styles.pinnedRow}>
          {pinnedNotes.map((note) => {
            const p = theme.sticky[note.color];
            return (
              <Pressable
                key={note.id}
                onPress={() => onEditNote(note)}
                style={[
                  styles.pinnedCard,
                  {
                    backgroundColor: p.bg,
                    borderColor: p.border,
                    borderRadius: theme.radii.card,
                  },
                ]}
              >
                <Text style={[styles.pinnedTitle, { color: p.ink }]} numberOfLines={1}>
                  {getNoteDisplayTitle(note)}
                </Text>
                <Text style={[styles.pinnedBody, { color: p.mutedInk }]} numberOfLines={4}>
                  {note.content}
                </Text>
              </Pressable>
            );
          })}
        </ScrollView>
      </View>
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  headerRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    gap: 8,
  },
  pageTitle: {
    fontSize: 18,
    fontWeight: '800',
    letterSpacing: -0.3,
    flex: 1,
  },
  composerCard: {
    borderWidth: 1,
    gap: 10,
  },
  composerTopRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
  },
  composerHeading: {
    fontSize: 15,
    fontWeight: '800',
  },
  pinToggle: {
    paddingHorizontal: 10,
    paddingVertical: 6,
    borderRadius: 999,
  },
  pinToggleText: {
    fontSize: 12,
    fontWeight: '700',
  },
  composerTitleInput: {
    fontSize: 15,
    fontWeight: '700',
    paddingVertical: 2,
  },
  composerBodyInput: {
    minHeight: 74,
    padding: 10,
    fontSize: 14,
    lineHeight: 20,
  },
  presetRow: {
    gap: 8,
  },
  presetChip: {
    minHeight: 34,
    paddingHorizontal: 12,
    justifyContent: 'center',
  },
  presetLabel: {
    fontSize: 12,
    fontWeight: '700',
  },
  dateStepperBox: {
    padding: 10,
    gap: 8,
  },
  dateReadout: {
    fontSize: 12,
    fontWeight: '700',
  },
  stepperBtns: {
    flexDirection: 'row',
    gap: 8,
  },
  stepBtn: {
    paddingHorizontal: 10,
    paddingVertical: 5,
    borderRadius: 8,
    backgroundColor: 'rgba(255,255,255,0.65)',
  },
  stepBtnText: {
    fontSize: 12,
    fontWeight: '800',
  },
  composerBottomRow: {
    flexDirection: 'row',
    alignItems: 'flex-start',
    justifyContent: 'space-between',
    gap: 10,
  },
  saveNoteBtn: {
    minHeight: 40,
    paddingHorizontal: 14,
    alignItems: 'center',
    justifyContent: 'center',
  },
  saveNoteText: {
    color: '#FFFFFF',
    fontSize: 13,
    fontWeight: '700',
  },
  surfaceCard: {
    borderWidth: 1,
    gap: 10,
  },
  rowBetween: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    gap: 8,
  },
  heroEyebrow: {
    fontSize: 11,
    fontWeight: '800',
    letterSpacing: 0.5,
  },
  heroBody: {
    gap: 4,
  },
  heroTitle: {
    fontSize: 17,
    fontWeight: '800',
    lineHeight: 22,
  },
  heroMeta: {
    fontSize: 13,
  },
  heroActions: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
    marginTop: 2,
  },
  sectionBlock: {
    gap: 10,
  },
  sectionTitle: {
    fontWeight: '800',
  },
  linkText: {
    fontSize: 13,
    fontWeight: '700',
  },
  listGap: {
    gap: 8,
  },
  taskRow: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingVertical: 10,
    paddingHorizontal: 12,
    borderWidth: 1,
    gap: 10,
  },
  checkTouch: {
    width: 36,
    height: 36,
    alignItems: 'center',
    justifyContent: 'center',
  },
  checkCircle: {
    width: 24,
    height: 24,
    borderRadius: 12,
    borderWidth: 2.2,
  },
  taskTitle: {
    fontSize: 14,
    fontWeight: '700',
  },
  taskMeta: {
    fontSize: 12,
    marginTop: 2,
  },
  pinnedRow: {
    gap: 10,
  },
  pinnedCard: {
    width: 168,
    minHeight: 124,
    padding: 13,
    borderWidth: 1,
    gap: 6,
  },
  pinnedTitle: {
    fontSize: 14,
    fontWeight: '800',
  },
  pinnedBody: {
    fontSize: 12,
    lineHeight: 17,
  },
  emptyTitle: {
    fontSize: 15,
    fontWeight: '700',
  },
  emptySub: {
    fontSize: 13,
  },
  flex1: { flex: 1 },
});
