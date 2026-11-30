//
//  ContentView.swift
//  KeyFreeze
//
//  The main window: a sidebar (Dashboard, Settings) and the selected page.
//

import SwiftUI
import AppKit

enum SidebarItem: String, CaseIterable, Hashable {
    case dashboard = "Dashboard"
    case tester = "Keyboard Tester"
    case guide = "Cleaning Guide"
    case settings = "Settings"

    var icon: String {
        switch self {
        case .dashboard: return "keyboard"
        case .tester: return "keyboard.badge.ellipsis"
        case .guide: return "book.pages.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

struct ContentView: View {

    @EnvironmentObject private var appState: AppState
    @AppStorage("appTheme") private var appThemeRaw = AppTheme.system.rawValue
    @AppStorage("appAccentColor") private var appAccentRaw = AppAccentColor.blue.rawValue
    @AppStorage("showKeyboardTester") private var showKeyboardTester = true
    @State private var selection: SidebarItem? = .dashboard

    private var visibleSidebarItems: [SidebarItem] {
        SidebarItem.allCases.filter { item in
            if item == .tester { return showKeyboardTester }
            return true
        }
    }

    private var selectedTheme: AppTheme {
        AppTheme(rawValue: appThemeRaw) ?? .system
    }

    private var selectedAccent: AppAccentColor {
        AppAccentColor(rawValue: appAccentRaw) ?? .blue
    }

    var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                ForEach(visibleSidebarItems, id: \.self) { item in
                    Label(item.rawValue, systemImage: item.icon)
                }
            }
            .navigationSplitViewColumnWidth(min: 160, ideal: 180, max: 220)
        } detail: {
            switch selection ?? .dashboard {
            case .dashboard:
                DashboardView(onOpenTester: {
                    if showKeyboardTester {
                        selection = .tester
                    }
                })
            case .tester:
                if showKeyboardTester {
                    KeyboardTesterView()
                } else {
                    DashboardView(onOpenTester: {})
                }
            case .guide:
                CleaningGuideView()
            case .settings:
                SettingsView()
            }
        }
        .onChange(of: showKeyboardTester) { _, visible in
            if !visible && selection == .tester {
                selection = .dashboard
            }
        }
        .frame(minWidth: 760, minHeight: 600)
        .preferredColorScheme(selectedTheme.colorScheme)
        .tint(selectedAccent.color)
        .onAppear {
            appState.refreshPermission()
            appState.applyTheme()
        }
        // Re-check permission whenever the user comes back from System Settings.
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            appState.refreshPermission()
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(AppState())
}
