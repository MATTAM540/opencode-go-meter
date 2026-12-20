import AppKit
import SwiftUI

private enum MeterWindow {
    case rolling
    case weekly
    case monthly
}

struct MenuContent: View {
    @ObservedObject var model: UsageModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            Divider()
            content
            Divider()
            footer
        }
        .padding(14)
        .frame(width: 330)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear {
            model.refreshIfStale()
        }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            Label("OpenCode Go", systemImage: "speedometer")
                .font(.headline)
            Spacer()
            Text(model.data?.workspace.name ?? "Limitler")
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }

    @ViewBuilder
    private var content: some View {
        if let go = model.data?.go {
            VStack(alignment: .leading, spacing: 12) {
                MeterRow(
                    title: "5 saat",
                    meter: go.rolling,
                    resetText: resetText(for: go.rolling, window: .rolling)
                )
                MeterRow(
                    title: "Haftalık",
                    meter: go.weekly,
                    resetText: resetText(for: go.weekly, window: .weekly)
                )
                MeterRow(
                    title: "Aylık",
                    meter: go.monthly,
                    resetText: resetText(for: go.monthly, window: .monthly)
                )
            }

            if let budgets = model.data?.budgets, !budgets.isEmpty {
                BudgetsView(budgets: budgets)
            }
        } else if model.isLoading || (model.lastUpdated == nil && model.errorMessage == nil) {
            HStack(spacing: 8) {
                ProgressView()
                    .controlSize(.small)
                Text("Limitler yükleniyor…")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.vertical, 12)
        } else {
            Text("Henüz veri yok.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.vertical, 8)
        }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 8) {
            statusRow

            HStack(spacing: 12) {
                Button {
                    model.refresh()
                } label: {
                    Label("Yenile", systemImage: "arrow.clockwise")
                }
                .disabled(model.isLoading)

                Button {
                    model.openConsole()
                } label: {
                    Label("Console", systemImage: "arrow.up.right.square")
                }

                Spacer()

                Menu {
                    Picker("Menü çubuğunda göster", selection: $model.menuBarMetric) {
                        ForEach(MenuBarMetric.allCases) { metric in
                            Text(metric.title).tag(metric)
                        }
                    }

                    Divider()

                    Toggle("Açılışta başlat", isOn: $model.launchAtLogin)
                    Button("opencode yolunu seç…") {
                        model.chooseCLIPath()
                    }
                    Divider()
                    Button("Sürüm \(versionText)") {}
                        .disabled(true)
                    Divider()
                    Button("Çıkış") {
                        NSApplication.shared.terminate(nil)
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
            }
            .font(.caption)
            .buttonStyle(.borderless)
        }
    }

    private var statusRow: some View {
        HStack(spacing: 6) {
            if let message = model.errorMessage {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.caption2)
                    .foregroundStyle(.orange)
                Text(message)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .help(message)
                if model.resolvedCLIPath == nil {
                    Button("Yol seç") {
                        model.chooseCLIPath()
                    }
                    .font(.caption2)
                    .buttonStyle(.link)
                    .fixedSize()
                }
            } else {
                Text(updatedText)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Text("v\(shortVersion)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize()
            }
            Spacer(minLength: 4)
            if model.isLoading {
                ProgressView()
                    .controlSize(.mini)
            }
        }
    }

    private var shortVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
    }

    private var buildVersion: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?"
    }

    private var versionText: String {
        "\(shortVersion) (\(buildVersion))"
    }

    private var updatedText: String {
        guard let lastUpdated = model.lastUpdated else {
            return "Henüz güncellenmedi"
        }
        return "Güncellendi \(lastUpdated.formatted(date: .omitted, time: .shortened))"
    }

    private func resetText(for meter: UsageMeter, window: MeterWindow) -> String {
        guard let resetsAt = meter.resetsAt else {
            return "Sıfırlanma bilgisi yok"
        }

        let date = Date(timeIntervalSince1970: resetsAt / 1_000)
        let remaining = date.timeIntervalSinceNow

        switch window {
        case .rolling:
            if remaining <= 0 {
                return "Birazdan sıfırlanır"
            }
            return "\(UsageFormat.compactDuration(remaining)) sonra sıfırlanır"
        case .weekly:
            let formatted = date.formatted(
                .dateTime.weekday(.abbreviated).hour().minute()
            )
            return "Sıfırlanma: \(formatted)"
        case .monthly:
            let formatted = date.formatted(
                .dateTime.day().month(.abbreviated).hour().minute()
            )
            return "Sıfırlanma: \(formatted)"
        }
    }
}

private struct MeterRow: View {
    let title: String
    let meter: UsageMeter
    let resetText: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                Spacer()
                if meter.limited {
                    Text("LİMİT")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.red)
                }
                Text("\(Int(meter.percent.rounded()))%")
                    .font(.subheadline.monospacedDigit().weight(.semibold))
                    .foregroundStyle(tint)
            }

            ProgressView(value: min(max(meter.percent, 0), 100), total: 100)
                .progressViewStyle(.linear)
                .tint(tint)

            Text(resetText)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    private var tint: Color {
        if meter.limited || meter.percent >= 90 {
            return .red
        }
        if meter.percent >= 70 {
            return .orange
        }
        return .green
    }
}

private struct BudgetsView: View {
    let budgets: [UsageBudget]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Divider()
            Text("Console bütçeleri")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            ForEach(budgets) { budget in
                HStack {
                    Text(label(for: budget))
                        .font(.caption)
                    Spacer()
                    Text("$\(budget.spent, specifier: "%.2f") / $\(budget.limit, specifier: "%.2f")")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func label(for budget: UsageBudget) -> String {
        if budget.per == "model" {
            return "Model bütçesi"
        }
        return "Bütçe"
    }
}
