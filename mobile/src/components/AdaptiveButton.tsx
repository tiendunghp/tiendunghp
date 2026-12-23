import React from 'react';
import {
  Platform,
  Pressable,
  StyleProp,
  StyleSheet,
  Text,
  TextStyle,
  ViewStyle,
} from 'react-native';
import { useAdaptiveTheme } from '../theme/ThemeContext';

interface AdaptiveButtonProps {
  label: string;
  onPress: () => void;
  variant?: 'primary' | 'tonal' | 'ghost' | 'danger';
  disabled?: boolean;
  compact?: boolean;
  style?: StyleProp<ViewStyle>;
  textStyle?: StyleProp<TextStyle>;
  accessibilityLabel?: string;
}

/**
 * Platform-adaptive touch button:
 * - Guarantees >= 44px (iOS HIG) / 48dp (Android Material 3) touch height.
 * - Uses native Material ripple on Android and smooth opacity/scale feedback on iOS.
 */
export function AdaptiveButton({
  label,
  onPress,
  variant = 'primary',
  disabled = false,
  compact = false,
  style,
  textStyle,
  accessibilityLabel,
}: AdaptiveButtonProps) {
  const { theme } = useAdaptiveTheme();

  const palette = (() => {
    switch (variant) {
      case 'tonal':
        return {
          bg: theme.colors.primaryContainer,
          fg: theme.colors.primaryOnContainer,
        };
      case 'danger':
        return {
          bg: theme.colors.dangerBg,
          fg: theme.colors.danger,
        };
      case 'ghost':
        return {
          bg: 'transparent',
          fg: theme.colors.primary,
        };
      default:
        return {
          bg: theme.colors.primary,
          fg: theme.colors.primaryOn,
        };
    }
  })();

  const minHeight = compact ? 36 : theme.spacing.minTouch;

  return (
    <Pressable
      onPress={onPress}
      disabled={disabled}
      hitSlop={compact ? 6 : 4}
      accessibilityRole="button"
      accessibilityLabel={accessibilityLabel ?? label}
      android_ripple={
        Platform.OS === 'android'
          ? { color: theme.isDark ? 'rgba(255,255,255,0.16)' : 'rgba(0,0,0,0.10)' }
          : undefined
      }
      style={({ pressed }) => [
        styles.base,
        {
          minHeight,
          borderRadius: theme.radii.button,
          backgroundColor: palette.bg,
          opacity: disabled ? 0.45 : pressed && theme.platform === 'ios' ? 0.72 : 1,
          transform: pressed && theme.platform === 'ios' ? [{ scale: 0.98 }] : undefined,
        },
        style,
      ]}
    >
      <Text
        numberOfLines={1}
        style={[
          styles.label,
          { color: palette.fg, fontSize: compact ? 13 : 15 },
          textStyle,
        ]}
      >
        {label}
      </Text>
    </Pressable>
  );
}

const styles = StyleSheet.create({
  base: {
    paddingHorizontal: 16,
    alignItems: 'center',
    justifyContent: 'center',
    overflow: 'hidden',
  },
  label: {
    fontWeight: '700',
  },
});
