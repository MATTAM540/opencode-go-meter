import AppKit
import SwiftUI

private enum MeterWindow {
    case rolling
    case weekly
    case monthly
}

struct MenuContent: View {
    @ObservedObject var model: UsageModel
    var checkForUpdates: () -> Void = {}

    private var l10n: L10n {
        L10n(language: model.language)
    }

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
            Text(model.data?.workspace.name ?? l10n.limits)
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
                    title: l10n.rollingWindow,
                    meter: go.rolling,
                    resetText: resetText(for: go.rolling, window: .rolling),
                    limitLabel: l10n.limitBadge
                )
                MeterRow(
                    title: l10n.weeklyWindow,
                    meter: go.weekly,
                    resetText: resetText(for: go.weekly, window: .weekly),
                    limitLabel: l10n.limitBadge
                )
                MeterRow(
                    title: l10n.monthlyWindow,
                    meter: go.monthly,
                    resetText: resetText(for: go.monthly, window: .monthly),
                    limitLabel: l10n.limitBadge
                )
            }

            if let budgets = model.data?.budgets, !budgets.isEmpty {
                BudgetsView(budgets: budgets, language: model.language)
            }
        } else if model.isLoading || (model.lastUpdated == nil && model.errorMessage == nil) {
            HStack(spacing: 8) {
                ProgressView()
                    .controlSize(.small)
                Text(l10n.loadingLimits)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.vertical, 12)
        } else {
            Text(l10n.noData)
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
                    Label(l10n.refresh, systemImage: "arrow.clockwise")
                }
                .disabled(model.isLoading)

                Button {
                    model.openConsole()
                } label: {
                    Label(l10n.console, systemImage: "arrow.up.right.square")
                }

                Button {
                    model.openDonatePage()
                } label: {
                    Label(l10n.donate, systemImage: "heart")
                }

                Spacer()

                Menu {
                    Picker(l10n.showInMenuBar, selection: $model.menuBarMetric) {
                        ForEach(MenuBarMetric.allCases) { metric in
                            Text(metric.title(in: model.language)).tag(metric)
                        }
                    }

                    Picker(l10n.languageMenu, selection: $model.languagePreference) {
                        ForEach(AppLanguagePreference.allCases) { preference in
                            Text(preference.title(in: model.language)).tag(preference)
                        }
                    }

                    Divider()

                    Toggle(l10n.launchAtLogin, isOn: $model.launchAtLogin)
                    Button(l10n.chooseOpenCodePath) {
                        model.chooseCLIPath()
                    }
                    Divider()
                    Button(l10n.checkForUpdates) {
                        checkForUpdates()
                    }
                    Button(l10n.version(model.versionText)) {}
                        .disabled(true)
                    Divider()
                    Button(l10n.quit) {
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
                    Button(l10n.choosePath) {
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
                Text("v\(model.shortVersion)")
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

    private var updatedText: String {
        guard let lastUpdated = model.lastUpdated else {
            return l10n.notUpdatedYet
        }
        let time = lastUpdated.formatted(
            Date.FormatStyle(date: .omitted, time: .shortened).locale(model.language.locale)
        )
        return l10n.updated(at: time)
    }

    private func resetText(for meter: UsageMeter, window: MeterWindow) -> String {
        guard let resetsAt = meter.resetsAt else {
            return l10n.resetInfoUnavailable
        }

        let date = Date(timeIntervalSince1970: resetsAt / 1_000)
        let remaining = date.timeIntervalSinceNow
        let locale = model.language.locale

        switch window {
        case .rolling:
            if remaining <= 0 {
                return l10n.resetsSoon
            }
            let duration = UsageFormat.compactDuration(remaining, language: model.language)
            return l10n.resetsIn(duration)
        case .weekly:
            let formatted = date.formatted(
                .dateTime.weekday(.abbreviated).hour().minute().locale(locale)
            )
            return l10n.resetAt(formatted)
        case .monthly:
            let formatted = date.formatted(
                .dateTime.day().month(.abbreviated).hour().minute().locale(locale)
            )
            return l10n.resetAt(formatted)
        }
    }
}

private struct MeterRow: View {
    let title: String
    let meter: UsageMeter
    let resetText: String
    let limitLabel: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                Spacer()
                if meter.limited {
                    Text(limitLabel)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.red)
                }
                Text("\(Int(meter.percent.rounded()))%")
                    .font(.subheadline.monospacedDigit().weight(.semibold))
                    .foregroundStyle(tint)
            }

            MeterBar(percent: meter.percent, tint: tint, accessibilityLabel: title)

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

private struct MeterBar: View {
    let percent: Double
    let tint: Color
    let accessibilityLabel: String

    var body: some View {
        GeometryReader { proxy in
            let fraction = min(max(percent, 0), 100) / 100
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.primary.opacity(0.10))
                Capsule()
                    .fill(tint)
                    .frame(width: proxy.size.width * fraction)
            }
        }
        .frame(height: 6)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(accessibilityLabel))
        .accessibilityValue(Text("\(Int(percent.rounded()))%"))
    }
}

private struct BudgetsView: View {
    let budgets: [UsageBudget]
    let language: AppLanguage

    private var l10n: L10n {
        L10n(language: language)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Divider()
            Text(l10n.consoleBudgets)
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
            return l10n.modelBudget
        }
        return l10n.budget
    }
}
