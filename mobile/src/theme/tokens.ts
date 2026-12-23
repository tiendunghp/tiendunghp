import { StickyColorId } from '../types/models';

export type ResolvedPlatformStyle = 'ios' | 'android';

export interface StickyPalette {
  name: string;
  bg: string;
  inputBg: string;
  accent: string;
  ink: string;
  mutedInk: string;
  border: string;
}

export interface AdaptiveTheme {
  platform: ResolvedPlatformStyle;
  isDark: boolean;
  colors: {
    canvas: string;
    surface: string;
    surfaceElevated: string;
    surfaceTonal: string;
    border: string;
    text: string;
    textSecondary: string;
    textMuted: string;
    primary: string;
    primaryOn: string;
    primaryContainer: string;
    primaryOnContainer: string;
    danger: string;
    dangerBg: string;
    warning: string;
    warningBg: string;
    success: string;
    successBg: string;
    tabBarBg: string;
    tabBarBorder: string;
    tabActivePill: string;
    scrim: string;
    handle: string;
  };
  radii: {
    card: number;
    sheet: number;
    button: number;
    chip: number;
    input: number;
    fab: number;
  };
  spacing: {
    minTouch: number;
  };
  sticky: Record<StickyColorId, StickyPalette>;
}

const LIGHT_STICKY: Record<StickyColorId, StickyPalette> = {
  sunshine: {
    name: 'Vàng nắng',
    bg: '#FFF3B8',
    inputBg: 'rgba(255, 255, 255, 0.65)',
    accent: '#B47B00',
    ink: '#1F2329',
    mutedInk: 'rgba(31, 35, 41, 0.65)',
    border: 'rgba(180, 123, 0, 0.22)',
  },
  mint: {
    name: 'Xanh bạc hà',
    bg: '#CCF5DF',
    inputBg: 'rgba(255, 255, 255, 0.65)',
    accent: '#0B7A4F',
    ink: '#182420',
    mutedInk: 'rgba(24, 36, 32, 0.65)',
    border: 'rgba(11, 122, 79, 0.22)',
  },
  sky: {
    name: 'Xanh trời',
    bg: '#CCE8FF',
    inputBg: 'rgba(255, 255, 255, 0.65)',
    accent: '#0C63B8',
    ink: '#16212E',
    mutedInk: 'rgba(22, 33, 46, 0.65)',
    border: 'rgba(12, 99, 184, 0.22)',
  },
  lavender: {
    name: 'Tím oải hương',
    bg: '#E3D7FF',
    inputBg: 'rgba(255, 255, 255, 0.65)',
    accent: '#6338C2',
    ink: '#1E1A2E',
    mutedInk: 'rgba(30, 26, 46, 0.65)',
    border: 'rgba(99, 56, 194, 0.22)',
  },
  peach: {
    name: 'Cam đào',
    bg: '#FFDEC7',
    inputBg: 'rgba(255, 255, 255, 0.65)',
    accent: '#C45112',
    ink: '#291D17',
    mutedInk: 'rgba(41, 29, 23, 0.65)',
    border: 'rgba(196, 81, 18, 0.22)',
  },
  rose: {
    name: 'Hồng phấn',
    bg: '#FFD6E5',
    inputBg: 'rgba(255, 255, 255, 0.65)',
    accent: '#BE255E',
    ink: '#291820',
    mutedInk: 'rgba(41, 24, 32, 0.65)',
    border: 'rgba(190, 37, 94, 0.22)',
  },
};

const DARK_STICKY: Record<StickyColorId, StickyPalette> = {
  sunshine: {
    name: 'Vàng nắng',
    bg: '#332A10',
    inputBg: 'rgba(0, 0, 0, 0.28)',
    accent: '#FACC15',
    ink: '#FEF3C7',
    mutedInk: 'rgba(254, 243, 199, 0.72)',
    border: 'rgba(250, 204, 21, 0.30)',
  },
  mint: {
    name: 'Xanh bạc hà',
    bg: '#0E2E22',
    inputBg: 'rgba(0, 0, 0, 0.28)',
    accent: '#34D399',
    ink: '#D1FAE5',
    mutedInk: 'rgba(209, 250, 229, 0.72)',
    border: 'rgba(52, 211, 153, 0.30)',
  },
  sky: {
    name: 'Xanh trời',
    bg: '#10263D',
    inputBg: 'rgba(0, 0, 0, 0.28)',
    accent: '#38BDF8',
    ink: '#E0F2FE',
    mutedInk: 'rgba(224, 242, 254, 0.72)',
    border: 'rgba(56, 189, 248, 0.30)',
  },
  lavender: {
    name: 'Tím oải hương',
    bg: '#241A3D',
    inputBg: 'rgba(0, 0, 0, 0.28)',
    accent: '#C084FC',
    ink: '#F3E8FF',
    mutedInk: 'rgba(243, 232, 255, 0.72)',
    border: 'rgba(192, 132, 252, 0.30)',
  },
  peach: {
    name: 'Cam đào',
    bg: '#381F12',
    inputBg: 'rgba(0, 0, 0, 0.28)',
    accent: '#FB923C',
    ink: '#FFEDD5',
    mutedInk: 'rgba(255, 237, 213, 0.72)',
    border: 'rgba(251, 146, 60, 0.30)',
  },
  rose: {
    name: 'Hồng phấn',
    bg: '#3A1625',
    inputBg: 'rgba(0, 0, 0, 0.28)',
    accent: '#F472B6',
    ink: '#FCE7F3',
    mutedInk: 'rgba(252, 231, 243, 0.72)',
    border: 'rgba(244, 114, 182, 0.30)',
  },
};

export function createAdaptiveTheme(
  platform: ResolvedPlatformStyle,
  isDark: boolean
): AdaptiveTheme {
  const sticky = isDark ? DARK_STICKY : LIGHT_STICKY;

  if (platform === 'ios') {
    return {
      platform: 'ios',
      isDark,
      colors: isDark
        ? {
            canvas: '#000000',
            surface: '#1C1C1E',
            surfaceElevated: '#2C2C2E',
            surfaceTonal: '#242426',
            border: 'rgba(255, 255, 255, 0.10)',
            text: '#FFFFFF',
            textSecondary: '#AEAEB2',
            textMuted: '#8E8E93',
            primary: '#7C7AFF',
            primaryOn: '#FFFFFF',
            primaryContainer: 'rgba(124, 122, 255, 0.20)',
            primaryOnContainer: '#C7C6FF',
            danger: '#FF453A',
            dangerBg: 'rgba(255, 69, 58, 0.18)',
            warning: '#FF9F0A',
            warningBg: 'rgba(255, 159, 10, 0.18)',
            success: '#30D158',
            successBg: 'rgba(48, 209, 88, 0.18)',
            tabBarBg: 'rgba(28, 28, 30, 0.94)',
            tabBarBorder: 'rgba(255, 255, 255, 0.12)',
            tabActivePill: 'transparent',
            scrim: 'rgba(0, 0, 0, 0.62)',
            handle: 'rgba(255, 255, 255, 0.28)',
          }
        : {
            canvas: '#F2F2F7',
            surface: '#FFFFFF',
            surfaceElevated: '#FFFFFF',
            surfaceTonal: '#E5E5EA',
            border: 'rgba(60, 60, 67, 0.12)',
            text: '#111827',
            textSecondary: '#4B5563',
            textMuted: '#6B7280',
            primary: '#4F46E5',
            primaryOn: '#FFFFFF',
            primaryContainer: 'rgba(79, 70, 229, 0.12)',
            primaryOnContainer: '#4338CA',
            danger: '#DC2626',
            dangerBg: 'rgba(220, 38, 38, 0.12)',
            warning: '#D97706',
            warningBg: 'rgba(217, 119, 6, 0.13)',
            success: '#16A34A',
            successBg: 'rgba(22, 163, 74, 0.13)',
            tabBarBg: 'rgba(255, 255, 255, 0.94)',
            tabBarBorder: 'rgba(60, 60, 67, 0.12)',
            tabActivePill: 'transparent',
            scrim: 'rgba(15, 23, 42, 0.45)',
            handle: 'rgba(60, 60, 67, 0.25)',
          },
      radii: {
        card: 18,
        sheet: 26,
        button: 12,
        chip: 999,
        input: 12,
        fab: 999,
      },
      spacing: {
        minTouch: 44,
      },
      sticky,
    };
  }

  // Android Material You / Material 3
  return {
    platform: 'android',
    isDark,
    colors: isDark
      ? {
          canvas: '#141218',
          surface: '#211F26',
          surfaceElevated: '#2B2930',
          surfaceTonal: '#2D2A37',
          border: '#49454F',
          text: '#E6E0E9',
          textSecondary: '#CAC4D0',
          textMuted: '#938F99',
          primary: '#BAC3FF',
          primaryOn: '#1E2578',
          primaryContainer: '#363E90',
          primaryOnContainer: '#DFE0FF',
          danger: '#F2B8B5',
          dangerBg: 'rgba(242, 184, 181, 0.16)',
          warning: '#FFB77C',
          warningBg: 'rgba(255, 183, 124, 0.16)',
          success: '#86EFAC',
          successBg: 'rgba(134, 239, 172, 0.16)',
          tabBarBg: '#1D1B20',
          tabBarBorder: 'rgba(255, 255, 255, 0.06)',
          tabActivePill: '#363E90',
          scrim: 'rgba(0, 0, 0, 0.65)',
          handle: '#938F99',
        }
      : {
          canvas: '#FEF7FF',
          surface: '#FFFFFF',
          surfaceElevated: '#F3EDF7',
          surfaceTonal: '#ECE6F0',
          border: '#E7E0EC',
          text: '#1D1B20',
          textSecondary: '#49454F',
          textMuted: '#676170',
          primary: '#4F46E5',
          primaryOn: '#FFFFFF',
          primaryContainer: '#E0E7FF',
          primaryOnContainer: '#1E1B4B',
          danger: '#B3261E',
          dangerBg: '#FCEEEE',
          warning: '#C25E00',
          warningBg: '#FFF1E0',
          success: '#146C2E',
          successBg: '#E6F4EA',
          tabBarBg: '#F3EDF7',
          tabBarBorder: 'transparent',
          tabActivePill: '#DFE0FF',
          scrim: 'rgba(29, 27, 32, 0.45)',
          handle: '#79747E',
        },
    radii: {
      card: 24,
      sheet: 28,
      button: 999,
      chip: 12,
      input: 16,
      fab: 16,
    },
    spacing: {
      minTouch: 48,
    },
    sticky,
  };
}

export function getResponsiveMetrics(windowWidth: number) {
  const isCompact = windowWidth < 375;
  const isTablet = windowWidth >= 700;
  return {
    isCompact,
    isTablet,
    horizontalPadding: isTablet ? 24 : isCompact ? 12 : 16,
    cardPadding: isCompact ? 13 : 16,
    noteColumns: isTablet ? 3 : 2,
    titleFontSize: isCompact ? 24 : 28,
    sectionFontSize: isCompact ? 15 : 17,
  };
}
