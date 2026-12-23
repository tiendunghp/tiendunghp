import React from 'react';
import { Pressable, ScrollView, StyleSheet, Switch, Text, View } from 'react-native';
import {
  ALARM_SOUNDS,
  PlatformStylePreference,
  ThemeModePreference,
} from '../types/models';
import { useAdaptiveTheme } from '../theme/ThemeContext';
import { useAppStore } from '../store/AppStoreContext';
import { previewAlarmSound } from '../services/notifications';
import { AdaptiveButton } from '../components/AdaptiveButton';

const THEME_MODES: { id: ThemeModePreference; label: string }[] = [
  { id: 'system', label: 'Tự động' },
  { id: 'light', label: '☀️ Sáng' },
  { id: 'dark', label: '🌙 Tối' },
];

const PLATFORM_STYLES: { id: PlatformStylePreference; label: string }[] = [
  { id: 'auto', label: 'Theo máy' },
  { id: 'ios', label: 'iOS HIG' },
  { id: 'android', label: 'Android M3' },
];

export function SettingsScreen() {
  const { theme, metrics } = useAdaptiveTheme();
  const { preferences, notificationsGranted, updatePreferences, requestNotificationAccess } =
    useAppStore();

  return (
    <ScrollView
      contentContainerStyle={{
        paddingHorizontal: metrics.horizontalPadding,
        paddingTop: 10,
        paddingBottom: 40,
        gap: 16,
      }}
    >
      <Text style={[styles.pageTitle, { color: theme.colors.text, fontSize: metrics.titleFontSize }]}>
        Cài đặt
      </Text>

      {/* Appearance & Platform Style Switcher */}
      <View
        style={[
          styles.card,
          {
            backgroundColor: theme.colors.surface,
            borderColor: theme.colors.border,
            borderRadius: theme.radii.card,
            padding: metrics.cardPadding,
          },
        ]}
      >
        <Text style={[styles.sectionEyebrow, { color: theme.colors.textMuted }]}>
          GIAO DIỆN SÁNG / TỐI & PHONG CÁCH NỀN TẢNG
        </Text>

        <View style={styles.pillRow}>
          {THEME_MODES.map((m) => {
            const active = preferences.themeMode === m.id;
            return (
              <Pressable
                key={m.id}
                onPress={() => updatePreferences({ themeMode: m.id })}
                style={[
                  styles.pillBtn,
                  {
                    borderRadius: theme.radii.chip,
                    backgroundColor: active ? theme.colors.primary : theme.colors.surfaceElevated,
                  },
                ]}
              >
                <Text
                  style={[
                    styles.pillText,
                    { color: active ? theme.colors.primaryOn : theme.colors.text },
                  ]}
                >
                  {m.label}
                </Text>
              </Pressable>
            );
          })}
        </View>

        <View style={styles.pillRow}>
          {PLATFORM_STYLES.map((p) => {
            const active = preferences.platformStyle === p.id;
            return (
              <Pressable
                key={p.id}
                onPress={() => updatePreferences({ platformStyle: p.id })}
                style={[
                  styles.pillBtn,
                  {
                    borderRadius: theme.radii.chip,
                    backgroundColor: active
                      ? theme.colors.primaryContainer
                      : theme.colors.surfaceElevated,
                    borderWidth: 1,
                    borderColor: active ? theme.colors.primary : 'transparent',
                  },
                ]}
              >
                <Text
                  style={[
                    styles.pillText,
                    {
                      color: active ? theme.colors.primaryOnContainer : theme.colors.text,
                    },
                  ]}
                >
                  {p.label}
                </Text>
              </Pressable>
            );
          })}
        </View>
      </View>

      {/* Notification Access */}
      <View
        style={[
          styles.card,
          {
            backgroundColor: theme.colors.surface,
            borderColor: theme.colors.border,
            borderRadius: theme.radii.card,
            padding: metrics.cardPadding,
          },
        ]}
      >
        <View style={styles.rowBetween}>
          <View style={styles.flex1}>
            <Text style={[styles.rowTitle, { color: theme.colors.text }]}>
              Quyền thông báo & Chuông báo
            </Text>
            <Text style={[styles.rowSub, { color: theme.colors.textSecondary }]}>
              Hỗ trợ kênh báo khẩn cấp Android & Time-Sensitive iOS
            </Text>
          </View>
          <Text
            style={[
              styles.statusPill,
              {
                color: notificationsGranted ? theme.colors.success : theme.colors.warning,
                backgroundColor: notificationsGranted
                  ? theme.colors.successBg
                  : theme.colors.warningBg,
              },
            ]}
          >
            {notificationsGranted ? 'Đã bật' : 'Chưa bật'}
          </Text>
        </View>

        {!notificationsGranted && (
          <AdaptiveButton
            label="Cấp quyền thông báo & chuông"
            onPress={requestNotificationAccess}
          />
        )}

        <View style={[styles.divider, { backgroundColor: theme.colors.border }]} />

        <View style={styles.rowBetween}>
          <View style={styles.flex1}>
            <Text style={[styles.rowTitle, { color: theme.colors.text }]}>
              Mặc định báo khẩn cấp (Time-Sensitive)
            </Text>
            <Text style={[styles.rowSub, { color: theme.colors.textSecondary }]}>
              Nhắc lại tự động khi quá hạn 5p & 15p
            </Text>
          </View>
          <Switch
            value={preferences.defaultTimeSensitive}
            onValueChange={(v) => updatePreferences({ defaultTimeSensitive: v })}
            trackColor={{ false: theme.colors.border, true: theme.colors.warning }}
          />
        </View>
      </View>

      {/* Default Alarm Sound */}
      <View
        style={[
          styles.card,
          {
            backgroundColor: theme.colors.surface,
            borderColor: theme.colors.border,
            borderRadius: theme.radii.card,
            padding: metrics.cardPadding,
          },
        ]}
      >
        <Text style={[styles.sectionEyebrow, { color: theme.colors.textMuted }]}>
          ÂM THANH CHUÔNG MẶC ĐỊNH
        </Text>
        {ALARM_SOUNDS.map((sound, idx) => {
          const active = preferences.defaultSound === sound.id;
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
                  updatePreferences({ defaultSound: sound.id });
                  previewAlarmSound(sound.id);
                }}
                style={styles.soundSelect}
              >
                <Text>{active ? '🟣' : '⚪'}</Text>
                <View style={styles.flex1}>
                  <Text style={[styles.rowTitle, { color: theme.colors.text }]}>{sound.title}</Text>
                  <Text style={[styles.rowSub, { color: theme.colors.textMuted }]}>{sound.subtitle}</Text>
                </View>
              </Pressable>
              <Pressable
                onPress={() => previewAlarmSound(sound.id)}
                hitSlop={8}
                style={[styles.playBtn, { backgroundColor: theme.colors.primaryContainer }]}
              >
                <Text style={{ color: theme.colors.primaryOnContainer }}>🔊</Text>
              </Pressable>
            </View>
          );
        })}
      </View>

      {/* Widget Setup Guide for iOS & Android */}
      <View
        style={[
          styles.card,
          {
            backgroundColor: theme.colors.surface,
            borderColor: theme.colors.border,
            borderRadius: theme.radii.card,
            padding: metrics.cardPadding,
          },
        ]}
      >
        <Text style={[styles.sectionEyebrow, { color: theme.colors.textMuted }]}>
          ĐƯA GHI CHÚ RA MÀN HÌNH CHÍNH (IOS & ANDROID)
        </Text>
        <Text style={[styles.guideLine, { color: theme.colors.textSecondary }]}>
          • <Text style={{ fontWeight: '700', color: theme.colors.text }}>Trên iPhone (iOS 17+):</Text> Nhấn giữ màn hình chính → bấm (+) → chọn Widget &ldquo;Nhắc Việc&rdquo; (Ghi chú dính màu / Nhắc việc tương tác / Đếm ngược hạn chót).
        </Text>
        <Text style={[styles.guideLine, { color: theme.colors.textSecondary }]}>
          • <Text style={{ fontWeight: '700', color: theme.colors.text }}>Trên Android:</Text> Nhấn giữ màn hình chính → chọn Tiện ích (Widgets) → kéo Widget &ldquo;Ghi chú nhanh&rdquo; hoặc &ldquo;Nhắc việc&rdquo; ra màn hình chính để tick & viết ghi chú 1 chạm.
        </Text>
      </View>
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  pageTitle: {
    fontWeight: '800',
    letterSpacing: -0.4,
  },
  card: {
    borderWidth: 1,
    gap: 12,
  },
  sectionEyebrow: {
    fontSize: 11,
    fontWeight: '800',
    letterSpacing: 0.6,
  },
  pillRow: {
    flexDirection: 'row',
    gap: 8,
  },
  pillBtn: {
    flex: 1,
    minHeight: 42,
    alignItems: 'center',
    justifyContent: 'center',
    paddingHorizontal: 8,
  },
  pillText: {
    fontSize: 13,
    fontWeight: '700',
  },
  rowBetween: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    gap: 10,
  },
  rowTitle: {
    fontSize: 14,
    fontWeight: '700',
  },
  rowSub: {
    fontSize: 12,
    marginTop: 2,
  },
  statusPill: {
    paddingHorizontal: 10,
    paddingVertical: 5,
    borderRadius: 999,
    fontSize: 12,
    fontWeight: '800',
    overflow: 'hidden',
  },
  divider: {
    height: StyleSheet.hairlineWidth,
  },
  soundRow: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingTop: 10,
    gap: 10,
  },
  soundSelect: {
    flex: 1,
    flexDirection: 'row',
    alignItems: 'center',
    gap: 10,
  },
  playBtn: {
    width: 38,
    height: 38,
    borderRadius: 19,
    alignItems: 'center',
    justifyContent: 'center',
  },
  guideLine: {
    fontSize: 13,
    lineHeight: 20,
  },
  flex1: { flex: 1 },
});
