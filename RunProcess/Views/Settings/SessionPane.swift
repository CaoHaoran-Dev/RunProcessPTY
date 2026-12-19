//
//  SessionPane.swift
//  RunProcess
//
//  Created by Haoran on 2026/10/18.
//

import SwiftUI

struct SessionPane: View {
    @State private var sessionModeEnabled = AppSettings.sessionModeEnabled
    @State private var ptyEnabled = AppSettings.ptyEnabled
    @State private var isZsh = AppSettings.isZshShell

    var body: some View {
        Section {
            Toggle(NSLocalizedString("settings.session.enabled", comment: ""), isOn: $sessionModeEnabled)
                .font(.system(size: 13))
                .disabled(!isZsh)
                .onChange(of: sessionModeEnabled) { enabled in
                    AppSettings.sessionModeEnabled = enabled
                    if !enabled {
                        ptyEnabled = false
                        AppSettings.ptyEnabled = false
                    }
                }

            Text(NSLocalizedString("settings.session.description", comment: ""))
                .font(.system(size: 11))
                .foregroundColor(.secondary)

            if !isZsh {
                Text(NSLocalizedString("settings.session.requiresZsh", comment: ""))
                    .font(.system(size: 11))
                    .foregroundColor(.orange)
            }

            Text(NSLocalizedString("settings.session.new.window.hint", comment: ""))
                .font(.system(size: 11))
                .foregroundColor(.secondary)

            Toggle(NSLocalizedString("settings.pty.enabled", comment: ""), isOn: $ptyEnabled)
                .font(.system(size: 13))
                .disabled(!sessionModeEnabled || !isZsh)
                .onChange(of: ptyEnabled) { enabled in
                    if enabled && (!sessionModeEnabled || !isZsh) {
                        ptyEnabled = false
                        return
                    }
                    AppSettings.ptyEnabled = enabled
                }

            Text(NSLocalizedString("settings.pty.hint", comment: ""))
                .font(.system(size: 11))
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .onAppear {
            isZsh = AppSettings.isZshShell
            if !isZsh {
                sessionModeEnabled = false
                ptyEnabled = false
            }
            if !sessionModeEnabled { ptyEnabled = false }
        }
        .onReceive(NotificationCenter.default.publisher(for: .runProcessShellDidChange)) { _ in
            isZsh = AppSettings.isZshShell
            if !isZsh {
                sessionModeEnabled = false
                ptyEnabled = false
            }
        }
    }
}
