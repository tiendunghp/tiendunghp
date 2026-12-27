import React, { useState } from 'react';
import { Pressable, StyleSheet, Text, View } from 'react-native';
import { StickyColorId } from '../types/models';
import { useAdaptiveTheme } from '../theme/ThemeContext';

const COLOR_ORDER: StickyColorId[] = ['sunshine', 'mint', 'sky', 'lavender', 'peach', 'rose'];

interface StickyColorDropdownProps {
  selectedColor: StickyColorId;
  onSelectColor: (color: StickyColorId) => void;
}

export function StickyColorDropdown({
  selectedColor,
  onSelectColor,
}: StickyColorDropdownProps) {
  const { theme } = useAdaptiveTheme();
  const [expanded, setExpanded] = useState(false);
  const current = theme.sticky[selectedColor];

  return (
    <View style={styles.wrapper}>
      <Pressable
        onPress={() => setExpanded((v) => !v)}
        hitSlop={6}
        style={[
          styles.trigger,
          {
            backgroundColor: current.inputBg,
            borderColor: current.border,
          },
        ]}
        accessibilityRole="button"
        accessibilityLabel={`Chọn màu ghi chú: ${current.name}`}
      >
        {/* Multi-color composite badge */}
        <View style={styles.compositeRing}>
          <View style={[styles.swatchDot, { backgroundColor: current.bg, borderColor: current.accent }]} />
        </View>
        <Text style={[styles.triggerLabel, { color: current.ink }]} numberOfLines={1}>
          {current.name}
        </Text>
        <Text style={[styles.chevron, { color: current.accent }]}>{expanded ? '▲' : '▼'}</Text>
      </Pressable>

      {expanded && (
        <View
          style={[
            styles.paletteBox,
            {
              backgroundColor: theme.colors.surface,
              borderColor: theme.colors.border,
              borderRadius: theme.radii.input,
            },
          ]}
        >
          {COLOR_ORDER.map((id) => {
            const item = theme.sticky[id];
            const isSelected = id === selectedColor;
            return (
              <Pressable
                key={id}
                onPress={() => {
                  onSelectColor(id);
                  setExpanded(false);
                }}
                style={[
                  styles.optionBtn,
                  {
                    backgroundColor: isSelected ? item.bg : theme.colors.surfaceElevated,
                    borderColor: isSelected ? item.accent : 'transparent',
                  },
                ]}
              >
                <View style={[styles.optionDot, { backgroundColor: item.bg, borderColor: item.accent }]} />
                <Text
                  numberOfLines={1}
                  style={[
                    styles.optionText,
                    { color: isSelected ? item.ink : theme.colors.text },
                  ]}
                >
                  {item.name}
                </Text>
              </Pressable>
            );
          })}
        </View>
      )}
    </View>
  );
}

const styles = StyleSheet.create({
  wrapper: {
    gap: 8,
  },
  trigger: {
    flexDirection: 'row',
    alignItems: 'center',
    alignSelf: 'flex-start',
    minHeight: 38,
    paddingHorizontal: 10,
    borderRadius: 999,
    borderWidth: 1,
    gap: 6,
  },
  compositeRing: {
    width: 24,
    height: 24,
    borderRadius: 12,
    borderWidth: 2,
    borderTopColor: '#F59E0B',
    borderRightColor: '#10B981',
    borderBottomColor: '#6366F1',
    borderLeftColor: '#EC4899',
    alignItems: 'center',
    justifyContent: 'center',
  },
  swatchDot: {
    width: 14,
    height: 14,
    borderRadius: 7,
    borderWidth: 1,
  },
  triggerLabel: {
    fontSize: 12,
    fontWeight: '700',
  },
  chevron: {
    fontSize: 10,
    fontWeight: '800',
  },
  paletteBox: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    padding: 8,
    borderWidth: 1,
    gap: 6,
  },
  optionBtn: {
    flexDirection: 'row',
    alignItems: 'center',
    width: '48%',
    minHeight: 36,
    paddingHorizontal: 8,
    borderRadius: 10,
    borderWidth: 1.5,
    gap: 6,
  },
  optionDot: {
    width: 18,
    height: 18,
    borderRadius: 9,
    borderWidth: 1.5,
  },
  optionText: {
    fontSize: 12,
    fontWeight: '700',
    flex: 1,
  },
});
