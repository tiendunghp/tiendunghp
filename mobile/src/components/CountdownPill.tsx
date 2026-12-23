import React, { useEffect, useState } from 'react';
import { StyleSheet, Text, View } from 'react-native';
import { useAdaptiveTheme } from '../theme/ThemeContext';
import { formatCountdown } from '../utils/taskHelpers';

interface CountdownPillProps {
  dueAt: number;
  isCompleted: boolean;
  compact?: boolean;
}

export function CountdownPill({ dueAt, isCompleted, compact = false }: CountdownPillProps) {
  const { theme } = useAdaptiveTheme();
  const [now, setNow] = useState(() => Date.now());

  useEffect(() => {
    if (isCompleted) return;
    const timer = setInterval(() => setNow(Date.now()), 1000);
    return () => clearInterval(timer);
  }, [isCompleted]);

  const delta = dueAt - now;
  const isOverdue = !isCompleted && delta < 0;
  const isSoon = !isCompleted && delta >= 0 && delta <= 3600_000;

  const palette = isCompleted
    ? { bg: theme.colors.successBg, fg: theme.colors.success, text: '✓ Đã xong' }
    : isOverdue
    ? { bg: theme.colors.dangerBg, fg: theme.colors.danger, text: formatCountdown(dueAt, now, compact) }
    : isSoon
    ? { bg: theme.colors.warningBg, fg: theme.colors.warning, text: formatCountdown(dueAt, now, compact) }
    : { bg: theme.colors.primaryContainer, fg: theme.colors.primaryOnContainer, text: formatCountdown(dueAt, now, compact) };

  return (
    <View
      style={[
        styles.pill,
        {
          backgroundColor: palette.bg,
          paddingHorizontal: compact ? 8 : 10,
          paddingVertical: compact ? 4 : 5,
        },
      ]}
    >
      <Text
        numberOfLines={1}
        style={[
          styles.text,
          { color: palette.fg, fontSize: compact ? 11 : 12 },
        ]}
      >
        {palette.text}
      </Text>
    </View>
  );
}

const styles = StyleSheet.create({
  pill: {
    borderRadius: 999,
    alignSelf: 'flex-start',
  },
  text: {
    fontWeight: '700',
    fontVariant: ['tabular-nums'],
  },
});
