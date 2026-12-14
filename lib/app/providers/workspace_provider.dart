import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show IconData, Icons;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A single document tab in the main workspace.
@immutable
class WorkspaceTab {
  const WorkspaceTab({
    required this.id,
    required this.title,
    required this.icon,
    required this.content,
  });

  final String id;
  final String title;
  final IconData icon;
  final Widget content;

  WorkspaceTab copyWith({
    String? id,
    String? title,
    IconData? icon,
    Widget? content,
  }) {
    return WorkspaceTab(
      id: id ?? this.id,
      title: title ?? this.title,
      icon: icon ?? this.icon,
      content: content ?? this.content,
    );
  }
}

/// State of the tab-based workspace.
@immutable
class WorkspaceState {
  const WorkspaceState({
    this.tabs = const [],
    this.activeTabId,
  });

  final List<WorkspaceTab> tabs;
  final String? activeTabId;

  WorkspaceState copyWith({
    List<WorkspaceTab>? tabs,
    String? activeTabId,
  }) {
    return WorkspaceState(
      tabs: tabs ?? this.tabs,
      activeTabId: activeTabId ?? this.activeTabId,
    );
  }
}

final workspaceProvider =
    StateNotifierProvider<WorkspaceNotifier, WorkspaceState>((ref) {
  return WorkspaceNotifier();
});

class WorkspaceNotifier extends StateNotifier<WorkspaceState> {
  WorkspaceNotifier() : super(const WorkspaceState());

  /// Opens an existing tab or activates it if already open.
  void openTab(WorkspaceTab tab) {
    final index = state.tabs.indexWhere((t) => t.id == tab.id);
    if (index >= 0) {
      state = state.copyWith(activeTabId: tab.id);
      return;
    }
    final tabs = [...state.tabs, tab];
    state = state.copyWith(tabs: tabs, activeTabId: tab.id);
  }

  /// Closes a tab and selects another one if needed.
  void closeTab(String id) {
    final tabs = state.tabs.where((t) => t.id != id).toList();
    var activeId = state.activeTabId;
    if (activeId == id) {
      activeId = tabs.isNotEmpty ? tabs.last.id : null;
    }
    state = state.copyWith(tabs: tabs, activeTabId: activeId);
  }

  /// Activates a tab by id.
  void activateTab(String id) {
    if (state.tabs.any((t) => t.id == id)) {
      state = state.copyWith(activeTabId: id);
    }
  }

  /// Replaces the tab with the same id, or opens a new one.
  void replaceOrOpenTab(WorkspaceTab tab) {
    final index = state.tabs.indexWhere((t) => t.id == tab.id);
    if (index >= 0) {
      final tabs = [...state.tabs];
      tabs[index] = tab;
      state = state.copyWith(tabs: tabs, activeTabId: tab.id);
    } else {
      openTab(tab);
    }
  }

  /// Closes all tabs.
  void closeAll() {
    state = const WorkspaceState();
  }
}
