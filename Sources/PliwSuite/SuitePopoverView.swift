import ServiceManagement
import SwiftUI
import PliwSuiteCore

struct SuitePopoverView: View {
    @ObservedObject var manager: ModuleManager
    @ObservedObject var downloader: ModuleDownloadManager
    @ObservedObject var config: SuiteConfig
    let onClosePopover: () -> Void
    let onQuit: () -> Void

    @State private var isManagingPacks = false
    @State private var pendingDeleteFeature: PliwFeatureID?

    var body: some View {
        let lang = config.language
        VStack(spacing: 0) {
            if isManagingPacks {
                manageHeader(lang: lang)
                Divider()
                managePacksBody(lang: lang)
            } else {
                header(lang: lang)
                Divider()
                mainBody(lang: lang)
                Divider()
                footer(lang: lang)
            }
        }
        .frame(width: 356)
        .onAppear {
            manager.refreshStats()
            downloader.refreshInstalledStates()
        }
    }

    // MARK: - Main View

    private func mainBody(lang: SuiteLanguage) -> some View {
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
            featureIcon(feature, dimmed: !isOn.wrappedValue)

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
        HStack(spacing: 10) {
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

            Button {
                pendingDeleteFeature = nil
                isManagingPacks = true
            } label: {
                Text(SuiteL10n.t("จัดการแพตช์", "Manage", lang: lang))
                    .font(.system(size: 11.5, weight: .medium))
            }
            .buttonStyle(.borderless)
            .foregroundStyle(.secondary)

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

    // MARK: - Manage Packs View (Safe Delete + 2-Option Confirm)

    private func manageHeader(lang: SuiteLanguage) -> some View {
        HStack(spacing: 8) {
            Button {
                pendingDeleteFeature = nil
                isManagingPacks = false
            } label: {
                HStack(spacing: 3) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 11, weight: .semibold))
                    Text(SuiteL10n.t("กลับ", "Back", lang: lang))
                        .font(.system(size: 12, weight: .medium))
                }
            }
            .buttonStyle(.borderless)

            Spacer()

            Text(SuiteL10n.t("จัดการแพตช์", "Manage Packs", lang: lang))
                .font(.system(size: 13, weight: .semibold))

            Spacer()

            Button {
                Task {
                    await downloader.checkForUpdatesManually(lang: lang)
                }
            } label: {
                if downloader.isCheckingUpdates {
                    ProgressView()
                        .controlSize(.small)
                        .scaleEffect(0.65)
                } else {
                    Text(SuiteL10n.t("เช็กอัปเดต", "Check", lang: lang))
                        .font(.system(size: 11.5, weight: .medium))
                }
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .disabled(downloader.isCheckingUpdates)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private func managePacksBody(lang: SuiteLanguage) -> some View {
        let installedFeatures = PliwFeatureID.allCases.filter { downloader.isInstalled($0) }

        return VStack(spacing: 0) {
            if let status = downloader.checkStatusText {
                HStack {
                    Text(status)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(downloader.totalInstalledSizeFormatted())
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 14)
                .padding(.top, 8)
            }

            if let target = pendingDeleteFeature {
                deleteConfirmationCard(for: target, lang: lang)
                    .padding(12)
            } else if installedFeatures.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: "shippingbox")
                        .font(.system(size: 22))
                        .foregroundStyle(.secondary)
                    Text(SuiteL10n.t("ยังไม่มีแพตช์ที่ติดตั้ง", "No packs installed", lang: lang))
                        .font(.system(size: 12.5))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 36)
            } else {
                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(installedFeatures) { feature in
                            let ver = downloader.installedVersion(for: feature) ?? "0.1.0"
                            let hasUpdate = downloader.hasUpdate(for: feature)
                            let state = downloader.state(for: feature)

                            HStack(spacing: 10) {
                                featureIcon(feature, dimmed: false)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(feature.title(lang: lang))
                                        .font(.system(size: 13, weight: .medium))
                                    Text("v\(ver) • \(downloader.formattedInstalledSize(for: feature))")
                                        .font(.system(size: 11, design: .monospaced))
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                if case .downloading(let progress) = state {
                                    ProgressView(value: progress)
                                        .frame(width: 48)
                                } else {
                                    if hasUpdate {
                                        Button {
                                            manager.updateFeature(feature)
                                        } label: {
                                            Text(SuiteL10n.t("อัปเดต", "Update", lang: lang))
                                                .font(.system(size: 11.5, weight: .semibold))
                                        }
                                        .buttonStyle(.borderedProminent)
                                        .controlSize(.small)
                                    }
                                    Button {
                                        pendingDeleteFeature = feature
                                    } label: {
                                        Text(SuiteL10n.t("ลบ", "Remove", lang: lang))
                                            .font(.system(size: 11.5, weight: .medium))
                                            .foregroundStyle(.red)
                                    }
                                    .buttonStyle(.bordered)
                                    .controlSize(.small)
                                }
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(Color(nsColor: .controlBackgroundColor).opacity(0.6))
                            )
                        }
                    }
                    .padding(12)
                }
                .frame(maxHeight: 340)
            }
        }
    }

    private func deleteConfirmationCard(for feature: PliwFeatureID, lang: SuiteLanguage) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                featureIcon(feature, dimmed: false)
                VStack(alignment: .leading, spacing: 2) {
                    Text(
                        SuiteL10n.t(
                            "ลบ \(feature.title(lang: lang))?",
                            "Remove \(feature.title(lang: lang))?",
                            lang: lang
                        )
                    )
                    .font(.system(size: 13.5, weight: .semibold))
                    Text(
                        SuiteL10n.t(
                            "เลือกวิธีจัดการข้อมูลที่เคยตั้งค่าไว้",
                            "Choose what to do with saved settings",
                            lang: lang
                        )
                    )
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                }
            }

            VStack(spacing: 8) {
                Button {
                    manager.deleteFeature(feature, clearData: false)
                    pendingDeleteFeature = nil
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(SuiteL10n.t("ลบแพตช์ (เก็บการตั้งค่าไว้)", "Remove pack (keep settings)", lang: lang))
                            .font(.system(size: 12, weight: .semibold))
                        Text(SuiteL10n.t("คืนพื้นที่ดิสก์ แต่เก็บค่าเดิมไว้เผื่อโหลดกลับมาใช้", "Free disk space, keep preferences for later", lang: lang))
                            .font(.system(size: 10.5))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 4)
                }
                .buttonStyle(.bordered)

                Button {
                    manager.deleteFeature(feature, clearData: true)
                    pendingDeleteFeature = nil
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(SuiteL10n.t("ลบแพตช์และล้างข้อมูลทั้งหมด", "Remove pack & clear all data", lang: lang))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.red)
                        Text(SuiteL10n.t("ลบทั้งแพตช์ การตั้งค่า และแคชของฟีเจอร์นี้", "Delete pack, preferences, and cached data", lang: lang))
                            .font(.system(size: 10.5))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 4)
                }
                .buttonStyle(.bordered)

                Button {
                    pendingDeleteFeature = nil
                } label: {
                    Text(SuiteL10n.t("ยกเลิก", "Cancel", lang: lang))
                        .font(.system(size: 12, weight: .medium))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderless)
                .padding(.top, 2)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(nsColor: .controlBackgroundColor).opacity(0.8))
        )
    }

    @ViewBuilder
    private func featureIcon(_ feature: PliwFeatureID, dimmed: Bool) -> some View {
        if let appIcon = downloader.installedIcon(for: feature) {
            Image(nsImage: appIcon)
                .resizable()
                .interpolation(.high)
                .aspectRatio(contentMode: .fit)
                .frame(width: 28, height: 28)
                .opacity(dimmed ? 0.6 : 1.0)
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
    }
}
