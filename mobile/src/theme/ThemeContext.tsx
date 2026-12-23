import React, { createContext, useContext, useMemo } from 'react';
import { Platform, useColorScheme, useWindowDimensions } from 'react-native';
import { PlatformStylePreference, ThemeModePreference } from '../types/models';
import {
  AdaptiveTheme,
  createAdaptiveTheme,
  getResponsiveMetrics,
  ResolvedPlatformStyle,
} from './tokens';

interface ThemeContextValue {
  theme: AdaptiveTheme;
  metrics: ReturnType<typeof getResponsiveMetrics>;
  themeMode: ThemeModePreference;
  platformStyle: PlatformStylePreference;
}

const ThemeContext = createContext<ThemeContextValue | null>(null);

interface ThemeProviderProps {
  themeMode: ThemeModePreference;
  platformStyle: PlatformStylePreference;
  children: React.ReactNode;
}

export function ThemeProvider({ themeMode, platformStyle, children }: ThemeProviderProps) {
  const systemScheme = useColorScheme();
  const { width } = useWindowDimensions();

  const value = useMemo<ThemeContextValue>(() => {
    const isDark =
      themeMode === 'dark' || (themeMode === 'system' && systemScheme === 'dark');

    const resolvedPlatform: ResolvedPlatformStyle =
      platformStyle === 'auto'
        ? Platform.OS === 'android'
          ? 'android'
          : 'ios'
        : platformStyle;

    return {
      theme: createAdaptiveTheme(resolvedPlatform, isDark),
      metrics: getResponsiveMetrics(width),
      themeMode,
      platformStyle,
    };
  }, [themeMode, platformStyle, systemScheme, width]);

  return <ThemeContext.Provider value={value}>{children}</ThemeContext.Provider>;
}

export function useAdaptiveTheme(): ThemeContextValue {
  const ctx = useContext(ThemeContext);
  if (!ctx) {
    throw new Error('useAdaptiveTheme must be used inside ThemeProvider');
  }
  return ctx;
}
