import ServiceManagement
import SwiftUI
import PliwSuiteCore

struct SuitePopoverView: View {
    @ObservedObject var manager: ModuleManager
    @ObservedObject var downloader: ModuleDownloadManager
    @ObservedObject var config: SuiteConfig
    let onClosePopover: () -> Void
    let onQuit: () -> Void

    var body: some View {
        let lang = config.language
        VStack(spacing: 0) {
            header(lang: lang)
            Divider()
            ScrollView {
                VStack(spacing: 8) {
                    if let err = manager.lastLoadError {
                        Text(err)
                            .font(.system(size: 11))
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 4)
                    }
                    ForEach(PliwFeatureID.allCases) { feature in
                        featureRow(feature, lang: lang)
                    }
                }
                .padding(12)
            }
            .frame(maxHeight: 380)
            Divider()
            footer(lang: lang)
        }
        .frame(width: 356)
        .onAppear {
            manager.refreshStats()
            downloader.refreshInstalledStates()
            Task {
                await downloader.loadManifest()
            }
        }
    }

    private func header(lang: SuiteLanguage) -> some View {
        HStack(spacing: 10) {
            if let appIcon = NSApp.applicationIconImage {
                Image(nsImage: appIcon)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 28, height: 28)
            } else {
                Image(systemName: "square.grid.2x2.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.tint)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("Pliw Suite")
                    .font(.system(size: 14, weight: .semibold))
                Text(
                    SuiteL10n.t(
                        "เปิดอยู่ \(manager.activeCount)/\(PliwFeatureID.allCases.count) • \(Int(manager.memoryMB.rounded())) MB",
                        "\(manager.activeCount)/\(PliwFeatureID.allCases.count) on • \(Int(manager.memoryMB.rounded())) MB",
                        lang: lang
                    )
                )
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
            }
            Spacer()
            Picker("", selection: $config.language) {
                ForEach(SuiteLanguage.allCases, id: \.self) { l in
                    Text(l.label).tag(l)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 76)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private func featureRow(_ feature: PliwFeatureID, lang: SuiteLanguage) -> some View {
        let installState = downloader.state(for: feature)
        let isOn = Binding<Bool>(
            get: { config.isEnabled(feature) },
            set: { manager.setFeature(feature, enabled: $0) }
        )

        return HStack(spacing: 10) {
            if let appIcon = downloader.installedIcon(for: feature) {
                Image(nsImage: appIcon)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 28, height: 28)
                    .opacity(isOn.wrappedValue ? 1.0 : 0.6)
            } else {
                Image(systemName: feature.iconName)
                    .font(.system(size: 15, weight: .medium))
                    .frame(width: 28, height: 28)
                    .background(
                        RoundedRectangle(cornerRadius: 7)
                            .fill(Color.secondary.opacity(0.12))
                    )
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(feature.title(lang: lang))
                    .font(.system(size: 13, weight: .medium))
                if case .failed(let msg) = installState {
                    Text(msg)
                        .font(.system(size: 10.5))
                        .foregroundStyle(.red)
                        .lineLimit(1)
                } else {
                    Text(feature.subtitle(lang: lang))
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 4)

            switch installState {
            case .notInstalled, .failed:
                Button {
                    downloader.downloadModule(feature)
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.down.circle.fill")
                            .font(.system(size: 11))
                        if let sizeText = downloader.packInfo(for: feature)?.formattedSize {
                            Text(sizeText)
                                .font(.system(size: 11, weight: .medium))
                        } else {
                            Text(SuiteL10n.t("โหลด", "Get", lang: lang))
                                .font(.system(size: 11, weight: .medium))
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

            case .downloading(let progress):
                HStack(spacing: 6) {
                    ProgressView(value: progress)
                        .frame(width: 52)
                    Button {
                        downloader.cancelDownload(feature)
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.borderless)
                }

            case .installed:
                if isOn.wrappedValue {
                    Button {
                        onClosePopover()
                        manager.openSettings(for: feature)
                    } label: {
                        Image(systemName: feature == .pliwMix ? "slider.horizontal.3" : "gearshape")
                            .font(.system(size: 12))
                    }
                    .buttonStyle(.borderless)
                    .help(
                        feature == .pliwMix
                            ? SuiteL10n.t("ตัวปรับเสียง", "Mixer", lang: lang)
                            : SuiteL10n.t("ตั้งค่า", "Settings", lang: lang)
                    )
                }

                Button {
                    manager.deleteFeature(feature)
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.borderless)
                .help(SuiteL10n.t("ลบแพตช์", "Remove pack", lang: lang))

                Toggle("", isOn: isOn)
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .labelsHidden()
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color(nsColor: .controlBackgroundColor).opacity(0.6))
        )
    }

    private func footer(lang: SuiteLanguage) -> some View {
        HStack {
            Toggle(
                SuiteL10n.t("เปิดตอนเปิดเครื่อง", "Launch at login", lang: lang),
                isOn: Binding(
                    get: { SMAppService.mainApp.status == .enabled },
                    set: { enabled in
                        if enabled {
                            try? SMAppService.mainApp.register()
                        } else {
                            try? SMAppService.mainApp.unregister()
                        }
                        manager.refreshStats()
                    }
                )
            )
            .toggleStyle(.switch)
            .controlSize(.mini)
            .font(.system(size: 11))
            .foregroundStyle(.secondary)
            Spacer()
            Button(SuiteL10n.t("ปิดแอป", "Quit", lang: lang)) {
                onQuit()
            }
            .buttonStyle(.borderless)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(.red)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }
}
