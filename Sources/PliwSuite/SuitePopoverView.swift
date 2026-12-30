import SwiftUI
import PliwSuiteCore

struct SuitePopoverView: View {
    @ObservedObject var manager: ModuleManager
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
                    ForEach(PliwFeatureID.allCases) { feature in
                        featureRow(feature, lang: lang)
                    }
                }
                .padding(12)
            }
            .frame(maxHeight: 360)
            Divider()
            footer(lang: lang)
        }
        .frame(width: 340)
        .onAppear {
            manager.refreshStats()
        }
    }

    private func header(lang: SuiteLanguage) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "square.grid.2x2.fill")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.tint)
            VStack(alignment: .leading, spacing: 2) {
                Text("Pliw Suite")
                    .font(.system(size: 14, weight: .semibold))
                Text(
                    SuiteL10n.t(
                        "เปิดอยู่ \(manager.activeCount)/\(PliwFeatureID.allCases.count) โมดูล • RAM \(String(format: "%.1f", manager.memoryMB)) MB",
                        "\(manager.activeCount)/\(PliwFeatureID.allCases.count) active • RAM \(String(format: "%.1f", manager.memoryMB)) MB",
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
        let isOn = Binding<Bool>(
            get: { config.isEnabled(feature) },
            set: { manager.setFeature(feature, enabled: $0) }
        )

        return HStack(spacing: 10) {
            Image(systemName: feature.iconName)
                .font(.system(size: 15, weight: .medium))
                .frame(width: 28, height: 28)
                .background(
                    RoundedRectangle(cornerRadius: 7)
                        .fill(isOn.wrappedValue ? Color.accentColor.opacity(0.16) : Color.secondary.opacity(0.1))
                )
                .foregroundStyle(isOn.wrappedValue ? Color.accentColor : Color.secondary)

            VStack(alignment: .leading, spacing: 2) {
                Text(feature.title(lang: lang))
                    .font(.system(size: 13, weight: .medium))
                Text(feature.subtitle(lang: lang))
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            if isOn.wrappedValue {
                Button {
                    onClosePopover()
                    manager.openSettings(for: feature)
                } label: {
                    Image(systemName: feature == .pliwMix ? "slider.horizontal.3" : "gearshape")
                        .font(.system(size: 12))
                }
                .buttonStyle(.borderless)
                .help(SuiteL10n.t("ตั้งค่า / เปิดหน้าต่าง", "Open settings / controls", lang: lang))
            }

            Toggle("", isOn: isOn)
                .toggleStyle(.switch)
                .controlSize(.small)
                .labelsHidden()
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
            Text(SuiteL10n.t("ฟีเจอร์ที่ปิดจะไม่ใช้ RAM", "Disabled modules use zero idle RAM", lang: lang))
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
            Spacer()
            Button(SuiteL10n.t("ออก", "Quit", lang: lang)) {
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
