import React, { useEffect, useState } from 'react';
import { Pressable, ScrollView, StyleSheet, Switch, Text, TextInput, View } from 'react-native';
import { QuickDeadlinePreset, StickyColorId, StickyNote } from '../types/models';
import { useAdaptiveTheme } from '../theme/ThemeContext';
import { BottomSheetModal } from './BottomSheetModal';
import { AdaptiveButton } from './AdaptiveButton';

const COLOR_ORDER: StickyColorId[] = ['sunshine', 'mint', 'sky', 'lavender', 'peach', 'rose'];

const PRESETS: { id: QuickDeadlinePreset; label: string }[] = [
  { id: 'none', label: 'Chỉ ghi chú' },
  { id: '15m', label: '+15 phút' },
  { id: '1h', label: '+1 giờ' },
  { id: 'tonight', label: 'Tối nay 20:00' },
  { id: 'tomorrow', label: 'Ngày mai 09:00' },
];

interface QuickNoteSheetProps {
  visible: boolean;
  editingNote?: StickyNote | null;
  onClose: () => void;
  onSaveNew: (params: {
    title: string;
    content: string;
    color: StickyColorId;
    pinToWidget: boolean;
    deadlinePreset: QuickDeadlinePreset;
  }) => void;
  onUpdateExisting?: (note: StickyNote) => void;
  onDeleteExisting?: (noteId: string) => void;
  onConvertToTask?: (note: StickyNote) => void;
}

export function QuickNoteSheet({
  visible,
  editingNote,
  onClose,
  onSaveNew,
  onUpdateExisting,
  onDeleteExisting,
  onConvertToTask,
}: QuickNoteSheetProps) {
  const { theme } = useAdaptiveTheme();

  const [title, setTitle] = useState('');
  const [content, setContent] = useState('');
  const [color, setColor] = useState<StickyColorId>('sunshine');
  const [pinToWidget, setPinToWidget] = useState(true);
  const [preset, setPreset] = useState<QuickDeadlinePreset>('none');

  useEffect(() => {
    if (!visible) return;
    if (editingNote) {
      setTitle(editingNote.title);
      setContent(editingNote.content);
      setColor(editingNote.color);
      setPinToWidget(editingNote.isPinnedToWidget);
      setPreset('none');
    } else {
      setTitle('');
      setContent('');
      setColor('sunshine');
      setPinToWidget(true);
      setPreset('none');
    }
  }, [visible, editingNote]);

  const sticky = theme.sticky[color];
  const canSave = title.trim().length > 0 || content.trim().length > 0;

  const handleSave = () => {
    if (!canSave) return;
    if (editingNote && onUpdateExisting) {
      onUpdateExisting({
        ...editingNote,
        title: title.trim(),
        content: content.trim(),
        color,
        isPinnedToWidget: pinToWidget,
      });
    } else {
      onSaveNew({
        title,
        content,
        color,
        pinToWidget,
        deadlinePreset: preset,
      });
    }
    onClose();
  };

  return (
    <BottomSheetModal
      visible={visible}
      title={editingNote ? 'Chỉnh sửa ghi chú' : 'Ghi chú nhanh'}
      onClose={onClose}
      rightActionLabel="Lưu"
      onRightAction={handleSave}
      rightActionDisabled={!canSave}
    >
      <View
        style={[
          styles.noteBox,
          {
            backgroundColor: sticky.bg,
            borderColor: sticky.border,
            borderRadius: theme.radii.card,
          },
        ]}
      >
        <TextInput
          value={title}
          onChangeText={setTitle}
          placeholder="Tiêu đề ngắn (tùy chọn)..."
          placeholderTextColor={sticky.mutedInk}
          style={[styles.titleInput, { color: sticky.ink }]}
        />
        <TextInput
          value={content}
          onChangeText={setContent}
          placeholder="Viết ngay ghi chú, việc cần nhớ..."
          placeholderTextColor={sticky.mutedInk}
          multiline
          autoFocus={!editingNote}
          textAlignVertical="top"
          style={[
            styles.bodyInput,
            {
              color: sticky.ink,
              backgroundColor: sticky.inputBg,
              borderRadius: theme.radii.input,
            },
          ]}
        />
      </View>

      {/* Color swatches with >= 44px touch area */}
      <View style={styles.colorRow}>
        {COLOR_ORDER.map((id) => {
          const item = theme.sticky[id];
          const selected = color === id;
          return (
            <Pressable
              key={id}
              onPress={() => setColor(id)}
              hitSlop={6}
              accessibilityLabel={`Màu ${item.name}`}
              style={styles.colorTouch}
            >
              <View
                style={[
                  styles.colorDot,
                  {
                    backgroundColor: item.bg,
                    borderColor: selected ? item.accent : theme.colors.border,
                    borderWidth: selected ? 3 : 1.5,
                  },
                ]}
              />
            </Pressable>
          );
        })}
      </View>

      <View style={[styles.switchRow, { backgroundColor: theme.colors.surfaceElevated, borderRadius: theme.radii.input }]}>
        <View style={styles.switchTextWrap}>
          <Text style={[styles.switchTitle, { color: theme.colors.text }]}>
            📌 Ghim lên Widget màn hình chính
          </Text>
          <Text style={[styles.switchSub, { color: theme.colors.textSecondary }]}>
            Hiển thị trực tiếp ngoài màn hình iOS & Android
          </Text>
        </View>
        <Switch
          value={pinToWidget}
          onValueChange={setPinToWidget}
          trackColor={{ false: theme.colors.border, true: theme.colors.primary }}
        />
      </View>

      {!editingNote && (
        <View style={styles.presetSection}>
          <Text style={[styles.sectionLabel, { color: theme.colors.textSecondary }]}>
            Đặt kèm chuông báo hạn (1 chạm)
          </Text>
          <ScrollView horizontal showsHorizontalScrollIndicator={false} contentContainerStyle={styles.presetRow}>
            {PRESETS.map((p) => {
              const active = preset === p.id;
              return (
                <Pressable
                  key={p.id}
                  onPress={() => setPreset(p.id)}
                  style={[
                    styles.presetChip,
                    {
                      borderRadius: theme.radii.chip,
                      backgroundColor: active ? theme.colors.primary : theme.colors.surfaceElevated,
                    },
                  ]}
                >
                  <Text
                    style={[
                      styles.presetText,
                      { color: active ? theme.colors.primaryOn : theme.colors.text },
                    ]}
                  >
                    {p.id !== 'none' ? `🔔 ${p.label}` : p.label}
                  </Text>
                </Pressable>
              );
            })}
          </ScrollView>
        </View>
      )}

      {editingNote && (
        <View style={styles.editActions}>
          {onConvertToTask && (
            <AdaptiveButton
              label="🔔 Đặt chuông báo hạn"
              variant="tonal"
              onPress={() => {
                onClose();
                onConvertToTask(editingNote);
              }}
              style={styles.flex1}
            />
          )}
          {onDeleteExisting && (
            <AdaptiveButton
              label="Xóa"
              variant="danger"
              onPress={() => {
                onDeleteExisting(editingNote.id);
                onClose();
              }}
            />
          )}
        </View>
      )}
    </BottomSheetModal>
  );
}

const styles = StyleSheet.create({
  noteBox: {
    padding: 14,
    borderWidth: 1,
    gap: 10,
  },
  titleInput: {
    fontSize: 16,
    fontWeight: '700',
    paddingVertical: 4,
  },
  bodyInput: {
    minHeight: 116,
    padding: 12,
    fontSize: 15,
    lineHeight: 22,
  },
  colorRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: 4,
  },
  colorTouch: {
    width: 44,
    height: 44,
    alignItems: 'center',
    justifyContent: 'center',
  },
  colorDot: {
    width: 32,
    height: 32,
    borderRadius: 16,
  },
  switchRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    padding: 14,
    gap: 12,
  },
  switchTextWrap: {
    flex: 1,
    gap: 2,
  },
  switchTitle: {
    fontSize: 14,
    fontWeight: '700',
  },
  switchSub: {
    fontSize: 12,
  },
  presetSection: {
    gap: 8,
  },
  sectionLabel: {
    fontSize: 12,
    fontWeight: '700',
  },
  presetRow: {
    gap: 8,
  },
  presetChip: {
    minHeight: 38,
    paddingHorizontal: 14,
    justifyContent: 'center',
  },
  presetText: {
    fontSize: 13,
    fontWeight: '700',
  },
  editActions: {
    flexDirection: 'row',
    gap: 10,
  },
  flex1: { flex: 1 },
});
