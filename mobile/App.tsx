import React, { useMemo, useState } from 'react';
import { ActivityIndicator, StyleSheet, Text, View } from 'react-native';
import { SafeAreaProvider, useSafeAreaInsets } from 'react-native-safe-area-context';
import { StatusBar } from 'expo-status-bar';
import { ReminderTask, StickyNote } from './src/types/models';
import { ThemeProvider, useAdaptiveTheme } from './src/theme/ThemeContext';
import { AppStoreProvider, useAppStore } from './src/store/AppStoreContext';
import { AdaptiveBottomNav, AppTabId } from './src/components/AdaptiveBottomNav';
import { QuickNoteSheet } from './src/components/QuickNoteSheet';
import { TaskEditorSheet } from './src/components/TaskEditorSheet';
import { HomeScreen } from './src/screens/HomeScreen';
import { TasksScreen } from './src/screens/TasksScreen';
import { NotesScreen } from './src/screens/NotesScreen';
import { SettingsScreen } from './src/screens/SettingsScreen';
import { getNoteDisplayTitle } from './src/utils/taskHelpers';

function AppShell() {
  const { theme } = useAdaptiveTheme();
  const insets = useSafeAreaInsets();
  const {
    tasks,
    preferences,
    isReady,
    toastMessage,
    upsertTask,
    deleteTask,
    saveQuickNote,
    upsertNote,
    deleteNote,
  } = useAppStore();

  const [activeTab, setActiveTab] = useState<AppTabId>('home');
  const [showQuickNote, setShowQuickNote] = useState(false);
  const [editingNote, setEditingNote] = useState<StickyNote | null>(null);
  const [showTaskEditor, setShowTaskEditor] = useState(false);
  const [editingTask, setEditingTask] = useState<ReminderTask | null>(null);

  const activeTaskCount = useMemo(
    () => tasks.filter((t) => !t.isCompleted).length,
    [tasks]
  );

  const openNewTask = () => {
    setEditingTask(null);
    setShowTaskEditor(true);
  };

  const openEditTask = (task: ReminderTask) => {
    setEditingTask(task);
    setShowTaskEditor(true);
  };

  const openNewNote = () => {
    setEditingNote(null);
    setShowQuickNote(true);
  };

  const openEditNote = (note: StickyNote) => {
    setEditingNote(note);
    setShowQuickNote(true);
  };

  const handleConvertNoteToTask = (note: StickyNote) => {
    const now = Date.now();
    setEditingTask({
      id: `task_${now}`,
      title: getNoteDisplayTitle(note),
      notes: note.content,
      dueAt: now + 3600_000,
      isCompleted: false,
      priority: 'high',
      repeatRule: 'none',
      advanceAlerts: preferences.defaultAdvanceAlerts,
      alarmSound: preferences.defaultSound,
      isTimeSensitive: preferences.defaultTimeSensitive,
      snoozeMinutes: preferences.defaultSnoozeMinutes,
      tags: ['Từ ghi chú'],
      createdAt: now,
      updatedAt: now,
    });
    setShowTaskEditor(true);
  };

  if (!isReady) {
    return (
      <View style={[styles.loadingWrap, { backgroundColor: theme.colors.canvas }]}>
        <ActivityIndicator size="large" color={theme.colors.primary} />
      </View>
    );
  }

  return (
    <View
      style={[
        styles.root,
        {
          backgroundColor: theme.colors.canvas,
          paddingTop: insets.top,
        },
      ]}
    >
      <StatusBar style={theme.isDark ? 'light' : 'dark'} />

      <View style={styles.content}>
        {activeTab === 'home' && (
          <HomeScreen
            onOpenNewTask={openNewTask}
            onEditTask={openEditTask}
            onEditNote={openEditNote}
            onNavigateTab={(tab) => setActiveTab(tab)}
          />
        )}
        {activeTab === 'tasks' && (
          <TasksScreen onOpenNewTask={openNewTask} onEditTask={openEditTask} />
        )}
        {activeTab === 'notes' && (
          <NotesScreen onOpenNewNote={openNewNote} onEditNote={openEditNote} />
        )}
        {activeTab === 'settings' && <SettingsScreen />}
      </View>

      {toastMessage && (
        <View
          pointerEvents="none"
          style={[
            styles.toast,
            {
              bottom: 84 + insets.bottom,
              backgroundColor: theme.isDark ? '#F3F4F6' : '#111827',
            },
          ]}
        >
          <Text
            style={[
              styles.toastText,
              { color: theme.isDark ? '#111827' : '#FFFFFF' },
            ]}
          >
            {toastMessage}
          </Text>
        </View>
      )}

      <AdaptiveBottomNav
        activeTab={activeTab}
        onSelectTab={setActiveTab}
        activeTaskBadge={activeTaskCount}
        onPressFab={() => {
          if (activeTab === 'notes') openNewNote();
          else openNewTask();
        }}
      />

      <QuickNoteSheet
        visible={showQuickNote}
        editingNote={editingNote}
        onClose={() => {
          setShowQuickNote(false);
          setEditingNote(null);
        }}
        onSaveNew={saveQuickNote}
        onUpdateExisting={upsertNote}
        onDeleteExisting={deleteNote}
        onConvertToTask={handleConvertNoteToTask}
      />

      <TaskEditorSheet
        visible={showTaskEditor}
        task={editingTask}
        preferences={preferences}
        onClose={() => {
          setShowTaskEditor(false);
          setEditingTask(null);
        }}
        onSave={upsertTask}
        onDelete={deleteTask}
      />
    </View>
  );
}

function ThemedRoot() {
  const { preferences } = useAppStore();
  return (
    <ThemeProvider
      themeMode={preferences.themeMode}
      platformStyle={preferences.platformStyle}
    >
      <AppShell />
    </ThemeProvider>
  );
}

export default function App() {
  return (
    <SafeAreaProvider>
      <AppStoreProvider>
        <ThemedRoot />
      </AppStoreProvider>
    </SafeAreaProvider>
  );
}

const styles = StyleSheet.create({
  root: {
    flex: 1,
  },
  content: {
    flex: 1,
  },
  loadingWrap: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
  },
  toast: {
    position: 'absolute',
    alignSelf: 'center',
    paddingHorizontal: 16,
    paddingVertical: 10,
    borderRadius: 999,
    elevation: 6,
    shadowColor: '#000',
    shadowOpacity: 0.25,
    shadowRadius: 8,
    shadowOffset: { width: 0, height: 3 },
    zIndex: 40,
  },
  toastText: {
    fontSize: 13,
    fontWeight: '700',
  },
});
