import React from 'react';
import { Platform, Pressable, StyleSheet, Text, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import * as Haptics from 'expo-haptics';
import { useAdaptiveTheme } from '../theme/ThemeContext';

export type AppTabId = 'home' | 'tasks' | 'notes' | 'settings';

interface AdaptiveBottomNavProps {
  activeTab: AppTabId;
  onSelectTab: (tab: AppTabId) => void;
  activeTaskBadge: number;
  onPressFab: () => void;
}

const TABS: { id: AppTabId; label: string; icon: string }[] = [
  { id: 'home', label: 'Trang chủ', icon: '🏠' },
  { id: 'tasks', label: 'Nhắc việc', icon: '🔔' },
  { id: 'notes', label: 'Ghi chú', icon: '📝' },
  { id: 'settings', label: 'Cài đặt', icon: '⚙️' },
];

export function AdaptiveBottomNav({
  activeTab,
  onSelectTab,
  activeTaskBadge,
  onPressFab,
}: AdaptiveBottomNavProps) {
  const { theme } = useAdaptiveTheme();
  const insets = useSafeAreaInsets();
  const isAndroidStyle = theme.platform === 'android';

  const bottomPad = Math.max(insets.bottom, isAndroidStyle ? 10 : 8);

  return (
    <>
      {/* Thumb-zone FAB on Android Material 3 (and quick action when not on Settings) */}
      {isAndroidStyle && activeTab !== 'settings' && (
        <Pressable
          onPress={() => {
            Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light).catch(() => {});
            onPressFab();
          }}
          accessibilityRole="button"
          accessibilityLabel={activeTab === 'notes' ? 'Viết ghi chú mới' : 'Tạo nhắc việc mới'}
          android_ripple={{ color: 'rgba(0,0,0,0.12)' }}
          style={({ pressed }) => [
            styles.fab,
            {
              bottom: 76 + bottomPad,
              backgroundColor: theme.colors.primaryContainer,
              borderRadius: theme.radii.fab,
              opacity: pressed ? 0.9 : 1,
            },
          ]}
        >
          <Text style={[styles.fabIcon, { color: theme.colors.primaryOnContainer }]}>
            {activeTab === 'notes' ? '✎' : '+'}
          </Text>
        </Pressable>
      )}

      <View
        style={[
          styles.container,
          {
            paddingBottom: bottomPad,
            paddingTop: isAndroidStyle ? 10 : 8,
            backgroundColor: theme.colors.tabBarBg,
            borderTopColor: theme.colors.tabBarBorder,
            borderTopWidth: isAndroidStyle ? 0 : StyleSheet.hairlineWidth,
          },
        ]}
      >
        {TABS.map((tab) => {
          const isActive = activeTab === tab.id;
          return (
            <Pressable
              key={tab.id}
              onPress={() => {
                if (!isActive) {
                  Haptics.selectionAsync().catch(() => {});
                  onSelectTab(tab.id);
                }
              }}
              accessibilityRole="tab"
              accessibilityState={{ selected: isActive }}
              android_ripple={
                Platform.OS === 'android'
                  ? { color: 'rgba(128,128,128,0.14)', borderless: true }
                  : undefined
              }
              style={styles.tabItem}
            >
              <View
                style={[
                  styles.iconWrap,
                  isAndroidStyle && {
                    width: 60,
                    height: 32,
                    borderRadius: 16,
                    backgroundColor: isActive ? theme.colors.tabActivePill : 'transparent',
                  },
                ]}
              >
                <Text style={[styles.icon, { opacity: isActive ? 1 : 0.58 }]}>{tab.icon}</Text>
                {tab.id === 'tasks' && activeTaskBadge > 0 && (
                  <View
                    style={[
                      styles.badge,
                      { backgroundColor: theme.colors.danger },
                    ]}
                  >
                    <Text style={styles.badgeText}>
                      {activeTaskBadge > 99 ? '99+' : activeTaskBadge}
                    </Text>
                  </View>
                )}
              </View>
              <Text
                numberOfLines={1}
                style={[
                  styles.label,
                  {
                    color: isActive ? theme.colors.primary : theme.colors.textMuted,
                    fontWeight: isActive ? '700' : '500',
                  },
                ]}
              >
                {tab.label}
              </Text>
            </Pressable>
          );
        })}
      </View>
    </>
  );
}

const styles = StyleSheet.create({
  container: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-around',
    paddingHorizontal: 6,
  },
  tabItem: {
    flex: 1,
    minHeight: 48,
    alignItems: 'center',
    justifyContent: 'center',
    gap: 3,
  },
  iconWrap: {
    alignItems: 'center',
    justifyContent: 'center',
    position: 'relative',
  },
  icon: {
    fontSize: 19,
  },
  label: {
    fontSize: 11,
    letterSpacing: 0.1,
  },
  badge: {
    position: 'absolute',
    top: -4,
    right: -8,
    minWidth: 17,
    height: 17,
    borderRadius: 9,
    paddingHorizontal: 4,
    alignItems: 'center',
    justifyContent: 'center',
  },
  badgeText: {
    color: '#FFFFFF',
    fontSize: 10,
    fontWeight: '800',
  },
  fab: {
    position: 'absolute',
    right: 18,
    width: 56,
    height: 56,
    alignItems: 'center',
    justifyContent: 'center',
    elevation: 6,
    shadowColor: '#000',
    shadowOpacity: 0.2,
    shadowRadius: 10,
    shadowOffset: { width: 0, height: 4 },
    zIndex: 20,
  },
  fabIcon: {
    fontSize: 26,
    fontWeight: '700',
    lineHeight: 28,
  },
});
