import React, { useMemo, useState } from 'react';
import { Pressable, ScrollView, StyleSheet, Text, TextInput, View } from 'react-native';
import {
  ADVANCE_META,
  PRIORITY_META,
  ReminderTask,
  REPEAT_META,
  TaskFilter,
} from '../types/models';
import { useAdaptiveTheme } from '../theme/ThemeContext';
import { useAppStore } from '../store/AppStoreContext';
import { filterAndSortTasks, formatDateTimeShort, isTaskOverdue } from '../utils/taskHelpers';
import { CountdownPill } from '../components/CountdownPill';
import { AdaptiveButton } from '../components/AdaptiveButton';

const FILTERS: { id: TaskFilter; label: string }[] = [
  { id: 'active', label: 'Cần làm' },
  { id: 'today', label: 'Hôm nay' },
  { id: 'overdue', label: 'Quá hạn' },
  { id: 'upcoming', label: 'Sắp tới' },
  { id: 'completed', label: 'Đã xong' },
];

interface TasksScreenProps {
  onOpenNewTask: () => void;
  onEditTask: (task: ReminderTask) => void;
}

export function TasksScreen({ onOpenNewTask, onEditTask }: TasksScreenProps) {
  const { theme, metrics } = useAdaptiveTheme();
  const { tasks, toggleTask, snoozeTask } = useAppStore();
  const [filter, setFilter] = useState<TaskFilter>('active');
  const [query, setQuery] = useState('');

  const visibleTasks = useMemo(
    () => filterAndSortTasks(tasks, filter, query),
    [tasks, filter, query]
  );

  return (
    <ScrollView
      keyboardShouldPersistTaps="handled"
      contentContainerStyle={{
        paddingHorizontal: metrics.horizontalPadding,
        paddingTop: 10,
        paddingBottom: theme.platform === 'android' ? 104 : 32,
        gap: 14,
      }}
    >
      <View style={styles.headerRow}>
        <Text style={[styles.pageTitle, { color: theme.colors.text, fontSize: metrics.titleFontSize }]}>
          Nhắc việc & Báo hạn
        </Text>
        {theme.platform === 'ios' && (
          <AdaptiveButton label="+ Tạo mới" compact onPress={onOpenNewTask} />
        )}
      </View>

      {/* Search bar */}
      <View
        style={[
          styles.searchBox,
          {
            backgroundColor: theme.colors.surface,
            borderColor: theme.colors.border,
            borderRadius: theme.radii.input,
          },
        ]}
      >
        <Text style={styles.searchIcon}>🔍</Text>
        <TextInput
          value={query}
          onChangeText={setQuery}
          placeholder="Tìm công việc, thẻ tag..."
          placeholderTextColor={theme.colors.textMuted}
          style={[styles.searchInput, { color: theme.colors.text }]}
        />
        {query.length > 0 && (
          <Pressable onPress={() => setQuery('')} hitSlop={8}>
            <Text style={{ color: theme.colors.textMuted, fontSize: 15 }}>✕</Text>
          </Pressable>
        )}
      </View>

      {/* Horizontal Filter Pills (>= 40px touch height) */}
      <ScrollView horizontal showsHorizontalScrollIndicator={false} contentContainerStyle={styles.filterRow}>
        {FILTERS.map((item) => {
          const active = filter === item.id;
          return (
            <Pressable
              key={item.id}
              onPress={() => setFilter(item.id)}
              style={[
                styles.filterChip,
                {
                  borderRadius: theme.radii.chip,
                  backgroundColor: active ? theme.colors.primary : theme.colors.surface,
                  borderColor: active ? theme.colors.primary : theme.colors.border,
                },
              ]}
            >
              <Text
                style={[
                  styles.filterText,
                  { color: active ? theme.colors.primaryOn : theme.colors.text },
                ]}
              >
                {item.label}
              </Text>
            </Pressable>
          );
        })}
      </ScrollView>

      {visibleTasks.length === 0 ? (
        <View
          style={[
            styles.emptyCard,
            {
              backgroundColor: theme.colors.surface,
              borderColor: theme.colors.border,
              borderRadius: theme.radii.card,
            },
          ]}
        >
          <Text style={styles.emptyEmoji}>🔔</Text>
          <Text style={[styles.emptyTitle, { color: theme.colors.text }]}>
            Không có nhắc việc trong mục này
          </Text>
          <Text style={[styles.emptySub, { color: theme.colors.textSecondary }]}>
            Chạm nút tạo mới để hẹn giờ, báo trước hạn và chọn chuông báo.
          </Text>
        </View>
      ) : (
        <View style={styles.listGap}>
          {visibleTasks.map((task) => {
            const overdue = isTaskOverdue(task);
            const repeatLabel = REPEAT_META[task.repeatRule].shortLabel;
            return (
              <View
                key={task.id}
                style={[
                  styles.taskCard,
                  {
                    backgroundColor: theme.colors.surface,
                    borderColor: overdue ? theme.colors.danger : theme.colors.border,
                    borderRadius: theme.radii.card,
                    padding: metrics.cardPadding,
                  },
                ]}
              >
                <View style={styles.taskTop}>
                  <Pressable
                    onPress={() => toggleTask(task.id)}
                    hitSlop={8}
                    style={styles.checkTouch}
                    accessibilityLabel={`Hoàn thành ${task.title}`}
                  >
                    <View
                      style={[
                        styles.checkCircle,
                        {
                          borderColor: task.isCompleted
                            ? theme.colors.success
                            : PRIORITY_META[task.priority].color,
                          backgroundColor: task.isCompleted ? theme.colors.success : 'transparent',
                        },
                      ]}
                    >
                      {task.isCompleted && <Text style={styles.checkMark}>✓</Text>}
                    </View>
                  </Pressable>

                  <Pressable onPress={() => onEditTask(task)} style={styles.flex1}>
                    <View style={styles.titleRow}>
                      <Text
                        numberOfLines={2}
                        style={[
                          styles.taskTitle,
                          {
                            color: task.isCompleted ? theme.colors.textMuted : theme.colors.text,
                            textDecorationLine: task.isCompleted ? 'line-through' : 'none',
                          },
                        ]}
                      >
                        {task.title}
                      </Text>
                      <CountdownPill dueAt={task.dueAt} isCompleted={task.isCompleted} compact />
                    </View>

                    {task.notes.length > 0 && (
                      <Text
                        numberOfLines={2}
                        style={[styles.taskNotes, { color: theme.colors.textSecondary }]}
                      >
                        {task.notes}
                      </Text>
                    )}

                    <View style={styles.metaRow}>
                      <Text style={[styles.metaChip, { color: overdue ? theme.colors.danger : theme.colors.textMuted }]}>
                        ⏰ {formatDateTimeShort(task.dueAt)}
                      </Text>
                      {repeatLabel && (
                        <Text style={[styles.metaChip, { color: theme.colors.primary }]}>
                          🔁 {repeatLabel}
                        </Text>
                      )}
                      {task.isTimeSensitive && (
                        <Text style={[styles.metaChip, { color: theme.colors.warning }]}>
                          ⚡ Gấp
                        </Text>
                      )}
                      {task.advanceAlerts.length > 0 && (
                        <Text style={[styles.metaChip, { color: theme.colors.textMuted }]}>
                          {task.advanceAlerts.map((m) => ADVANCE_META[m].shortLabel).join(', ')}
                        </Text>
                      )}
                    </View>
                  </Pressable>
                </View>

                {!task.isCompleted && (
                  <View style={[styles.quickBar, { borderTopColor: theme.colors.border }]}>
                    <Pressable
                      onPress={() => snoozeTask(task.id, 15)}
                      style={[styles.miniBtn, { backgroundColor: theme.colors.warningBg }]}
                    >
                      <Text style={[styles.miniBtnText, { color: theme.colors.warning }]}>
                        💤 Báo lại +15p
                      </Text>
                    </Pressable>
                    <Pressable
                      onPress={() => onEditTask(task)}
                      style={[styles.miniBtn, { backgroundColor: theme.colors.surfaceElevated }]}
                    >
                      <Text style={[styles.miniBtnText, { color: theme.colors.textSecondary }]}>
                        Chi tiết & Chuông
                      </Text>
                    </Pressable>
                  </View>
                )}
              </View>
            );
          })}
        </View>
      )}
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  headerRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    gap: 12,
  },
  pageTitle: {
    fontWeight: '800',
    letterSpacing: -0.4,
    flex: 1,
  },
  searchBox: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: 12,
    minHeight: 46,
    borderWidth: 1,
    gap: 8,
  },
  searchIcon: { fontSize: 15 },
  searchInput: {
    flex: 1,
    fontSize: 15,
    paddingVertical: 8,
  },
  filterRow: {
    gap: 8,
  },
  filterChip: {
    minHeight: 40,
    paddingHorizontal: 15,
    borderWidth: 1,
    justifyContent: 'center',
  },
  filterText: {
    fontSize: 13,
    fontWeight: '700',
  },
  emptyCard: {
    borderWidth: 1,
    padding: 28,
    alignItems: 'center',
    gap: 6,
  },
  emptyEmoji: { fontSize: 30 },
  emptyTitle: { fontSize: 16, fontWeight: '700' },
  emptySub: { fontSize: 13, textAlign: 'center' },
  listGap: { gap: 10 },
  taskCard: {
    borderWidth: 1,
    gap: 10,
  },
  taskTop: {
    flexDirection: 'row',
    alignItems: 'flex-start',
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
    alignItems: 'center',
    justifyContent: 'center',
  },
  checkMark: {
    color: '#FFFFFF',
    fontSize: 13,
    fontWeight: '800',
  },
  titleRow: {
    flexDirection: 'row',
    alignItems: 'flex-start',
    justifyContent: 'space-between',
    gap: 8,
  },
  taskTitle: {
    flex: 1,
    fontSize: 15,
    fontWeight: '700',
    lineHeight: 20,
  },
  taskNotes: {
    fontSize: 13,
    marginTop: 4,
    lineHeight: 18,
  },
  metaRow: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: 8,
    marginTop: 7,
  },
  metaChip: {
    fontSize: 12,
    fontWeight: '600',
  },
  quickBar: {
    flexDirection: 'row',
    gap: 8,
    paddingTop: 10,
    borderTopWidth: StyleSheet.hairlineWidth,
  },
  miniBtn: {
    minHeight: 34,
    paddingHorizontal: 12,
    borderRadius: 999,
    justifyContent: 'center',
  },
  miniBtnText: {
    fontSize: 12,
    fontWeight: '700',
  },
  flex1: { flex: 1 },
});
