import SwiftUI

/// Dashboard-style Grok usage card matching grok.com / Cursor usage UI.
struct GrokDashboardCardView: View {
    let usage: GrokUsageData
    let barColor: Color
    var botUsage: UsageLimit?
    var botBarColor: Color = .white

    private var renewsText: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, yyyy"
        formatter.timeZone = .current
        return formatter.string(from: usage.renewsAt)
    }

    private var resetsUTCText: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, yyyy"
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        return "Resets \(formatter.string(from: usage.renewsAt)) (UTC)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                if let planName = usage.planName {
                    Text(planName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                }
                if let price = usage.planPriceLabel {
                    Text(price)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Text("Renews \(renewsText)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
            }

            meterRow(
                percent: usage.grokModels.percentage,
                label: "of Grok Models",
                trailing: resetsUTCText,
                color: barColor
            )

            meterRow(
                percent: usage.otherModels.percentage,
                label: "of Other Models",
                trailing: nil,
                color: barColor
            )

            if let botUsage {
                meterRow(
                    percent: botUsage.percentage,
                    label: "of Grok Bot weekly",
                    trailing: "Resets \(botUsage.resetAt.formatted(.dateTime.month(.abbreviated).day()))",
                    color: botBarColor
                )
            }

            Text("Monthly included usage")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .background(Color(nsColor: .controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func meterRow(
        percent: Double,
        label: String,
        trailing: String?,
        color: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(Int(percent.rounded()))%")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.primary)
                        .monospacedDigit()
                    Text(label)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                if let trailing {
                    Text(trailing)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.trailing)
                }
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.primary.opacity(0.12))
                    Capsule()
                        .fill(color)
                        .frame(width: geometry.size.width * min(max(percent, 0), 100) / 100)
                }
            }
            .frame(height: 4)
        }
    }
}
