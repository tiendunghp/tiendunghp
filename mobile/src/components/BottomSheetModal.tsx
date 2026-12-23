import React from 'react';
import {
  KeyboardAvoidingView,
  Modal,
  Platform,
  Pressable,
  ScrollView,
  StyleSheet,
  Text,
  View,
} from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { useAdaptiveTheme } from '../theme/ThemeContext';

interface BottomSheetModalProps {
  visible: boolean;
  title: string;
  onClose: () => void;
  rightActionLabel?: string;
  onRightAction?: () => void;
  rightActionDisabled?: boolean;
  children: React.ReactNode;
}

export function BottomSheetModal({
  visible,
  title,
  onClose,
  rightActionLabel,
  onRightAction,
  rightActionDisabled = false,
  children,
}: BottomSheetModalProps) {
  const { theme } = useAdaptiveTheme();
  const insets = useSafeAreaInsets();

  return (
    <Modal
      visible={visible}
      transparent
      animationType="slide"
      statusBarTranslucent
      onRequestClose={onClose}
    >
      <KeyboardAvoidingView
        behavior={Platform.OS === 'ios' ? 'padding' : 'height'}
        style={styles.flex}
      >
        <View style={[styles.backdrop, { backgroundColor: theme.colors.scrim }]}>
          <Pressable style={styles.dismissArea} onPress={onClose} />

          <View
            style={[
              styles.sheet,
              {
                backgroundColor: theme.colors.surface,
                borderTopLeftRadius: theme.radii.sheet,
                borderTopRightRadius: theme.radii.sheet,
                paddingBottom: Math.max(insets.bottom, 16) + 8,
              },
            ]}
          >
            <View style={[styles.handle, { backgroundColor: theme.colors.handle }]} />

            <View style={[styles.header, { borderBottomColor: theme.colors.border }]}>
              <Pressable onPress={onClose} hitSlop={10} style={styles.headerBtn}>
                <Text style={[styles.headerAction, { color: theme.colors.textSecondary }]}>
                  Đóng
                </Text>
              </Pressable>

              <Text numberOfLines={1} style={[styles.title, { color: theme.colors.text }]}>
                {title}
              </Text>

              {rightActionLabel && onRightAction ? (
                <Pressable
                  onPress={onRightAction}
                  disabled={rightActionDisabled}
                  hitSlop={10}
                  style={[styles.headerBtn, styles.headerBtnRight]}
                >
                  <Text
                    style={[
                      styles.headerAction,
                      styles.primaryAction,
                      {
                        color: theme.colors.primary,
                        opacity: rightActionDisabled ? 0.35 : 1,
                      },
                    ]}
                  >
                    {rightActionLabel}
                  </Text>
                </Pressable>
              ) : (
                <View style={styles.headerBtn} />
              )}
            </View>

            <ScrollView
              bounces={false}
              keyboardShouldPersistTaps="handled"
              contentContainerStyle={styles.content}
            >
              {children}
            </ScrollView>
          </View>
        </View>
      </KeyboardAvoidingView>
    </Modal>
  );
}

const styles = StyleSheet.create({
  flex: { flex: 1 },
  backdrop: {
    flex: 1,
    justifyContent: 'flex-end',
  },
  dismissArea: {
    flex: 1,
  },
  sheet: {
    maxHeight: '88%',
    paddingTop: 10,
  },
  handle: {
    width: 38,
    height: 4,
    borderRadius: 2,
    alignSelf: 'center',
    marginBottom: 8,
  },
  header: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: 16,
    paddingBottom: 12,
    borderBottomWidth: StyleSheet.hairlineWidth,
  },
  headerBtn: {
    minWidth: 56,
    minHeight: 36,
    justifyContent: 'center',
  },
  headerBtnRight: {
    alignItems: 'flex-end',
  },
  headerAction: {
    fontSize: 15,
    fontWeight: '600',
  },
  primaryAction: {
    fontWeight: '700',
  },
  title: {
    fontSize: 16,
    fontWeight: '700',
    flex: 1,
    textAlign: 'center',
  },
  content: {
    padding: 16,
    gap: 14,
  },
});
