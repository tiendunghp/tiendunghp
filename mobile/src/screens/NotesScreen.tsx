import React, { useMemo, useState } from 'react';
import { Pressable, ScrollView, StyleSheet, Text, View } from 'react-native';
import { StickyNote } from '../types/models';
import { useAdaptiveTheme } from '../theme/ThemeContext';
import { useAppStore } from '../store/AppStoreContext';
import { getNoteDisplayTitle } from '../utils/taskHelpers';
import { AdaptiveButton } from '../components/AdaptiveButton';

interface NotesScreenProps {
  onOpenNewNote: () => void;
  onEditNote: (note: StickyNote) => void;
}

export function NotesScreen({ onOpenNewNote, onEditNote }: NotesScreenProps) {
  const { theme, metrics } = useAdaptiveTheme();
  const { notes, togglePinNote } = useAppStore();
  const [pinnedOnly, setPinnedOnly] = useState(false);

  const displayedNotes = useMemo(() => {
    const base = pinnedOnly ? notes.filter((n) => n.isPinnedToWidget) : notes;
    return [...base].sort((a, b) => {
      if (a.isPinnedToWidget !== b.isPinnedToWidget) return a.isPinnedToWidget ? -1 : 1;
      if (a.pinOrder !== b.pinOrder) return a.pinOrder - b.pinOrder;
      return b.updatedAt - a.updatedAt;
    });
  }, [notes, pinnedOnly]);

  const pinnedCount = notes.filter((n) => n.isPinnedToWidget).length;

  return (
    <ScrollView
      contentContainerStyle={{
        paddingHorizontal: metrics.horizontalPadding,
        paddingTop: 10,
        paddingBottom: theme.platform === 'android' ? 104 : 32,
        gap: 14,
      }}
    >
      <View style={styles.headerRow}>
        <Text style={[styles.pageTitle, { color: theme.colors.text, fontSize: metrics.titleFontSize }]}>
          Ghi chú dính màu
        </Text>
        {theme.platform === 'ios' && (
          <AdaptiveButton label="✎ Viết mới" compact onPress={onOpenNewNote} />
        )}
      </View>

      {/* Segmented filter (iOS segmented control / Android tonal tabs) */}
      <View
        style={[
          styles.segmented,
          {
            backgroundColor: theme.colors.surfaceTonal,
            borderRadius: theme.platform === 'ios' ? 12 : 999,
          },
        ]}
      >
        <Pressable
          onPress={() => setPinnedOnly(false)}
          style={[
            styles.segBtn,
            {
              borderRadius: theme.platform === 'ios' ? 9 : 999,
              backgroundColor: !pinnedOnly ? theme.colors.surface : 'transparent',
            },
          ]}
        >
          <Text style={[styles.segText, { color: theme.colors.text }]}>
            Tất cả ({notes.length})
          </Text>
        </Pressable>
        <Pressable
          onPress={() => setPinnedOnly(true)}
          style={[
            styles.segBtn,
            {
              borderRadius: theme.platform === 'ios' ? 9 : 999,
              backgroundColor: pinnedOnly ? theme.colors.surface : 'transparent',
            },
          ]}
        >
          <Text style={[styles.segText, { color: theme.colors.text }]}>
            📌 Ghim Widget ({pinnedCount})
          </Text>
        </Pressable>
      </View>

      {displayedNotes.length === 0 ? (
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
          <Text style={styles.emptyEmoji}>🗒️</Text>
          <Text style={[styles.emptyTitle, { color: theme.colors.text }]}>
            Chưa có ghi chú nào
          </Text>
          <Text style={[styles.emptySub, { color: theme.colors.textSecondary }]}>
            Tạo ghi chú dính màu để ghim lên màn hình chính iPhone & Android.
          </Text>
        </View>
      ) : (
        <View style={styles.grid}>
          {displayedNotes.map((note) => {
            const p = theme.sticky[note.color];
            const cardBasis = metrics.noteColumns === 3 ? '31.5%' : '48%';
            return (
              <Pressable
                key={note.id}
                onPress={() => onEditNote(note)}
                style={[
                  styles.stickyCard,
                  {
                    width: cardBasis,
                    backgroundColor: p.bg,
                    borderColor: p.border,
                    borderRadius: theme.radii.card,
                  },
                ]}
              >
                <View style={styles.cardHeader}>
                  <Text style={[styles.cardTitle, { color: p.ink }]} numberOfLines={2}>
                    {getNoteDisplayTitle(note)}
                  </Text>
                  <Pressable
                    onPress={() => togglePinNote(note.id)}
                    hitSlop={8}
                    style={[styles.pinBtn, { backgroundColor: p.inputBg }]}
                    accessibilityLabel={note.isPinnedToWidget ? 'Bỏ ghim Widget' : 'Ghim lên Widget'}
                  >
                    <Text style={styles.pinIcon}>{note.isPinnedToWidget ? '📌' : '📍'}</Text>
                  </Pressable>
                </View>

                <Text style={[styles.cardContent, { color: p.mutedInk }]} numberOfLines={6}>
                  {note.content}
                </Text>

                <View style={styles.cardFooter}>
                  <Text style={[styles.cardStatus, { color: p.accent }]}>
                    {note.isPinnedToWidget ? 'Đang ghim Widget' : 'Ghi chú thường'}
                  </Text>
                  {note.linkedTaskId && <Text style={styles.bellMini}>🔔</Text>}
                </View>
              </Pressable>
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
  segmented: {
    flexDirection: 'row',
    padding: 4,
    gap: 4,
  },
  segBtn: {
    flex: 1,
    minHeight: 38,
    alignItems: 'center',
    justifyContent: 'center',
  },
  segText: {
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
  grid: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    justifyContent: 'space-between',
    gap: 12,
  },
  stickyCard: {
    minHeight: 168,
    padding: 13,
    borderWidth: 1,
    justifyContent: 'space-between',
    gap: 8,
  },
  cardHeader: {
    flexDirection: 'row',
    alignItems: 'flex-start',
    justifyContent: 'space-between',
    gap: 6,
  },
  cardTitle: {
    flex: 1,
    fontSize: 14,
    fontWeight: '800',
    lineHeight: 18,
  },
  pinBtn: {
    width: 30,
    height: 30,
    borderRadius: 15,
    alignItems: 'center',
    justifyContent: 'center',
  },
  pinIcon: { fontSize: 13 },
  cardContent: {
    fontSize: 12,
    lineHeight: 18,
    flex: 1,
  },
  cardFooter: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingTop: 6,
  },
  cardStatus: {
    fontSize: 11,
    fontWeight: '700',
  },
  bellMini: { fontSize: 12 },
});
